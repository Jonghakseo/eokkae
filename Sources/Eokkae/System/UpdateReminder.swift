#if !APP_STORE
/// The gentle reminder of a new version that a scheduled check found and Sparkle chose not to show, because
/// Eokkae was not in front (see UpdateController). While one is pending, the app window and the menu bar icon's menu offer to
/// install it and the icon carries a dot, until the user looks at the update or its session ends.
struct UpdateReminder: Equatable {
    private(set) var version: String?

    var isPending: Bool { version != nil }

    var menuTitle: String? { version.map { "새 버전 \($0) 설치…" } }

    /// Only a scheduled update that Sparkle leaves to the app needs a reminder; Sparkle shows the rest itself.
    mutating func updateWillShow(version: String, userInitiated: Bool, shownBySparkle: Bool) {
        guard !userInitiated, !shownBySparkle else { return }
        self.version = version
    }

    mutating func userDidAttend() {
        version = nil
    }

    mutating func sessionWillFinish() {
        version = nil
    }
}
#endif
