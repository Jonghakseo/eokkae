#if !APP_STORE
import AppKit

/// Puts Eokkae where Sparkle can update it, at launch (see InstallLocation): a translocated copy in the Applications
/// folder loses its quarantine flag and relaunches, and a copy run from the DMG or a download folder offers to copy
/// itself into the Applications folder.
@MainActor
enum AppMover {
    private static let quarantineAttribute = "com.apple.quarantine"
    private static let suppressKey = "AppMoverSuppressMoveOffer"

    /// Returns true when Eokkae is relaunching from another place and this run should start nothing.
    static func relaunchFromApplicationsIfNeeded(bundleURL: URL = Bundle.main.bundleURL) -> Bool {
        let originalURL = InstallLocation.isTranslocated(bundleURL) ? originalURL(ofTranslocated: bundleURL) : nil
        let source = originalURL ?? bundleURL
        let action = InstallLocation.action(
            runningAt: bundleURL,
            originalURL: originalURL,
            sourceIsReadOnly: isOnReadOnlyVolume(source),
            applicationsFolders: applicationsFolders
        )
        switch action {
        case .stay:
            return false
        case let .clearQuarantine(original):
            return clearQuarantine(at: original) && relaunch(at: original)
        case let .offerMove(source):
            guard userAgreesToMove() else { return false }
            do {
                return relaunch(at: try copyIntoApplications(source))
            } catch {
                showMoveFailure(error)
                return false
            }
        }
    }

    private static var applicationsFolders: [URL] {
        [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true),
        ]
    }

    /// macOS tells the path the user opened only through Security's SecTranslocateCreateOriginalPathForURL, which
    /// is not in its headers, so it is looked up at run time.
    private static func originalURL(ofTranslocated url: URL) -> URL? {
        typealias Function = @convention(c) (CFURL, UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFURL>?
        guard let security = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_LAZY),
              let symbol = dlsym(security, "SecTranslocateCreateOriginalPathForURL") else { return nil }
        let function = unsafeBitCast(symbol, to: Function.self)
        return function(url as CFURL, nil)?.takeRetainedValue() as URL?
    }

    private static func isOnReadOnlyVolume(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly ?? false
    }

    /// The bundle and everything in it, so no part of it sends macOS back to translocating it.
    private static func clearQuarantine(at url: URL) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/xattr")
        process.arguments = ["-dr", quarantineAttribute, url.path]
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return false
        }
        return !hasQuarantine(url)
    }

    private static func hasQuarantine(_ url: URL) -> Bool {
        getxattr(url.path, quarantineAttribute, nil, 0, 0, 0) >= 0
    }

    private static func userAgreesToMove() -> Bool {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: suppressKey) else { return false }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "Eokkae를 응용 프로그램 폴더로 옮길까요?"
        alert.informativeText = "다운로드한 위치에서 실행하면 새 버전을 받을 수 없어요. 옮기면 응용 프로그램 폴더에서 다시 열려요."
        alert.addButton(withTitle: "옮기기")
        alert.addButton(withTitle: "나중에")
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = "다시 묻지 않기"
        let agreed = alert.runModal() == .alertFirstButtonReturn
        if !agreed, alert.suppressionButton?.state == .on {
            defaults.set(true, forKey: suppressKey)
        }
        return agreed
    }

    /// Into /Applications, or ~/Applications for a user who may not write there. An older copy goes to the Trash.
    private static func copyIntoApplications(_ source: URL) throws -> URL {
        let fileManager = FileManager.default
        let system = applicationsFolders[0]
        let folder = fileManager.isWritableFile(atPath: system.path) ? system : applicationsFolders[1]
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let destination = folder.appendingPathComponent(source.lastPathComponent, isDirectory: true)
        if fileManager.fileExists(atPath: destination.path) {
            try fileManager.trashItem(at: destination, resultingItemURL: nil)
        }
        try fileManager.copyItem(at: source, to: destination)
        _ = clearQuarantine(at: destination)
        return destination
    }

    /// Opens the app at `url` once this process has quit, since a second Eokkae quits while this one holds the
    /// instance lock.
    private static func relaunch(at url: URL) -> Bool {
        let pid = ProcessInfo.processInfo.processIdentifier
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [
            "-c",
            "while /bin/kill -0 \(pid) 2>/dev/null; do /bin/sleep 0.2; done; /usr/bin/open \"$1\"",
            "sh",
            url.path,
        ]
        do {
            try process.run()
        } catch {
            return false
        }
        NSApp.terminate(nil)
        return true
    }

    private static func showMoveFailure(_ error: Error) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Eokkae를 옮기지 못했어요"
        alert.informativeText = "Finder에서 Eokkae를 응용 프로그램 폴더로 끌어다 놓은 뒤 거기서 다시 열어 주세요.\n\n\(error.localizedDescription)"
        alert.runModal()
    }
}
#endif
