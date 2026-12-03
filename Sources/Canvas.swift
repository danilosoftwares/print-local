import AppKit

final class KeyWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class CanvasView: NSView, NSTextFieldDelegate {
    let source: CGImage
    private let photo: NSImage
    private let toolbar = ToolbarView()
    private let hud = NSTextField(labelWithString: "")

    var onDownload: ((CGImage, CGFloat) throws -> Void)?
    var onCopy: ((CGImage, CGFloat) -> Void)?
    var onClose: (() -> Void)?

    private var selection: CGRect?
    private var shapes: [AnnotShape] = []
    private var tool: Tool = .rectangle
    private var color: NSColor = Palette.colors[0]
    private var lineWidth: CGFloat = Style.defaultWidth
    private var veil: Veil = .mosaic
    private var veilImages: [Veil: NSImage] = [:]
    private var interaction: Interaction = .none
    private var textField: NSTextField?
    private var pushedCursor = false
    private var hudToken = 0
    private var languageObserver: NSObjectProtocol?

    private enum Interaction {
        case none
        case rubber(start: CGPoint, current: CGPoint)
        case resize(Handle)
        case rect(start: CGPoint, current: CGPoint)
        case ellipse(start: CGPoint, current: CGPoint)
        case arrow(start: CGPoint, current: CGPoint)
        case pen([CGPoint])
        case veil([CGPoint])
    }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    init(source: CGImage, pointSize: NSSize) {
        self.source = source
        self.photo = NSImage(cgImage: source, size: pointSize)
        super.init(frame: NSRect(origin: .zero, size: pointSize))
        wantsLayer = false
        addSubview(toolbar)
        toolbar.isHidden = true
        wireToolbar()

        hud.alignment = .center
        hud.font = .systemFont(ofSize: 14, weight: .semibold)
        hud.textColor = .white
        hud.drawsBackground = false
        hud.isBezeled = false
        hud.isBordered = false
        hud.isEditable = false
        hud.isHidden = true
        hud.wantsLayer = true
        hud.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.78).cgColor
        hud.layer?.cornerRadius = 8
        addSubview(hud)
        languageObserver = NotificationCenter.default.addObserver(
            forName: LanguageStore.didChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.languageDidChange()
        }
    }

    deinit {
        if let languageObserver {
            NotificationCenter.default.removeObserver(languageObserver)
        }
    }

    required init?(coder: NSCoder) { nil }

    func pushCrosshair() {
        guard !pushedCursor else { return }
        NSCursor.crosshair.push()
        pushedCursor = true
    }

    func popCursor() {
        guard pushedCursor else { return }
        NSCursor.pop()
        pushedCursor = false
    }

    func seedPreview() {
        selection = CGRect(x: 150, y: 70, width: 500, height: 320)
        let red = Palette.colors[0]
        shapes = [
            .rect(CGRect(x: 190, y: 110, width: 170, height: 90), red, 3),
            .ellipse(CGRect(x: 210, y: 230, width: 72, height: 72), red, 3),
            .arrow(CGPoint(x: 400, y: 140), CGPoint(x: 560, y: 210), red, 3),
            .pen([
                CGPoint(x: 390, y: 260),
                CGPoint(x: 430, y: 300),
                CGPoint(x: 400, y: 330),
                CGPoint(x: 470, y: 320)
            ], red, 3),
            .text(CGPoint(x: 470, y: 250), L10n.string(.sampleNoteShort), red, Style.textSize)
        ]
        toolbar.isHidden = false
        toolbar.setUndoEnabled(true)
        placeChrome()
        needsDisplay = true
    }

    func showDocumentation(
        selection: CGRect?,
        shapes: [AnnotShape],
        tool: Tool,
        veilMode: Veil,
        rubber: (CGPoint, CGPoint)?
    ) {
        self.selection = selection
        self.shapes = shapes
        self.tool = tool
        veil = veilMode
        toolbar.select(tool)
        if tool == .veil {
            toolbar.setVeil(veilMode)
        }
        toolbar.setUndoEnabled(!shapes.isEmpty)
        if let rubber {
            interaction = .rubber(start: rubber.0, current: rubber.1)
            toolbar.isHidden = true
        } else if selection != nil {
            interaction = .none
            toolbar.isHidden = false
            placeChrome()
        } else {
            interaction = .none
            toolbar.isHidden = true
        }
        needsDisplay = true
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func resetCursorRects() {
        discardCursorRects()
        addCursorRect(bounds, cursor: .arrow)
        if let selection {
            let cursor: NSCursor = tool == .text ? .iBeam : .crosshair
            addCursorRect(selection, cursor: cursor)
            for handle in Handle.hitOrder {
                let center = handle.point(in: selection)
                let rect = CGRect(x: center.x - 8, y: center.y - 8, width: 16, height: 16)
                addCursorRect(rect, cursor: handle.cursor)
            }
        } else {
            addCursorRect(bounds, cursor: .crosshair)
        }
        if !toolbar.isHidden {
            addCursorRect(toolbar.frame, cursor: .arrow)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.imageInterpolation = .high
        photo.draw(in: bounds)
        NSColor.black.withAlphaComponent(0.46).setFill()
        bounds.fill()

        guard let bright = brightRect, bright.width > 1, bright.height > 1 else {
            drawHint()
            return
        }

        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: bright).setClip()
        photo.draw(in: bounds)
        for shape in shapes {
            drawShape(shape)
        }
        if let draft = draftShape() {
            drawShape(draft)
        }
        NSGraphicsContext.restoreGraphicsState()

        strokeSelection(bright)
        if selection != nil, !isRubber {
            drawHandles(bright)
        }
        if showsSize {
            drawSizeChip(for: bright)
        }
    }

    override func mouseDown(with event: NSEvent) {
        commitText(discard: false)
        let point = convert(event.locationInWindow, from: nil)
        if toolbar.frame.contains(point), !toolbar.isHidden {
            return
        }
        if let selection {
            if let handle = hitHandle(point, in: selection) {
                interaction = .resize(handle)
                needsDisplay = true
                return
            }
            guard selection.insetBy(dx: -2, dy: -2).contains(point) else { return }
            switch tool {
            case .text:
                placeTextField(at: point)
            case .pen:
                interaction = .pen([point])
            case .veil:
                interaction = .veil([point])
            case .rectangle:
                interaction = .rect(start: point, current: point)
            case .ellipse:
                interaction = .ellipse(start: point, current: point)
            case .arrow:
                interaction = .arrow(start: point, current: point)
            }
        } else {
            interaction = .rubber(start: point, current: point)
        }
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        switch interaction {
        case .rubber(let start, _):
            interaction = .rubber(start: start, current: clamped(point))
        case .resize(let handle):
            if let selection {
                self.selection = handle.resized(selection, to: clamped(point), limit: bounds)
                placeChrome()
            }
        case .rect(let start, _):
            interaction = .rect(start: start, current: point)
        case .ellipse(let start, _):
            interaction = .ellipse(start: start, current: point)
        case .arrow(let start, _):
            interaction = .arrow(start: start, current: point)
        case .pen(var points):
            if let last = points.last, hypot(point.x - last.x, point.y - last.y) >= 1.2 {
                points.append(point)
                interaction = .pen(points)
            }
        case .veil(var points):
            if let last = points.last, hypot(point.x - last.x, point.y - last.y) >= 1.2 {
                points.append(point)
                interaction = .veil(points)
            }
        case .none:
            break
        }
        needsDisplay = true
    }

    override func mouseUp(with event: NSEvent) {
        switch interaction {
        case .rubber(let start, let current):
            let rect = box(start, current).intersection(bounds)
            if rect.width >= 8, rect.height >= 8 {
                selection = rect
                toolbar.isHidden = false
                placeChrome()
            }
        case .rect(let start, let current):
            let rect = box(start, current)
            if rect.width >= 2, rect.height >= 2 {
                shapes.append(.rect(rect, color, lineWidth))
            }
        case .ellipse(let start, let current):
            let rect = box(start, current)
            if rect.width >= 2, rect.height >= 2 {
                shapes.append(.ellipse(rect, color, lineWidth))
            }
        case .arrow(let start, let current):
            if hypot(current.x - start.x, current.y - start.y) >= 4 {
                shapes.append(.arrow(start, current, color, lineWidth))
            }
        case .pen(let points):
            if points.count >= 2 {
                shapes.append(.pen(points, color, lineWidth))
            }
        case .veil(let points):
            if !points.isEmpty {
                shapes.append(.veil(points, Redaction.diameter(for: lineWidth), veil))
            }
        case .resize, .none:
            break
        }
        interaction = .none
        toolbar.setUndoEnabled(!shapes.isEmpty)
        window?.invalidateCursorRects(for: self)
        needsDisplay = true
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {
            cancel()
            return
        }
        if event.modifierFlags.contains(.command), let chars = event.charactersIgnoringModifiers?.lowercased() {
            if chars == "z" {
                undo()
                return
            }
            if chars == "s" {
                download()
                return
            }
        }
        if event.keyCode == 36 || event.keyCode == 76 {
            confirm()
            return
        }
        switch event.charactersIgnoringModifiers {
        case "1": setTool(.rectangle)
        case "2": setTool(.ellipse)
        case "3": setTool(.arrow)
        case "4": setTool(.pen)
        case "5": setTool(.text)
        case "6": setTool(.veil)
        default:
            break
        }
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            commitText(discard: false)
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            commitText(discard: true)
            return true
        }
        return false
    }

    private func languageDidChange() {
        textField?.placeholderString = L10n.string(.textPlaceholder)
        needsDisplay = true
    }

    private func wireToolbar() {
        toolbar.onTool = { [weak self] tool in self?.setTool(tool) }
        toolbar.onColor = { [weak self] color in
            self?.color = color
            self?.textField?.textColor = color
        }
        toolbar.onWidth = { [weak self] width in self?.lineWidth = width }
        toolbar.onUndo = { [weak self] in self?.undo() }
        toolbar.onDownload = { [weak self] in self?.download() }
        toolbar.onConfirm = { [weak self] in self?.confirm() }
        toolbar.onCancel = { [weak self] in self?.cancel() }
    }

    private func setTool(_ tool: Tool) {
        if tool == .veil, self.tool == .veil {
            veil = veil == .mosaic ? .blur : .mosaic
        }
        self.tool = tool
        toolbar.select(tool)
        if tool == .veil {
            toolbar.setVeil(veil)
        }
        window?.invalidateCursorRects(for: self)
    }

    private func undo() {
        if textField != nil {
            commitText(discard: true)
            return
        }
        guard !shapes.isEmpty else { return }
        shapes.removeLast()
        toolbar.setUndoEnabled(!shapes.isEmpty)
        needsDisplay = true
    }

    private func download() {
        commitText(discard: false)
        guard let image = renderedImage() else { return }
        do {
            try onDownload?(image, scaleX)
            showHUD(L10n.string(.saved))
        } catch {
            present(error)
        }
    }

    private func confirm() {
        commitText(discard: false)
        guard let image = renderedImage() else { return }
        onCopy?(image, scaleX)
        onClose?()
    }

    private func cancel() {
        commitText(discard: true)
        onClose?()
    }

    private func renderedImage() -> CGImage? {
        guard let selection else { return nil }
        return ExportRenderer.render(
            source: source,
            selection: selection,
            shapes: shapes,
            scaleX: scaleX,
            scaleY: scaleY
        )
    }

    private var scaleX: CGFloat { CGFloat(source.width) / max(bounds.width, 1) }
    private var scaleY: CGFloat { CGFloat(source.height) / max(bounds.height, 1) }

    private var isRubber: Bool {
        if case .rubber = interaction { return true }
        return false
    }

    private var showsSize: Bool {
        switch interaction {
        case .rubber, .resize: return true
        default: return false
        }
    }

    private var brightRect: CGRect? {
        if case let .rubber(start, current) = interaction {
            return box(start, current).intersection(bounds)
        }
        return selection
    }

    private func draftShape() -> AnnotShape? {
        switch interaction {
        case let .rect(start, current):
            return .rect(box(start, current), color, lineWidth)
        case let .ellipse(start, current):
            return .ellipse(box(start, current), color, lineWidth)
        case let .arrow(start, current):
            return .arrow(start, current, color, lineWidth)
        case let .pen(points) where points.count >= 2:
            return .pen(points, color, lineWidth)
        case let .veil(points) where !points.isEmpty:
            return .veil(points, Redaction.diameter(for: lineWidth), veil)
        default:
            return nil
        }
    }

    private func hitHandle(_ point: CGPoint, in rect: CGRect) -> Handle? {
        for handle in Handle.hitOrder {
            let center = handle.point(in: rect)
            let area = CGRect(x: center.x - 9, y: center.y - 9, width: 18, height: 18)
            if area.contains(point) { return handle }
        }
        return nil
    }

    private func clamped(_ point: CGPoint) -> CGPoint {
        CGPoint(
            x: min(max(point.x, 0), bounds.width),
            y: min(max(point.y, 0), bounds.height)
        )
    }

    private func placeTextField(at point: CGPoint) {
        let font = NSFont.systemFont(ofSize: Style.textSize, weight: .semibold)
        let height = ceil(font.ascender - font.descender + 4)
        let width = min(280, max(80, bounds.maxX - point.x - 12))
        let field = NSTextField(frame: NSRect(x: point.x, y: point.y - 2, width: width, height: height))
        field.font = font
        field.textColor = color
        field.isBordered = false
        field.isBezeled = false
        field.drawsBackground = false
        field.backgroundColor = .clear
        field.focusRingType = .none
        field.placeholderString = L10n.string(.textPlaceholder)
        field.delegate = self
        field.maximumNumberOfLines = 1
        if let cell = field.cell as? NSTextFieldCell {
            cell.usesSingleLineMode = true
            cell.isScrollable = true
            cell.lineBreakMode = .byClipping
        }
        addSubview(field)
        textField = field
        window?.makeFirstResponder(field)
    }

    private func commitText(discard: Bool) {
        guard let field = textField else { return }
        let value = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let origin = field.frame.origin
        let textColor = field.textColor ?? color
        field.removeFromSuperview()
        textField = nil
        if !discard, !value.isEmpty {
            shapes.append(.text(origin, value, textColor, Style.textSize))
            toolbar.setUndoEnabled(true)
        }
        window?.makeFirstResponder(self)
        needsDisplay = true
    }

    private func placeChrome() {
        guard let selection else {
            toolbar.isHidden = true
            return
        }
        toolbar.isHidden = false
        let size = toolbar.bounds.size
        var x = selection.midX - size.width / 2
        x = min(max(8, x), max(8, bounds.width - size.width - 8))
        var y = selection.minY - size.height - 12
        if y < 8 {
            y = min(selection.maxY + 12, bounds.height - size.height - 8)
        }
        toolbar.frame = NSRect(x: x, y: y, width: size.width, height: size.height)
        window?.invalidateCursorRects(for: self)
    }

    private func showHUD(_ text: String) {
        hud.stringValue = text
        hud.sizeToFit()
        var size = hud.frame.size
        size.width += 28
        size.height += 12
        hud.frame.size = size
        hud.frame.origin = NSPoint(
            x: (bounds.width - size.width) / 2,
            y: (bounds.height - size.height) / 2
        )
        hud.isHidden = false
        hudToken += 1
        let token = hudToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
            guard let self, self.hudToken == token else { return }
            self.hud.isHidden = true
        }
    }

    private func present(_ error: Error) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = L10n.string(.couldNotSave)
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        alert.runModal()
        window?.makeKeyAndOrderFront(nil)
        window?.makeFirstResponder(self)
    }

    private func drawShape(_ shape: AnnotShape) {
        switch shape {
        case let .rect(rect, color, width):
            let path = NSBezierPath(rect: rect)
            path.lineWidth = width
            path.lineJoinStyle = .round
            color.setStroke()
            path.stroke()
        case let .ellipse(rect, color, width):
            let path = NSBezierPath(ovalIn: rect)
            path.lineWidth = width
            color.setStroke()
            path.stroke()
        case let .arrow(start, end, color, width):
            let parts = arrowParts(from: start, to: end, lineWidth: width)
            let line = NSBezierPath()
            line.move(to: start)
            line.line(to: parts.neck)
            line.lineWidth = width
            line.lineCapStyle = .round
            color.setStroke()
            line.stroke()
            let head = NSBezierPath()
            head.move(to: parts.tip)
            head.line(to: parts.left)
            head.line(to: parts.right)
            head.close()
            color.setFill()
            head.fill()
        case let .pen(points, color, width):
            guard let first = points.first else { return }
            let path = NSBezierPath()
            path.move(to: first)
            for point in points.dropFirst() { path.line(to: point) }
            path.lineWidth = width
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            color.setStroke()
            path.stroke()
        case let .veil(points, diameter, mode):
            drawVeil(points: points, diameter: diameter, mode: mode)
        case let .text(origin, string, color, size):
            let font = NSFont.systemFont(ofSize: size, weight: .semibold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: color
            ]
            let text = NSAttributedString(string: string, attributes: attrs)
            let measured = text.size()
            text.draw(in: NSRect(x: origin.x, y: origin.y, width: measured.width + 4, height: measured.height + 2))
        }
    }

    private func drawVeil(points: [CGPoint], diameter: CGFloat, mode: Veil) {
        guard let image = veilImage(mode), let graphics = NSGraphicsContext.current else { return }
        let previous = graphics.imageInterpolation
        graphics.cgContext.saveGState()
        Redaction.clip(graphics.cgContext, points: points, diameter: diameter)
        graphics.imageInterpolation = mode == .mosaic ? .none : .high
        image.draw(in: bounds)
        graphics.imageInterpolation = previous
        graphics.cgContext.restoreGState()
    }

    private func veilImage(_ mode: Veil) -> NSImage? {
        if let cached = veilImages[mode] { return cached }
        guard let effect = Redaction.effect(source, mode: mode, scale: scaleX) else { return nil }
        let image = NSImage(cgImage: effect, size: bounds.size)
        veilImages[mode] = image
        return image
    }

    private func strokeSelection(_ rect: CGRect) {
        let white = NSBezierPath(rect: rect.insetBy(dx: -1, dy: -1))
        white.lineWidth = 1
        NSColor.white.setStroke()
        white.stroke()
        let blue = NSBezierPath(rect: rect)
        blue.lineWidth = 2
        Palette.selection.setStroke()
        blue.stroke()
    }

    private func drawHandles(_ rect: CGRect) {
        for handle in Handle.allCases {
            let center = handle.point(in: rect)
            let handleRect = CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)
            NSColor.white.setFill()
            NSBezierPath(rect: handleRect).fill()
            let border = NSBezierPath(rect: handleRect)
            border.lineWidth = 1
            Palette.selection.setStroke()
            border.stroke()
        }
    }

    private func drawSizeChip(for rect: CGRect) {
        let text = "\(Int((rect.width * scaleX).rounded())) × \(Int((rect.height * scaleY).rounded()))"
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
        let size = (text as NSString).size(withAttributes: attrs)
        var chip = NSRect(x: rect.maxX - size.width - 16, y: rect.maxY + 8, width: size.width + 14, height: size.height + 8)
        if chip.maxY > bounds.height - 4 {
            chip.origin.y = rect.minY - chip.height - 8
        }
        if chip.minX < 4 { chip.origin.x = 4 }
        NSColor.black.withAlphaComponent(0.82).setFill()
        NSBezierPath(roundedRect: chip, xRadius: 5, yRadius: 5).fill()
        (text as NSString).draw(in: chip.insetBy(dx: 7, dy: 4), withAttributes: attrs)
    }

    private func drawHint() {
        let text = L10n.string(.dragHint)
        let font = NSFont.systemFont(ofSize: 13, weight: .medium)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
        let size = (text as NSString).size(withAttributes: attrs)
        let chip = NSRect(
            x: (bounds.width - size.width - 28) / 2,
            y: bounds.height - 64,
            width: size.width + 28,
            height: size.height + 14
        )
        NSColor.black.withAlphaComponent(0.82).setFill()
        NSBezierPath(roundedRect: chip, xRadius: 8, yRadius: 8).fill()
        (text as NSString).draw(in: chip.insetBy(dx: 14, dy: 7), withAttributes: attrs)
    }
}
