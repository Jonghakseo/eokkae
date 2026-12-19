import CoreGraphics

extension BodyLandmarks {
    public var shoulderMidpoint: CGPoint {
        CGPoint(x: (leftShoulder.x + rightShoulder.x) / 2, y: (leftShoulder.y + rightShoulder.y) / 2)
    }

    public func translated(byX dx: CGFloat, y dy: CGFloat) -> BodyLandmarks {
        func move(_ point: CGPoint) -> CGPoint { CGPoint(x: point.x + dx, y: point.y + dy) }
        return BodyLandmarks(
            leftShoulder: move(leftShoulder),
            rightShoulder: move(rightShoulder),
            nose: nose.map(move),
            leftEye: leftEye.map(move),
            rightEye: rightEye.map(move),
            leftEar: leftEar.map(move),
            rightEar: rightEar.map(move)
        )
    }

    /// Slides this (baseline) pose so its shoulder midpoint sits on `current`'s.
    /// It is never rescaled: a head that came closer to the screen should still look bigger than the ghost.
    public func aligningShoulders(with current: BodyLandmarks) -> BodyLandmarks {
        let from = shoulderMidpoint
        let to = current.shoulderMidpoint
        return translated(byX: to.x - from.x, y: to.y - from.y)
    }
}
