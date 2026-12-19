import AppKit

/// Shown over the video until the user saves a baseline for the current camera view.
final class CalibrationGuideView: NSVisualEffectView {
    private static let padding: CGFloat = 12
    private static let cornerRadius: CGFloat = 10
    private static let text = """
    Set your good posture first
    1. Put the camera where it will stay. Any angle works.
    2. Sit the way you want to sit, shoulders in view.
    3. Click Calibrate and hold still for 5 seconds.
    Recalibrate whenever you move the camera.
    """

    private let label = NSTextField(wrappingLabelWithString: CalibrationGuideView.text)

    init() {
        super.init(frame: .zero)
        material = .hudWindow
        blendingMode = .withinWindow
        state = .active
        appearance = NSAppearance(named: .darkAqua)
        wantsLayer = true
        layer?.cornerRadius = Self.cornerRadius
        layer?.masksToBounds = true
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.textColor = .white
        addSubview(label)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    func fittingSize(forWidth width: CGFloat) -> NSSize {
        label.preferredMaxLayoutWidth = width - Self.padding * 2
        let size = label.fittingSize
        return NSSize(width: width, height: size.height + Self.padding * 2)
    }

    override func layout() {
        super.layout()
        label.frame = bounds.insetBy(dx: Self.padding, dy: Self.padding)
    }
}
