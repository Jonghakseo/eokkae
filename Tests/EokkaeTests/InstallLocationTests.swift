#if !APP_STORE
import Foundation
import Testing
@testable import Eokkae

struct InstallLocationTests {
    private let folders = [
        URL(fileURLWithPath: "/Applications"),
        URL(fileURLWithPath: "/Users/me/Applications"),
    ]
    private let translocated = URL(
        fileURLWithPath: "/private/var/folders/ry/T/AppTranslocation/8B41644D-6631/d/Eokkae.app"
    )

    private func action(_ bundle: URL, original: URL? = nil, readOnly: Bool = false) -> InstallLocation.Action {
        InstallLocation.action(
            runningAt: bundle,
            originalURL: original,
            sourceIsReadOnly: readOnly,
            applicationsFolders: folders
        )
    }

    @Test func aCopyRunFromTheApplicationsFolderStays() {
        #expect(action(URL(fileURLWithPath: "/Applications/Eokkae.app")) == .stay)
        #expect(action(URL(fileURLWithPath: "/Users/me/Applications/Eokkae.app")) == .stay)
    }

    @Test func aTranslocatedCopyInTheApplicationsFolderLosesItsQuarantine() {
        let original = URL(fileURLWithPath: "/Applications/Eokkae.app")
        #expect(action(translocated, original: original) == .clearQuarantine(original: original))
    }

    @Test func aTranslocatedCopyFromTheDMGOffersToMove() {
        let original = URL(fileURLWithPath: "/Volumes/Eokkae/Eokkae.app")
        #expect(action(translocated, original: original, readOnly: true) == .offerMove(source: original))
    }

    @Test func aTranslocatedCopyFromDownloadsOffersToMove() {
        let original = URL(fileURLWithPath: "/Users/me/Downloads/Eokkae.app")
        #expect(action(translocated, original: original) == .offerMove(source: original))
    }

    @Test func aCopyOpenedFromAMountedDMGOffersToMove() {
        let bundle = URL(fileURLWithPath: "/Volumes/Eokkae/Eokkae.app")
        #expect(action(bundle, readOnly: true) == .offerMove(source: bundle))
    }

    @Test func aBuildRunFromItsBuildFolderStays() {
        #expect(action(URL(fileURLWithPath: "/Users/me/shoulder/build/Eokkae.app")) == .stay)
    }

    @Test func aTranslocatedCopyWithNoKnownOriginStays() {
        #expect(action(translocated) == .stay)
    }

    @Test func aFolderOnlyNamedLikeApplicationsIsNotOne() {
        let original = URL(fileURLWithPath: "/ApplicationsOld/Eokkae.app")
        #expect(action(translocated, original: original) == .offerMove(source: original))
    }
}
#endif
