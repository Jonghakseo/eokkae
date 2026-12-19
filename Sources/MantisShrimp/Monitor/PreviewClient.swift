/// A screen that shows the live camera. Each one asks for fast preview frames and live analysis on its own,
/// so one closing does not slow down or blank the other.
enum PreviewClient: Hashable {
    case cameraWindow
    case alertBanner
}
