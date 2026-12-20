import Foundation

/// Pages the app points people to. They live in the GitHub repository, so both the DMG and the App Store
/// builds open the same, current text.
enum AppLinks {
    static let privacyPolicy = URL(string: "https://github.com/Jonghakseo/eokkae/blob/main/docs/privacy.md")!
    static let license = URL(string: "https://github.com/Jonghakseo/eokkae/blob/main/LICENSE")!
    static let originalProject = URL(string: "https://github.com/veelenga/mantis-shrimp")!
    /// System Settings > Privacy & Security > Camera, where a denied camera permission is turned back on.
    static let cameraPrivacySettings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")!
}
