import Foundation

/// A macOS system sound from /System/Library/Sounds, or none.
public enum AlertSound: String, CaseIterable, Codable {
    case off
    case basso = "Basso"
    case blow = "Blow"
    case bottle = "Bottle"
    case frog = "Frog"
    case funk = "Funk"
    case glass = "Glass"
    case hero = "Hero"
    case morse = "Morse"
    case ping = "Ping"
    case pop = "Pop"
    case purr = "Purr"
    case sosumi = "Sosumi"
    case submarine = "Submarine"
    case tink = "Tink"

    public var systemSoundName: String? {
        self == .off ? nil : rawValue
    }

    public var title: String {
        self == .off ? "Off" : rawValue
    }
}

extension PostureIssue {
    /// Issues that count as turtle neck. A front camera sees a forward head either as the head
    /// coming closer and the chin dropping (headForward) or as the head sinking toward the shoulders (slouching).
    public static let turtleNeck: Set<PostureIssue> = [.headForward, .slouching]
}

/// Decides when to play the turtle neck sound: once when the alert starts, then again every
/// `repeatInterval` while it lasts. Clearing the alert re-arms it.
public struct SoundCue {
    private let repeatInterval: TimeInterval
    private var lastPlayedAt: TimeInterval?

    public init(repeatInterval: TimeInterval) {
        self.repeatInterval = repeatInterval
    }

    public mutating func update(isActive: Bool, at time: TimeInterval) -> Bool {
        guard isActive else {
            lastPlayedAt = nil
            return false
        }
        if let lastPlayedAt, time - lastPlayedAt < repeatInterval { return false }
        lastPlayedAt = time
        return true
    }

    public static func isTurtleNeck(_ alert: MonitorAlert?) -> Bool {
        guard case .posture(let issues) = alert else { return false }
        return !issues.isDisjoint(with: PostureIssue.turtleNeck)
    }
}
