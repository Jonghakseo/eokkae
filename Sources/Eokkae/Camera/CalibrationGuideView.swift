import AppKit

/// Shown over the video until the user saves a baseline for the current camera view.
final class CalibrationGuideView: NSVisualEffectView {
    private static let padding: CGFloat = 12
    private static let cornerRadius: CGFloat = 10
    private static let text = """
    먼저 바른 자세를 기준 자세로 저장하세요
    1. 카메라를 계속 둘 자리에 놓으세요. 각도는 상관없어요.
    2. 바른 자세로 앉고, 어깨가 화면에 보이게 하세요.
    3. 보정을 누르고 5초간 바른 자세를 유지하세요.
    카메라를 옮기면 다시 보정해 주세요.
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
