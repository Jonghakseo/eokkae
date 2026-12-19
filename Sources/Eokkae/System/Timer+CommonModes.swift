import Foundation

extension Timer {
    /// A main run loop timer that also fires while a menu is open or a window is being dragged,
    /// which the default mode of `scheduledTimer` would pause.
    @discardableResult
    static func scheduledInCommonModes(
        withTimeInterval interval: TimeInterval,
        repeats: Bool,
        block: @escaping @Sendable (Timer) -> Void
    ) -> Timer {
        let timer = Timer(timeInterval: interval, repeats: repeats, block: block)
        RunLoop.main.add(timer, forMode: .common)
        return timer
    }
}
