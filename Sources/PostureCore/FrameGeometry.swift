import CoreGraphics

/// Landmarks are normalised to the frame (0...1 on each axis), so the same pose gives different numbers in frames
/// of different shapes. Another app running the camera can pick any format, so measurements are brought back to
/// the shape of the format Eokkae would choose (the reference), the one the baseline was saved in.
public enum FrameGeometry {
    /// Rescales x around the frame's centre so that a point keeps its true proportions in a frame of the reference's
    /// aspect ratio. Ratios of lengths (every metric except the shoulder width) then match those of the reference
    /// format, whatever part of the sensor the actual format shows.
    public static func reprojected(_ landmarks: BodyLandmarks, from actual: CGSize, to reference: CGSize) -> BodyLandmarks {
        let factor = xScale(from: actual, to: reference)
        guard factor != 1 else { return landmarks }
        func map(_ point: CGPoint) -> CGPoint {
            CGPoint(x: 0.5 + (point.x - 0.5) * factor, y: point.y)
        }
        return BodyLandmarks(
            leftShoulder: map(landmarks.leftShoulder),
            rightShoulder: map(landmarks.rightShoulder),
            nose: landmarks.nose.map(map),
            leftEye: landmarks.leftEye.map(map),
            rightEye: landmarks.rightEye.map(map),
            leftEar: landmarks.leftEar.map(map),
            rightEar: landmarks.rightEar.map(map)
        )
    }

    /// The shoulder width is a fraction of the frame, so it depends on how much of the sensor the format shows,
    /// which the system does not report. It is only compared with the baseline in frames of the same size.
    /// Baselines saved before the size was kept were taken in the reference format.
    public static func isScaleComparable(frameSize: CGSize, baselineFrameSize: CGSize?, referenceSize: CGSize) -> Bool {
        frameSize == (baselineFrameSize ?? referenceSize)
    }

    static func xScale(from actual: CGSize, to reference: CGSize) -> Double {
        guard actual.height > 0, reference.width > 0, reference.height > 0 else { return 1 }
        let actualAspect = actual.width / actual.height
        let referenceAspect = reference.width / reference.height
        return actualAspect / referenceAspect
    }
}
