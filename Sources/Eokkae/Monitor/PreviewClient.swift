/// A screen that shows the live camera. Each one asks for fast preview frames and live analysis on its own,
/// so one closing does not slow down or blank the other.
enum PreviewClient: Hashable {
    /// The app window, while its "지금 자세" pane is on screen.
    case appWindow
    case alertBanner
}
