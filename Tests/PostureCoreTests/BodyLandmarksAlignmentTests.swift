import CoreGraphics
import Testing
@testable import PostureCore

struct BodyLandmarksAlignmentTests {
    private let baseline = BodyLandmarks(
        leftShoulder: CGPoint(x: 0.3, y: 0.2),
        rightShoulder: CGPoint(x: 0.7, y: 0.2),
        nose: CGPoint(x: 0.5, y: 0.6),
        leftEar: CGPoint(x: 0.45, y: 0.62)
    )

    @Test func shoulderMidpointIsBetweenTheShoulders() {
        #expect(baseline.shoulderMidpoint == CGPoint(x: 0.5, y: 0.2))
    }

    @Test func ghostSlidesOntoCurrentShouldersWithoutRescaling() {
        // The person moved right and sat closer: wider shoulders, centred lower.
        let current = BodyLandmarks(leftShoulder: CGPoint(x: 0.4, y: 0.1), rightShoulder: CGPoint(x: 1.0, y: 0.1))
        let ghost = baseline.aligningShoulders(with: current)
        #expect(ghost.shoulderMidpoint == current.shoulderMidpoint)
        #expect(abs(ghost.leftShoulder.distance(to: ghost.rightShoulder) - 0.4) < 1e-9)
        #expect(abs((ghost.nose?.x ?? 0) - 0.7) < 1e-9)
        #expect(abs((ghost.nose?.y ?? 0) - 0.5) < 1e-9)
        #expect(abs((ghost.leftEar?.x ?? 0) - 0.65) < 1e-9)
        #expect(ghost.rightEar == nil)
    }

    @Test func alignedToItselfIsUnchanged() {
        #expect(baseline.aligningShoulders(with: baseline) == baseline)
    }
}
