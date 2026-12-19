import Foundation

enum AppVersion {
    private static let versionKey = "CFBundleShortVersionString"
    private static let unbundledLabel = "개발 빌드"

    static var label: String {
        guard let version = Bundle.main.object(forInfoDictionaryKey: versionKey) as? String else {
            return unbundledLabel
        }
        return "버전 \(version)"
    }
}
