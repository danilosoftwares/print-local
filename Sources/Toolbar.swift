import AppKit

final class ColorDot: NSView {
    var color: NSColor
    var selected = false {
        didSet { needsDisplay = true }
    }
    var onClick: (() -> Void)?

    init(color: NSColor) {
        self.color = color
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { nil }

    override func draw(_ dirtyRect: NSRect) {
        let ring = bounds.insetBy(dx: 1, dy: 1)
        if selected {
            NSColor.white.setStroke()
        } else {
            NSColor.white.withAlphaComponent(0.35).setStroke()
        }
        let outer = NSBezierPath(ovalIn: ring)
        outer.lineWidth = selected ? 1.7 : 1
        outer.stroke()
        color.setFill()
        NSBezierPath(ovalIn: bounds.insetBy(dx: 4.5, dy: 4.5)).fill()
    }

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }
}

final class ToolbarView: NSView {
    var onTool: ((Tool) -> Void)?
    var onColor: ((NSColor) -> Void)?
    var onWidth: ((CGFloat) -> Void)?
    var onUndo: (() -> Void)?
    var onDownload: (() -> Void)?
    var onConfirm: (() -> Void)?
    var onCancel: (() -> Void)?

    private var toolButtons: [Tool: NSButton] = [:]
    private var dots: [ColorDot] = []
    private let closeButton = NSButton()
    private let undoButton = NSButton()
    private let downloadButton = NSButton()
    private let confirmButton = NSButton()
    private let slider = NSSlider()
    private var currentTool: Tool = .rectangle
    private var veilMode: Veil = .mosaic
    private var languageObserver: NSObjectProtocol?

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: NSRect(x: 0, y: 0, width: 466, height: 88))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        layer?.isOpaque = false
        appearance = NSAppearance(named: .darkAqua)

        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.38)
        shadow.shadowOffset = NSSize(width: 0, height: -2)
        shadow.shadowBlurRadius = 16
        self.shadow = shadow

        buildColorRow()
        buildToolRow()
        select(.rectangle)
        setUndoEnabled(false)
        applyLanguage()
        languageObserver = NotificationCenter.default.addObserver(
            forName: LanguageStore.didChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.applyLanguage()
        }
    }

    required init?(coder: NSCoder) { nil }

    deinit {
        if let languageObserver {
            NotificationCenter.default.removeObserver(languageObserver)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(srgbRed: 0.11, green: 0.11, blue: 0.12, alpha: 0.96).setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 14, yRadius: 14).fill()
        NSColor.white.withAlphaComponent(0.14).setStroke()
        let border = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 14, yRadius: 14)
        border.lineWidth = 1
        border.stroke()
        NSColor.white.withAlphaComponent(0.12).setFill()
        NSBezierPath(rect: NSRect(x: 14, y: 40, width: bounds.width - 28, height: 1)).fill()
    }

    override func mouseDown(with event: NSEvent) {}

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .arrow)
    }

    func select(_ tool: Tool) {
        currentTool = tool
        for (candidate, button) in toolButtons {
            let on = candidate == tool
            button.layer?.backgroundColor = (on ? Palette.accent : NSColor.clear).cgColor
            button.contentTintColor = on ? .black : .white
        }
    }

    func setVeil(_ mode: Veil) {
        veilMode = mode
        guard let button = toolButtons[.veil] else { return }
        if mode == .mosaic {
            button.image = symbol("square.grid.3x3")
        } else {
            button.image = symbol("drop")
        }
        button.toolTip = L10n.string(mode == .mosaic ? .mosaicTip : .blurTip)
    }

    @objc private func applyLanguage() {
        for (tool, button) in toolButtons {
            button.toolTip = L10n.string(Self.tip(for: tool, veil: veilMode))
        }
        closeButton.toolTip = L10n.string(.cancelTip)
        undoButton.toolTip = L10n.string(.undoTip)
        downloadButton.toolTip = L10n.string(.downloadTip)
        confirmButton.toolTip = L10n.string(.copyTip)
        for dot in dots {
            dot.toolTip = L10n.string(.color)
        }
        slider.toolTip = L10n.string(.thickness)
    }

    private static func tip(for tool: Tool, veil: Veil) -> L10n.Text {
        switch tool {
        case .rectangle: return .rectangleTip
        case .ellipse: return .circleTip
        case .arrow: return .arrowTip
        case .pen: return .penTip
        case .text: return .textTip
        case .veil: return veil == .mosaic ? .mosaicTip : .blurTip
        }
    }

    func setUndoEnabled(_ enabled: Bool) {
        undoButton.isEnabled = enabled
        undoButton.alphaValue = enabled ? 1 : 0.35
    }

    private func buildColorRow() {
        for (index, color) in Palette.colors.enumerated() {
            let dot = ColorDot(color: color)
            dot.selected = index == 0
            dot.toolTip = L10n.string(.color)
            dot.onClick = { [weak self, weak dot] in
                guard let self, let dot else { return }
                for item in self.dots { item.selected = item === dot }
                self.onColor?(color)
            }
            dots.append(dot)
            addSubview(dot)
        }

        slider.minValue = 1
        slider.maxValue = 14
        slider.doubleValue = Double(Style.defaultWidth)
        slider.isContinuous = true
        slider.controlSize = .small
        slider.target = self
        slider.action = #selector(widthChanged(_:))
        slider.toolTip = L10n.string(.thickness)
        addSubview(slider)
    }

    private func buildToolRow() {
        configureAction(closeButton, symbol: "xmark", action: #selector(cancelClicked))
        addSubview(closeButton)

        let tools: [(Tool, String)] = [
            (.rectangle, "rectangle"),
            (.ellipse, "circle"),
            (.arrow, "arrow.up.right"),
            (.pen, "scribble"),
            (.veil, "square.grid.3x3"),
            (.text, "textformat")
        ]
        for (tool, symbolName) in tools {
            let button = toolButton(symbol: symbolName, tool: tool)
            toolButtons[tool] = button
            addSubview(button)
        }

        undoButton.bezelStyle = .shadowlessSquare
        undoButton.isBordered = false
        undoButton.imagePosition = .imageOnly
        undoButton.imageScaling = .scaleProportionallyDown
        undoButton.image = symbol("arrow.uturn.backward")
        undoButton.contentTintColor = .white
        undoButton.target = self
        undoButton.action = #selector(undoClicked)
        undoButton.wantsLayer = true
        undoButton.layer?.cornerRadius = 7
        addSubview(undoButton)

        configureAction(downloadButton, symbol: "arrow.down.circle", action: #selector(downloadClicked))
        addSubview(downloadButton)

        confirmButton.bezelStyle = .shadowlessSquare
        confirmButton.isBordered = false
        confirmButton.wantsLayer = true
        confirmButton.layer?.backgroundColor = Palette.accent.cgColor
        confirmButton.layer?.cornerRadius = 7
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .foregroundColor: NSColor.black,
            .font: NSFont.systemFont(ofSize: 13, weight: .bold)
        ]
        confirmButton.attributedTitle = NSAttributedString(string: "OK", attributes: titleAttrs)
        confirmButton.attributedAlternateTitle = NSAttributedString(string: "OK", attributes: titleAttrs)
        confirmButton.target = self
        confirmButton.action = #selector(confirmClicked)
        addSubview(confirmButton)

        layoutButtons(close: closeButton, download: downloadButton, ok: confirmButton)
    }

    private func layoutButtons(close: NSButton, download: NSButton, ok: NSButton) {
        let dotSize: CGFloat = 20
        let dotGap: CGFloat = 8
        let sliderWidth: CGFloat = 118
        let colorWidth = CGFloat(dots.count) * dotSize + CGFloat(dots.count - 1) * dotGap + 16 + sliderWidth
        var x = max(16, (bounds.width - colorWidth) / 2)
        for dot in dots {
            dot.frame = NSRect(x: x, y: 10, width: dotSize, height: dotSize)
            x += dotSize + dotGap
        }
        x += 8
        slider.frame = NSRect(x: x, y: 8, width: sliderWidth, height: 22)

        let tools = [Tool.rectangle, .ellipse, .arrow, .pen, .veil, .text]
        let buttons = [close] + tools.compactMap { toolButtons[$0] } + [undoButton, download]
        var toolX: CGFloat = 12
        let y: CGFloat = 48
        for (index, button) in buttons.enumerated() {
            if index == 7 { toolX += 8 }
            button.frame = NSRect(x: toolX, y: y, width: 32, height: 32)
            toolX += 36
        }
        ok.frame = NSRect(x: toolX + 4, y: y, width: 58, height: 32)
    }

    private func toolButton(symbol name: String, tool: Tool) -> NSButton {
        let button = NSButton()
        button.bezelStyle = .shadowlessSquare
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.image = symbol(name)
        button.contentTintColor = .white
        button.wantsLayer = true
        button.layer?.cornerRadius = 7
        button.target = self
        button.action = #selector(toolClicked(_:))
        button.tag = tool.rawValue
        return button
    }

    private func configureAction(_ button: NSButton, symbol name: String, action: Selector) {
        button.bezelStyle = .shadowlessSquare
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.image = symbol(name)
        button.contentTintColor = .white
        button.wantsLayer = true
        button.layer?.cornerRadius = 7
        button.target = self
        button.action = action
    }

    private func symbol(_ name: String) -> NSImage? {
        let base = NSImage(systemSymbolName: name, accessibilityDescription: nil)
        return base?.withSymbolConfiguration(.init(pointSize: 14, weight: .medium)) ?? base
    }

    @objc private func toolClicked(_ sender: NSButton) {
        guard let tool = Tool(rawValue: sender.tag) else { return }
        select(tool)
        onTool?(tool)
    }

    @objc private func widthChanged(_ sender: NSSlider) {
        onWidth?(CGFloat(sender.doubleValue))
    }

    @objc private func undoClicked() { onUndo?() }
    @objc private func downloadClicked() { onDownload?() }
    @objc private func confirmClicked() { onConfirm?() }
    @objc private func cancelClicked() { onCancel?() }
}
