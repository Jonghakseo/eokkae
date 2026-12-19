import AppKit
import EokkaeArt

@MainActor
final class AlertBannerPanel {
    private static let horizontalPadding: CGFloat = 20
    private static let verticalPadding: CGFloat = 14
    private static let iconSize: CGFloat = 36
    private static let iconSpacing: CGFloat = 14
    private static let cornerRadius: CGFloat = 14
    private static let topMargin: CGFloat = 12
    private static let maxTextWidth: CGFloat = 460
    // Keeps a banner with the camera thumbnail under about 700pt wide.
    private static let maxTextWidthBesideCamera: CGFloat = 440
    private static let defaultCameraAspectRatio: CGFloat = 4 / 3
    private static let adviceSpacing: CGFloat = 2
    private static let textSpacing: CGFloat = 3
    private static let titleFontSizeDelta: CGFloat = 3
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
    let camera = AlertCameraView(aspectRatio: defaultCameraAspectRatio)
    private var shownText: AlertText?
    private var showsCamera = false
    private var tint = PostureTint.issue
    private var fadeGeneration = 0

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        configurePanel()
        configureSubviews()
    }

    /// With `showsCamera` the live camera thumbnail takes the posture icon's place.
    /// `tint` colors the background: orange for an alert, green for praise.
    func show(_ text: AlertText, showsCamera: Bool, tint: PostureTint = .issue) {
        let isFading = cancelFade()
        guard shownText != text || self.showsCamera != showsCamera || self.tint != tint || !panel.isVisible || isFading else { return }
        shownText = text
        self.showsCamera = showsCamera
        self.tint = tint
        content.layer?.backgroundColor = tint.color.cgColor
        message.stringValue = text.message
        hint.stringValue = text.hint
        icon.image = NSImage.postureGlyph(pose: text.pose, size: NSSize(width: Self.iconSize, height: Self.iconSize), color: .white)
        icon.isHidden = showsCamera
        camera.isHidden = !showsCamera
        let textWidth = showsCamera ? Self.maxTextWidthBesideCamera : Self.maxTextWidth
        message.preferredMaxLayoutWidth = textWidth
        advice.preferredMaxLayoutWidth = textWidth
        if !showsCamera { setAdvice([]) }
        resizeToFit()
        panel.orderFrontRegardless()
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
        content.layer?.cornerRadius = Self.cornerRadius
        content.addGestureRecognizer(NSClickGestureRecognizer(target: self, action: #selector(clicked)))

        camera.isHidden = true
        let row = NSStackView(views: [icon, camera, textColumn()])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = Self.iconSpacing
        row.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: Self.horizontalPadding),
            row.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -Self.horizontalPadding),
            row.topAnchor.constraint(equalTo: content.topAnchor, constant: Self.verticalPadding),
            row.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -Self.verticalPadding),
        ])
        panel.contentView = content
    }

    private func configureIcon() {
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.widthAnchor.constraint(equalToConstant: Self.iconSize).isActive = true
        icon.heightAnchor.constraint(equalToConstant: Self.iconSize).isActive = true
    }

    private func configureMessage() {
        message.font = .systemFont(ofSize: NSFont.systemFontSize + Self.titleFontSizeDelta, weight: .semibold)
        message.textColor = .white
        message.maximumNumberOfLines = Self.maxMessageLines
        message.preferredMaxLayoutWidth = Self.maxTextWidth
        hint.font = .systemFont(ofSize: NSFont.systemFontSize)
        hint.textColor = NSColor.white.withAlphaComponent(Self.hintAlpha)
        advice.font = .systemFont(ofSize: NSFont.systemFontSize, weight: .medium)
        advice.textColor = .white
        advice.preferredMaxLayoutWidth = Self.maxTextWidth
        advice.isHidden = true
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
