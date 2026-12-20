#if !APP_STORE
import Foundation

/// Where Eokkae runs from, and what it takes for Sparkle to be able to update it.
///
/// macOS runs a downloaded app that still carries the quarantine flag from a random read-only copy
/// (App Translocation, a path with /AppTranslocation/ in it), and Sparkle refuses to update such a copy or one
/// opened from the DMG. A copy that Finder put into the Applications folder can keep the flag and so stay translocated
/// on every launch, which is how a user with Eokkae in Applications still got "can't be updated if it's running from
/// the location it was downloaded to". AppMover acts on the answer.
enum InstallLocation {
    enum Action: Equatable {
        /// Runs from where Sparkle can update it, or from somewhere it cannot help (a build folder, an unknown origin).
        case stay
        /// The copy in an Applications folder is translocated: clearing its quarantine flag and relaunching it is
        /// enough.
        case clearQuarantine(original: URL)
        /// Runs from the DMG or a download folder: offer to copy it into the Applications folder.
        case offerMove(source: URL)
    }

    static func isTranslocated(_ bundleURL: URL) -> Bool {
        bundleURL.path.contains("/AppTranslocation/")
    }

    /// - Parameters:
    ///   - bundleURL: The bundle that runs.
    ///   - originalURL: For a translocated bundle, the bundle the user opened; nil when macOS did not say.
    ///   - sourceIsReadOnly: Whether the user's bundle (the original when translocated) is on a read-only volume.
    ///   - applicationsFolders: The folders an app is installed in, /Applications and ~/Applications.
    static func action(
        runningAt bundleURL: URL,
        originalURL: URL?,
        sourceIsReadOnly: Bool,
        applicationsFolders: [URL]
    ) -> Action {
        let translocated = isTranslocated(bundleURL)
        let source: URL
        if translocated {
            guard let originalURL else { return .stay }
            source = originalURL
        } else {
            source = bundleURL
        }
        if isInside(source, anyOf: applicationsFolders) {
            return translocated ? .clearQuarantine(original: source) : .stay
        }
        return translocated || sourceIsReadOnly ? .offerMove(source: source) : .stay
    }

    private static func isInside(_ url: URL, anyOf folders: [URL]) -> Bool {
        let path = url.standardizedFileURL.path
        return folders.contains { folder in
            let folderPath = folder.standardizedFileURL.path
            return path.hasPrefix(folderPath.hasSuffix("/") ? folderPath : folderPath + "/")
        }
    }
}
#endif
