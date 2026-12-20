@preconcurrency import AVFoundation
import PostureCore
import os

final class CameraFrameSource: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    enum CameraError: Error {
        case accessDenied
        case noCamera
        case configurationFailed
    }

    private static let log = Logger(subsystem: "dev.nookpi.eokkae", category: "camera")

    /// Each frame comes with whether another app runs the camera. Its format is then the other app's choice,
    /// which the calibrated baseline cannot be compared with.
    var onFrame: ((CVPixelBuffer, _ isShared: Bool) -> Void)?

    private let session = AVCaptureSession()
    /// Owns the session setup and every camera-side property below up to the preview ones.
    private let queue = DispatchQueue(label: "eokkae.camera")
    private var device: AVCaptureDevice?
    private var framing: CameraFraming
    private var mode = CameraMode.active
    /// Main thread only: preview layers are UI.
    private var previewLayer: AVCaptureVideoPreviewLayer?
    /// Main thread only: true once the session has an input, so a new preview layer has a connection to mirror.
    private var isSessionConfigured = false
    private var lastBufferSize = CGSize.zero
    private var desiredSize = CGSize.zero
    private var reapplyPolicy = FormatReapplyPolicy()
    private var control = CameraControlPolicy()
    /// What `applyFormat` left on the device, read back from it, so a change by another app can be told apart.
    private var appliedFormat: AVCaptureDevice.Format?
    private var appliedMinFrameDuration = CMTime.invalid
    private var deviceObservations: [NSKeyValueObservation] = []
    private var reclaimTimer: DispatchSourceTimer?

    init(framing: CameraFraming) {
        self.framing = framing
    }

    /// True until the user has answered the camera permission prompt.
    static var isAwaitingPermission: Bool {
        AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined
    }

    func start() async throws {
        Self.disableCenterStage()
        guard await Self.requestAccess() else { throw CameraError.accessDenied }
        let configuredNow = try queue.sync { try configureSessionIfNeeded() }
        if configuredNow {
            await MainActor.run { didConfigureSession() }
        }
        queue.async { [weak self] in
            self?.startSession()
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            self.cancelReclaimCheck()
            self.session.stopRunning()
        }
    }

    /// A stopped session only remembers the mode and applies it when it starts: whether another app runs the
    /// camera is known only while Eokkae's session runs, and a paused Eokkae must not touch that app's video.
    func setMode(_ mode: CameraMode) {
        queue.async { [weak self] in
            guard let self else { return }
            self.mode = mode
            if self.session.isRunning { self.applyFormat() }
        }
    }

    /// Like the mode, a new framing waits for a stopped session to start.
    func setFraming(_ framing: CameraFraming) {
        queue.async { [weak self] in
            guard let self else { return }
            self.framing = framing
            guard self.session.isRunning else { return }
            self.reapplyPolicy.reset()
            self.applyFormat()
        }
    }

    @MainActor
    func preview() -> AVCaptureVideoPreviewLayer {
        if let previewLayer { return previewLayer }
        let layer = makePreviewLayer()
        previewLayer = layer
        return layer
    }

    @MainActor
    func makeAdditionalPreviewLayer() -> AVCaptureVideoPreviewLayer? {
        guard isSessionConfigured else { return nil }
        return makePreviewLayer()
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let size = CGSize(width: CVPixelBufferGetWidth(pixelBuffer), height: CVPixelBufferGetHeight(pixelBuffer))
        logBufferSizeIfChanged(size)
        if control.mayConfigureDevice, !deviceHasAppliedSettings() {
            // Settings Eokkae did not apply, and it is not known yet whose they are: the frame is not judged.
            // The check stops the session, so it runs once this callback has returned.
            queue.async { [weak self] in self?.checkDeviceChange() }
            return
        }
        reapplyFormatIfFramesMismatch(size)
        onFrame?(pixelBuffer, !control.mayConfigureDevice)
    }

    private func logBufferSizeIfChanged(_ size: CGSize) {
        if size != lastBufferSize {
            lastBufferSize = size
            Self.log.notice("frames now \(Int(size.width))x\(Int(size.height))")
        }
    }

    private func reapplyFormatIfFramesMismatch(_ size: CGSize) {
        guard control.mayConfigureDevice else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard reapplyPolicy.shouldReapply(actual: size, desired: desiredSize, now: now) else { return }
        applyFormat()
    }

    private static func requestAccess() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return true
        case .notDetermined: return await AVCaptureDevice.requestAccess(for: .video)
        default: return false
        }
    }

    /// Runs on `queue`. Returns true when this call set the session up.
    private func configureSessionIfNeeded() throws -> Bool {
        guard device == nil else { return false }
        guard let camera = AVCaptureDevice.default(for: .video) else { throw CameraError.noCamera }

        try addInputAndOutput(for: camera)
        device = camera
        observeConfiguration(of: camera)
        return true
    }

    /// Runs on `queue`. Asks whether another app runs the camera while Eokkae's session is still stopped,
    /// because once it runs the system's answer includes Eokkae itself.
    private func startSession() {
        guard let device else { return }
        if !session.isRunning {
            control.sessionWillStart(othersRunning: CameraActivity.isRunningSomewhere(uniqueID: device.uniqueID))
            startRunningKeepingFormat()
        }
        if control.mayConfigureDevice {
            reapplyPolicy.reset()
            applyFormat()
        } else {
            Self.log.notice("camera in use by another app: keeping its \(Self.describe(device), privacy: .public) as it is")
            scheduleReclaimCheck()
        }
    }

    /// A session that starts on its own resets the camera to its default format, which would change the video
    /// of a call already running.
    private func startRunningKeepingFormat() {
        holdingFormat { session.startRunning() }
    }

    /// Runs on `queue`. The session resets the camera to its default format when it starts or gains a connection,
    /// unless the device is held with its current values; this keeps both Eokkae's and another app's settings.
    private func holdingFormat<T>(_ body: () -> T) -> T {
        guard let device else { return body() }
        do {
            try device.lockForConfiguration()
        } catch {
            Self.log.error("could not hold the camera format: \(error.localizedDescription)")
            return body()
        }
        defer { device.unlockForConfiguration() }
        device.activeFormat = device.activeFormat
        device.activeVideoMinFrameDuration = device.activeVideoMinFrameDuration
        return body()
    }

    private func observeConfiguration(of device: AVCaptureDevice) {
        // Eokkae's own changes also arrive here, while `applyFormat` runs on `queue`; handled after it, they
        // match what it applied and are ignored.
        let changed: (AVCaptureDevice) -> Void = { [weak self] _ in
            self?.queue.async { self?.checkDeviceChange() }
        }
        deviceObservations = [
            device.observe(\.activeFormat) { device, _ in changed(device) },
            device.observe(\.activeVideoMinFrameDuration) { device, _ in changed(device) },
        ]
    }

    /// Runs on `queue`.
    private func deviceHasAppliedSettings() -> Bool {
        guard let device, let appliedFormat else { return true }
        return device.activeFormat == appliedFormat
            && CMTimeCompare(device.activeVideoMinFrameDuration, appliedMinFrameDuration) == 0
    }

    /// Runs on `queue`. The device lost Eokkae's settings, which another app does, but so does Eokkae's own session
    /// when it resets the camera after gaining a connection. Like the reclaim check, Eokkae stops its session for a
    /// moment so the system's answer is about the others only: another app keeps the camera as it set it, and with
    /// nobody else Eokkae's settings go back on.
    private func checkDeviceChange() {
        guard session.isRunning, let device else { return }
        guard control.deviceChanged(matchesApplied: deviceHasAppliedSettings()) else { return }
        session.stopRunning()
        let othersRunning = CameraActivity.isRunningSomewhere(uniqueID: device.uniqueID)
        var yielded = control.changeChecked(othersRunning: othersRunning)
        startRunningKeepingFormat()
        if !yielded {
            Self.log.notice("the camera changed to \(Self.describe(device), privacy: .public) with no other app running it: applying Eokkae's format again")
            reapplyPolicy.reset()
            applyFormat()
            // The configuration lock fails while another process holds it, and then the settings stay as they are.
            if !deviceHasAppliedSettings() {
                yielded = control.changeChecked(othersRunning: true)
            }
        }
        if yielded {
            Self.log.notice("another app changed the camera to \(Self.describe(device), privacy: .public): leaving it as it is")
            scheduleReclaimCheck()
        }
    }

    /// Runs on `queue`. While another app has the camera, Eokkae looks now and then whether it has finished:
    /// its own session stops for a moment so the system's answer is about the others only.
    private func scheduleReclaimCheck() {
        cancelReclaimCheck()
        let interval = CameraControlPolicy.reclaimCheckInterval
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + interval, repeating: interval)
        timer.setEventHandler { [weak self] in self?.checkForReclaim() }
        timer.resume()
        reclaimTimer = timer
    }

    private func cancelReclaimCheck() {
        reclaimTimer?.cancel()
        reclaimTimer = nil
    }

    private func checkForReclaim() {
        guard let device, !control.mayConfigureDevice, session.isRunning else {
            cancelReclaimCheck()
            return
        }
        session.stopRunning()
        let othersRunning = CameraActivity.isRunningSomewhere(uniqueID: device.uniqueID)
        let reclaimed = control.reclaimChecked(othersRunning: othersRunning)
        startRunningKeepingFormat()
        guard reclaimed else { return }
        cancelReclaimCheck()
        Self.log.notice("the other app has stopped using the camera: applying Eokkae's format again")
        reapplyPolicy.reset()
        applyFormat()
    }

    private static func describe(_ device: AVCaptureDevice) -> String {
        let size = device.activeFormat.formatDescription.dimensions
        let duration = device.activeVideoMinFrameDuration
        let rate = duration.isValid && duration.seconds > 0 ? Int((1 / duration.seconds).rounded()) : 0
        return "\(size.width)x\(size.height) at \(rate) fps"
    }

    @MainActor
    private func didConfigureSession() {
        isSessionConfigured = true
        // A layer made before the session had an input had no connection to mirror; it has one now.
        if let previewLayer { Self.applyMirroring(to: previewLayer) }
    }

    private func addInputAndOutput(for camera: AVCaptureDevice) throws {
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        let input = try AVCaptureDeviceInput(device: camera)
        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)

        guard session.canAddInput(input), session.canAddOutput(output) else {
            throw CameraError.configurationFailed
        }
        session.addInput(input)
        session.addOutput(output)
    }

    @MainActor
    private func makePreviewLayer() -> AVCaptureVideoPreviewLayer {
        // A new layer adds a connection, and the session then resets the camera to its default format.
        let layer = queue.sync { [session] in
            holdingFormat {
                session.beginConfiguration()
                defer { session.commitConfiguration() }
                return AVCaptureVideoPreviewLayer(session: session)
            }
        }
        layer.videoGravity = .resizeAspect
        Self.applyMirroring(to: layer)
        return layer
    }

    /// Shows the user as in a mirror. Does nothing while the layer has no connection, i.e. before the camera is set up.
    @MainActor
    private static func applyMirroring(to layer: AVCaptureVideoPreviewLayer) {
        guard let connection = layer.connection, connection.isVideoMirroringSupported else { return }
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = true
    }

    /// Runs on `queue`. Never while another app runs the camera: the format would change its video too.
    private func applyFormat() {
        guard let device, control.mayConfigureDevice else { return }
        reapplyPolicy.recordApply(at: ProcessInfo.processInfo.systemUptime)
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if let format = CameraFormatSelector.bestFormat(for: framing, among: device.formats) {
                let wanted = format.formatDescription.dimensions
                desiredSize = CGSize(width: Int(wanted.width), height: Int(wanted.height))
                if device.activeFormat != format {
                    device.activeFormat = format
                }
            }
            device.activeVideoMinFrameDuration = Self.frameDuration(for: mode.profile.frameRate, on: device)
            appliedFormat = device.activeFormat
            appliedMinFrameDuration = device.activeVideoMinFrameDuration
        } catch {
            Self.log.error("camera configuration failed: \(error.localizedDescription)")
        }
        let size = device.activeFormat.formatDescription.dimensions
        Self.log.notice("camera format \(size.width)x\(size.height), framing \(self.framing.rawValue, privacy: .public), center stage \(AVCaptureDevice.isCenterStageEnabled), mode \(String(describing: self.mode), privacy: .public)")
    }

    private static func frameDuration(for frameRate: Int32, on device: AVCaptureDevice) -> CMTime {
        let desired = CMTime(value: 1, timescale: frameRate)
        let slowestSupported = device.activeFormat.videoSupportedFrameRateRanges.map(\.maxFrameDuration).max() ?? desired
        return min(desired, slowestSupported)
    }

    private static func disableCenterStage() {
        AVCaptureDevice.centerStageControlMode = .app
        AVCaptureDevice.isCenterStageEnabled = false
    }
}
