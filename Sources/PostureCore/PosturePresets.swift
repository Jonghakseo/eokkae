import Foundation

/// A calibration kept under a name, e.g. one for each desk or chair.
public struct PosturePreset: Codable, Equatable, Identifiable {
    public let id: UUID
    public var name: String
    public var metrics: PostureMetrics
    /// The pose saved at calibration, drawn as a ghost behind the current one (in the window and on the alert).
    /// Missing for calibrations made before it existed.
    public var landmarks: BodyLandmarks?

    public init(id: UUID = UUID(), name: String, metrics: PostureMetrics, landmarks: BodyLandmarks? = nil) {
        self.id = id
        self.name = name
        self.metrics = metrics
        self.landmarks = landmarks
    }
}

/// The calibrations saved for one camera view, in the order they were made, and the one posture is judged against.
/// One is always selected unless there are none.
public struct PosturePresets: Codable, Equatable {
    /// The first calibration is made without asking for a name.
    public static let firstName = "기본"

    public private(set) var all: [PosturePreset] = []
    private var selectedID: UUID?

    public init() {}

    public var selected: PosturePreset? {
        all.first { $0.id == selectedID } ?? all.first
    }

    /// The last one stays, because without any nothing can be judged.
    public var canRemove: Bool { all.count > 1 }

    /// A name to start from for the next preset, not taken by another.
    public var suggestedName: String {
        let names = Set(all.map(\.name))
        var number = all.count + 1
        while names.contains("프리셋 \(number)") { number += 1 }
        return "프리셋 \(number)"
    }

    /// Saves a calibration: as a new, selected preset when it has a name, over the selected one otherwise.
    public mutating func save(_ result: CalibrationResult, asNew name: String? = nil) {
        if name == nil, let index = all.firstIndex(where: { $0.id == selected?.id }) {
            all[index].metrics = result.metrics
            all[index].landmarks = result.landmarks
            return
        }
        let preset = PosturePreset(name: name ?? Self.firstName, metrics: result.metrics, landmarks: result.landmarks)
        all.append(preset)
        selectedID = preset.id
    }

    public mutating func select(_ id: UUID) {
        guard all.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    public mutating func rename(_ id: UUID, to name: String) {
        guard let name = Self.cleanName(name), let index = all.firstIndex(where: { $0.id == id }) else { return }
        all[index].name = name
    }

    public mutating func remove(_ id: UUID) {
        guard canRemove else { return }
        all.removeAll { $0.id == id }
        selectedID = selected?.id
    }

    /// The name without the spaces around it, nil when nothing is left.
    public static func cleanName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
