import AppKit
import EokkaeArt

@MainActor
final class AlertBannerPanel {
    private static let topMargin: CGFloat = 12
    private static let adviceSpacing: CGFloat = 2
    private static let textSpacing: CGFloat = 3
    private static let hintAlpha: CGFloat = 0.85
    private static let maxMessageLines = 2
    private static let fadeOutDuration: TimeInterval = 0.35

    var onClick: (() -> Void)?

    private let panel: NSPanel
    private let message = NSTextField(wrappingLabelWithString: "")
    private let hint = NSTextField(labelWithString: "")
    private let advice = NSTextField(wrappingLabelWithString: "")
    private let icon = NSImageView()
    private let content = NSView()
    private let row = NSStackView()
    let camera: AlertCameraView
    private var metrics: BannerMetrics
    private var paddingConstraints: (leading: NSLayoutConstraint, trailing: NSLayoutConstraint, top: NSLayoutConstraint, bottom: NSLayoutConstraint)?
    private var iconConstraints: (width: NSLayoutConstraint, height: NSLayoutConstraint)?
    private var shownText: AlertText?
    private var showsCamera = false
    private var tint = PostureTint.issue
    private var fadeGeneration = 0

    init(metrics: BannerMetrics) {
        self.metrics = metrics
        camera = AlertCameraView(metrics: metrics)
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        configurePanel()
        configureSubviews()
        applyMetrics()
    }

    /// With `showsCamera` the live camera thumbnail takes the posture icon's place.
    /// `tint` colors the background: orange for an alert, green for praise.
    func show(_ text: AlertText, showsCamera: Bool, tint: PostureTint = .issue) {
        let isFading = cancelFade()
        guard shownText != text || self.showsCamera != showsCamera || self.tint != tint || !panel.isVisible || isFading else { return }
        prepare(text, showsCamera: showsCamera, tint: tint)
        resizeToFit()
        panel.orderFrontRegardless()
    }

    /// Lays the banner out for `text` without putting it on screen.
    func prepare(_ text: AlertText, showsCamera: Bool, tint: PostureTint = .issue) {
        shownText = text
        self.showsCamera = showsCamera
        self.tint = tint
        content.layer?.backgroundColor = tint.color.cgColor
        message.stringValue = text.message
        hint.stringValue = text.hint
        renderIcon()
        icon.isHidden = showsCamera
        camera.isHidden = !showsCamera
        updateTextWidths()
        if !showsCamera { setAdvice([]) }
    }

    /// Switches to another banner size; a banner on screen changes size at once.
    func apply(_ metrics: BannerMetrics) {
        guard metrics != self.metrics else { return }
        self.metrics = metrics
        applyMetrics()
        if panel.isVisible { resizeToFit() }
    }

    /// The banner's drawing, for rendering it off screen (the App Store screenshots); the app only shows the panel.
    var contentView: NSView {
        content
    }

    /// The size the banner takes for what it shows now.
    var contentSize: NSSize {
        content.layoutSubtreeIfNeeded()
        return content.fittingSize
    }

    /// One line per current issue under the message; an empty list hides them.
    func setAdvice(_ lines: [String]) {
        let text = lines.joined(separator: "\n")
        guard text != advice.stringValue else { return }
        advice.stringValue = text
        advice.isHidden = text.isEmpty
        if panel.isVisible { resizeToFit() }
    }

    func refit() {
        if panel.isVisible { resizeToFit() }
    }

    func hide() {
        cancelFade()
        panel.orderOut(nil)
    }

    /// Fades the banner out. `completion` runs only if nothing showed the banner again meanwhile.
    func fadeOut(completion: @escaping () -> Void) {
        guard panel.isVisible else {
            completion()
            return
        }
        fadeGeneration += 1
        let generation = fadeGeneration
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeOutDuration
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                guard let self, generation == self.fadeGeneration else { return }
                self.panel.orderOut(nil)
                self.panel.alphaValue = 1
                completion()
            }
        }
    }

    /// Stops a running fade and makes the banner opaque again. Returns whether a fade was running.
    @discardableResult
    private func cancelFade() -> Bool {
        let wasFading = panel.alphaValue < 1
        fadeGeneration += 1
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            panel.animator().alphaValue = 1
        }
        return wasFading
    }

    private func configurePanel() {
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isReleasedWhenClosed = false
    }

    private func configureSubviews() {
        configureIcon()
        configureMessage()
        content.wantsLayer = true
        content.layer?.backgroundColor = tint.color.cgColor
        content.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(clicked)))

        camera.isHidden = true
        [icon, camera, textColumn()].forEach(row.addArrangedSubview)
        row.orientation = .horizontal
        row.alignment = .centerY
        row.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(row)
        let padding = (
            leading: row.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            trailing: content.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            top: row.topAnchor.constraint(equalTo: content.topAnchor),
            bottom: content.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        )
        NSLayoutConstraint.activate([padding.leading, padding.trailing, padding.top, padding.bottom])
        paddingConstraints = padding
        panel.contentView = content
    }

    private func configureIcon() {
        icon.setContentHuggingPriority(.required, for: .horizontal)
        let size = (width: icon.widthAnchor.constraint(equalToConstant: 0), height: icon.heightAnchor.constraint(equalToConstant: 0))
        NSLayoutConstraint.activate([size.width, size.height])
        iconConstraints = size
    }

    private func configureMessage() {
        message.textColor = .white
        message.maximumNumberOfLines = Self.maxMessageLines
        hint.textColor = NSColor.white.withAlphaComponent(Self.hintAlpha)
        advice.textColor = .white
        advice.isHidden = true
    }

    /// Sizes every part for the current banner size.
    private func applyMetrics() {
        message.font = .systemFont(ofSize: metrics.titleFontSize, weight: .semibold)
        hint.font = .systemFont(ofSize: metrics.bodyFontSize)
        advice.font = .systemFont(ofSize: metrics.bodyFontSize, weight: .medium)
        content.layer?.cornerRadius = metrics.cornerRadius
        row.spacing = metrics.spacing
        paddingConstraints?.leading.constant = metrics.horizontalPadding
        paddingConstraints?.trailing.constant = metrics.horizontalPadding
        paddingConstraints?.top.constant = metrics.verticalPadding
        paddingConstraints?.bottom.constant = metrics.verticalPadding
        iconConstraints?.width.constant = metrics.iconSize
        iconConstraints?.height.constant = metrics.iconSize
        camera.apply(metrics)
        renderIcon()
        updateTextWidths()
    }

    private func renderIcon() {
        guard let shownText else { return }
        let size = NSSize(width: metrics.iconSize, height: metrics.iconSize)
        icon.image = NSImage.postureGlyph(pose: shownText.pose, size: size, color: .white)
    }

    private func updateTextWidths() {
        let width = showsCamera ? metrics.maxTextWidthBesideCamera : metrics.maxTextWidth
        message.preferredMaxLayoutWidth = width
        advice.preferredMaxLayoutWidth = width
    }

    private func textColumn() -> NSStackView {
        let column = NSStackView(views: [message, advice, hint])
        column.orientation = .vertical
        column.alignment = .leading
        column.spacing = Self.textSpacing
        column.setCustomSpacing(Self.textSpacing + Self.adviceSpacing, after: message)
        column.setCustomSpacing(Self.textSpacing + Self.adviceSpacing, after: advice)
        return column
    }

    private func resizeToFit() {
        guard let content = panel.contentView, let screen = NSScreen.main else { return }
        content.layoutSubtreeIfNeeded()
        let size = content.fittingSize
        guard panel.frame.size != size || !panel.isVisible else { return }
        let origin = NSPoint(
            x: screen.visibleFrame.midX - size.width / 2,
            y: screen.visibleFrame.maxY - size.height - Self.topMargin
        )
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    @objc private func clicked() {
        onClick?()
    }
}
