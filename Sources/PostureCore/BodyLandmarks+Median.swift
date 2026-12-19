import CoreGraphics

extension BodyLandmarks {
    /// Point-by-point median, so a few jittery frames during calibration do not move the saved pose.
    /// An optional point is kept when any sample saw it.
    public static func median(of samples: [BodyLandmarks]) -> BodyLandmarks? {
        guard let leftShoulder = medianPoint(samples.map(\.leftShoulder)),
              let rightShoulder = medianPoint(samples.map(\.rightShoulder)) else {
            return nil
        }
        return BodyLandmarks(
            leftShoulder: leftShoulder,
            rightShoulder: rightShoulder,
            nose: medianPoint(samples.compactMap(\.nose)),
            leftEye: medianPoint(samples.compactMap(\.leftEye)),
            rightEye: medianPoint(samples.compactMap(\.rightEye)),
            leftEar: medianPoint(samples.compactMap(\.leftEar)),
            rightEar: medianPoint(samples.compactMap(\.rightEar))
        )
    }

    private static func medianPoint(_ points: [CGPoint]) -> CGPoint? {
        guard let x = points.map({ Double($0.x) }).median(), let y = points.map({ Double($0.y) }).median() else {
            return nil
        }
        return CGPoint(x: x, y: y)
    }
}
