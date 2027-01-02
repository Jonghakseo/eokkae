import AppKit
import PostureCore
import Testing
@testable import Eokkae

@MainActor
struct AppWindowModelTests {
    private static let defaultsSuite = "dev.nookpi.eokkae.tests.window-model"

    private static func make() throws -> TestWindowModel {
        try TestWindowModel(defaultsSuite: defaultsSuite, history: MemoryHistoryStore(records: []))
    }

    private static let watching = MonitorSnapshot(phase: .posture(sustained: [], instant: []), isCalibrated: true)
    private static let frame = FrameAnalysis.empty(frameSize: CGSize(width: 3, height: 4), thresholds: .standard)

    @Test func aChoiceInTheWindowReachesTheMonitorAndComesBackSaved() throws {
        let (model, store) = try { let made = try Self.make(); return (made.model, made.store) }()
        model.select(Sensitivity.high)
        model.select(AlertDelay.fiveMinutes)
        model.select(BannerSize.large)
        model.select(CameraFraming.landscape)
        #expect(model.settings.sensitivity == .high)
        #expect(model.settings.alertDelay == .fiveMinutes)
        #expect(model.settings.bannerSize == .large)
        #expect(model.settings.cameraFraming == .landscape)
        #expect(store.load() == model.settings)
    }

    @Test func changingHowTheBannerLooksAsksTheBannerToShowIt() throws {
        let (model, store) = try { let made = try Self.make(); return (made.model, made.store) }()
        var asked = 0
        model.onBannerChange = { asked += 1 }
        model.select(BannerSize.small)
        #expect(asked == 1)
        #expect(model.settings.bannerShowsCamera)
        model.setBannerShowsCamera(false)
        #expect(asked == 2)
        #expect(!model.settings.bannerShowsCamera)
        #expect(!store.load().bannerShowsCamera)
    }

    @Test func theSwitchIsOffOnlyWhenNothingIsWatching() throws {
        let model = try Self.make().model
        #expect(!model.isWatching)
        for phase in [MonitorPhase.cameraPermissionDenied, .cameraUnavailable] {
            model.show(MonitorSnapshot(phase: phase, isCalibrated: true))
            #expect(!model.isWatching)
        }
        for phase in [MonitorPhase.awaitingCameraPermission, .personNotVisible, .calibrating, .cameraShared, .posture(sustained: [], instant: [])] {
            model.show(MonitorSnapshot(phase: phase, isCalibrated: true))
            #expect(model.isWatching)
        }
    }

    @Test func theSwitchStaysOnWhileTheCameraStarts() throws {
        let model = try Self.make().model
        model.show(MonitorSnapshot(phase: .paused, isCalibrated: true, isStarting: true))
        #expect(model.isWatching)
        model.show(MonitorSnapshot(phase: .cameraUnavailable, isCalibrated: true))
        #expect(!model.isWatching)
    }

    @Test func theSavedPoseIsNotDrawnInAnotherAppsCameraFormat() throws {
        let model = try Self.make().model
        let pose = BodyLandmarks(leftShoulder: CGPoint(x: 0.3, y: 0.4), rightShoulder: CGPoint(x: 0.7, y: 0.4))
        var settings = MonitorSettings()
        settings.presets.save(CalibrationResult(metrics: PostureMetrics(shoulderTilt: 0, shoulderWidth: 0.4), landmarks: pose))
        model.show(settings)
        model.show(Self.watching)
        let frame = FrameAnalysis(frameSize: CGSize(width: 3, height: 4), landmarks: pose, deviations: nil, thresholds: .standard, instantIssues: [])
        model.show(frame)
        #expect(model.baselinePose == pose)
        var shared = frame
        shared.isCameraShared = true
        model.show(shared)
        #expect(model.baselinePose == nil)
    }

    @Test func theLiveFrameGoesWhenTheWindowStopsShowingTheCamera() throws {
        let model = try Self.make().model
        model.show(Self.watching)
        model.windowVisibilityChanged(true)
        model.show(Self.frame)
        #expect(model.analysis != nil)
        model.open(.alerts)
        #expect(model.analysis == nil)
        model.open(.now)
        model.show(Self.frame)
        model.windowVisibilityChanged(false)
        #expect(model.analysis == nil)
    }

    @Test func theCameraPictureIsBlurredUntilAskedForAndTheChoiceStays() throws {
        let (model, store) = try { let made = try Self.make(); return (made.model, made.store) }()
        #expect(!model.isCameraRevealed)
        model.windowVisibilityChanged(true)
        #expect(!model.isCameraRevealed)
        model.setCameraRevealed(true)
        #expect(model.isCameraRevealed)
        model.windowVisibilityChanged(false)
        model.windowVisibilityChanged(true)
        #expect(model.isCameraRevealed)
        model.open(.stats)
        model.open(.now)
        #expect(model.isCameraRevealed)
        // The next launch reads it back.
        #expect(store.load().windowShowsCamera)
        model.setCameraRevealed(false)
        #expect(!model.isCameraRevealed)
        #expect(!store.load().windowShowsCamera)
    }

    @Test func presetsChangedInTheWindowAreSaved() throws {
        let suite = Self.defaultsSuite + ".presets"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = SettingsStore(defaults: defaults)
        var settings = MonitorSettings()
        settings.presets.save(CalibrationResult(metrics: PostureMetrics(shoulderTilt: 0, shoulderWidth: 0.4), landmarks: nil))
        settings.presets.save(CalibrationResult(metrics: PostureMetrics(shoulderTilt: 0, shoulderWidth: 0.5), landmarks: nil), asNew: "회사")
        store.save(settings)
        let monitor = PostureMonitor(settingsStore: store, recorder: PostureRecorder(store: MemoryHistoryStore(records: [])))
        #if APP_STORE
        let model = AppWindowModel(monitor: monitor, history: MemoryHistoryStore(records: []))
        #else
        let model = AppWindowModel(monitor: monitor, history: MemoryHistoryStore(records: []), updates: UpdateController())
        #endif
        let first = try #require(model.settings.presets.all.first)
        model.selectPreset(first.id)
        model.renamePreset(first.id, to: "집")
        #expect(store.load().presets.selected?.name == "집")
        #expect(store.load().baseline?.shoulderWidth == 0.4)
        model.removePreset(first.id)
        #expect(store.load().presets.all.map(\.name) == ["회사"])
        #expect(model.settings.baseline?.shoulderWidth == 0.5)
    }

    @Test func presetsWaitForACalibrationToEnd() throws {
        let model = try Self.make().model
        model.show(Self.watching)
        #expect(model.canChangePresets)
        #expect(model.canAddPreset)
        // A new preset is measured at once: not with nobody in the picture, and not with the camera off.
        for phase in [MonitorPhase.personNotVisible, .paused, .cameraUnavailable] {
            model.show(MonitorSnapshot(phase: phase, isCalibrated: true))
            #expect(model.canChangePresets)
            #expect(!model.canAddPreset)
        }
        model.show(MonitorSnapshot(phase: .calibrating, isCalibrated: true))
        #expect(!model.canChangePresets)
        model.show(MonitorSnapshot(phase: .cameraShared, isCalibrated: true, isCalibrationPending: true))
        #expect(!model.canChangePresets)
    }

    @Test func theLastFrameDoesNotOutliveTheCamera() throws {
        let model = try Self.make().model
        model.windowVisibilityChanged(true)
        for phase in [MonitorPhase.paused, .cameraPermissionDenied, .cameraUnavailable, .awaitingCameraPermission] {
            model.show(Self.watching)
            model.show(Self.frame)
            #expect(model.analysis != nil)
            model.show(MonitorSnapshot(phase: phase, isCalibrated: true))
            #expect(model.analysis == nil)
            // A frame that was already on its way is not shown either.
            model.show(Self.frame)
            #expect(model.analysis == nil)
        }
    }

    @Test func theCameraRunsFastOnlyWhileTheWindowShowsIt() throws {
        let made = try Self.make()
        let (model, monitor) = (made.model, made.monitor)
        #expect(monitor.cameraMode == .active)
        model.windowVisibilityChanged(true)
        #expect(monitor.cameraMode == .preview(lowPower: false))
        model.open(.settings)
        #expect(monitor.cameraMode == .active)
        model.open(.now)
        #expect(monitor.cameraMode == .preview(lowPower: false))
        // Closed, minimized or fully covered.
        model.windowVisibilityChanged(false)
        #expect(monitor.cameraMode == .active)
    }

    @Test func aWindowShowsItsContentOnlyOnScreenAndUncovered() {
        #expect(AppWindowController.showsContent(isVisible: true, occlusion: [.visible]))
        #expect(!AppWindowController.showsContent(isVisible: true, occlusion: []))
        #expect(!AppWindowController.showsContent(isVisible: false, occlusion: [.visible]))
    }
}

struct AboutCardTests {
    @Test func theCardNamesTheOriginalProjectAndItsLicense() {
        #expect(AboutCard.origin.contains("Vitalii Elenhaupt"))
        #expect(AboutCard.origin.contains("MantisShrimp"))
        #expect(AboutCard.origin.contains("MIT"))
        #expect(AboutCard.links.map(\.url).contains(AppLinks.originalProject))
    }

    @Test func theCardCarriesTheHealthNotice() {
        #expect(AboutCard.medicalDisclaimer == "자세 습관을 돕는 생활 도구예요. 진단·치료에는 쓰지 말고, 통증이 있으면 의사와 상담하세요.")
    }

    @Test func theCardLinksToTheLicenseAndThePrivacyPolicy() {
        #expect(AboutCard.links.map(\.url).contains(AppLinks.license))
        #expect(AboutCard.links.map(\.url).contains(AppLinks.privacyPolicy))
        #expect(AppLinks.privacyPolicy.absoluteString == "https://github.com/Jonghakseo/eokkae/blob/main/docs/privacy.md")
    }
}
