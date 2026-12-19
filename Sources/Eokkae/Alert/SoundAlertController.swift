import AppKit
import PostureCore

/// Plays the chosen sound while a turtle neck alert is showing.
@MainActor
final class SoundAlertController {
    private static let tick: TimeInterval = 1

    private let monitor: PostureMonitor
    private var cue = SoundCue(repeatInterval: MonitorTiming.Sound.repeatInterval)
    private var timer: Timer?
    private var isActive = false

    init(monitor: PostureMonitor) {
        self.monitor = monitor
        monitor.observe { [weak self] snapshot in self?.render(snapshot) }
    }

    static func play(_ sound: AlertSound) {
        guard let name = sound.systemSoundName else { return }
        NSSound(named: NSSound.Name(name))?.play()
    }

    private func render(_ snapshot: MonitorSnapshot) {
        isActive = SoundCue.isTurtleNeck(snapshot.alert)
        update()
        if isActive, timer == nil {
            // Snapshots only arrive on change, so a steady alert needs a clock to repeat the sound.
            timer = Timer.scheduledInCommonModes(withTimeInterval: Self.tick, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.update() }
            }
        } else if !isActive {
            timer?.invalidate()
            timer = nil
        }
    }

    private func update() {
        guard cue.update(isActive: isActive, at: ProcessInfo.processInfo.systemUptime) else { return }
        Self.play(monitor.settings.alertSound)
    }
}
