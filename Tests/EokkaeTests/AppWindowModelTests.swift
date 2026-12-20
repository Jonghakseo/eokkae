import Foundation
import PostureCore
import Testing
@testable import Eokkae

@MainActor
struct AppWindowModelTests {
    private static let defaultsSuite = "dev.nookpi.eokkae.tests.window-model"

    /// A model on a monitor that never starts its camera, with settings kept apart from the user's.
    private static func make() throws -> (model: AppWindowModel, store: SettingsStore) {
        let defaults = try #require(UserDefaults(suiteName: defaultsSuite))
        defaults.removePersistentDomain(forName: defaultsSuite)
        let store = SettingsStore(defaults: defaults)
        let history = InMemoryHistory()
        let monitor = PostureMonitor(settingsStore: store, recorder: PostureRecorder(store: history))
        return (AppWindowModel(monitor: monitor, history: history, updates: UpdateController()), store)
    }

    @Test func aChoiceInTheWindowReachesTheMonitorAndComesBackSaved() throws {
        let (model, store) = try Self.make()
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
        let (model, store) = try Self.make()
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
        let (model, _) = try Self.make()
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

    @Test func theSavedPoseIsNotDrawnInAnotherAppsCameraFormat() throws {
        let (model, _) = try Self.make()
        let pose = BodyLandmarks(leftShoulder: CGPoint(x: 0.3, y: 0.4), rightShoulder: CGPoint(x: 0.7, y: 0.4))
        var settings = MonitorSettings()
        settings.baselineLandmark = pose
        model.show(settings)
        let frame = FrameAnalysis(frameSize: CGSize(width: 3, height: 4), landmarks: pose, deviations: nil, thresholds: .standard, instantIssues: [])
        model.show(frame)
        #expect(model.baselinePose == pose)
        var shared = frame
        shared.isCameraShared = true
        model.show(shared)
        #expect(model.baselinePose == nil)
    }

    @Test func theLiveFrameGoesWhenTheWindowStopsShowingTheCamera() throws {
        let (model, _) = try Self.make()
        model.windowVisibilityChanged(true)
        model.show(FrameAnalysis.empty(frameSize: CGSize(width: 3, height: 4), thresholds: .standard))
        #expect(model.analysis != nil)
        model.open(.alerts)
        #expect(model.analysis == nil)
        model.open(.now)
        model.show(FrameAnalysis.empty(frameSize: CGSize(width: 3, height: 4), thresholds: .standard))
        model.windowVisibilityChanged(false)
        #expect(model.analysis == nil)
    }
}

private final class InMemoryHistory: PostureHistoryStore {
    private var stored: [PostureMinuteRecord] = []

    func append(_ record: PostureMinuteRecord) throws {
        stored.append(record)
    }

    func records(in interval: DateInterval) throws -> [PostureMinuteRecord] {
        stored.filter { interval.contains($0.minute) }
    }

    func deleteAll() throws {
        stored.removeAll()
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
