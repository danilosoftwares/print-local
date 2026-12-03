import AppKit
import ImageIO
import UniformTypeIdentifiers

@main
struct MakeShots {
    static let pointSize = NSSize(width: 960, height: 620)
    static let scale: CGFloat = 2

    static func main() {
        LanguageStore.forced = .english
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let folder = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/images", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard let source = page() else {
            fputs("\(L10n.string(.shotPageFailed))\n", stderr)
            exit(1)
        }

        let red = Palette.colors[0]
        let selection = CGRect(x: 190, y: 36, width: 620, height: 400)
        let shots: [(String, CGRect?, [AnnotShape], Tool, Veil, (CGPoint, CGPoint)?)] = [
            ("00-start", nil, [], .rectangle, .mosaic, nil),
            ("01-selection", nil, [], .rectangle, .mosaic, (CGPoint(x: 210, y: 70), CGPoint(x: 790, y: 430))),
            ("02-toolbar", selection, overview(red), .rectangle, .mosaic, nil),
            ("03-rectangle", selection, [.rect(CGRect(x: 250, y: 150, width: 280, height: 120), red, 3)], .rectangle, .mosaic, nil),
            ("04-circle", selection, [.ellipse(CGRect(x: 300, y: 160, width: 150, height: 150), red, 3)], .ellipse, .mosaic, nil),
            ("05-arrow", selection, [.arrow(CGPoint(x: 260, y: 300), CGPoint(x: 620, y: 150), red, 3)], .arrow, .mosaic, nil),
            ("06-pen", selection, [.pen([
                CGPoint(x: 280, y: 220),
                CGPoint(x: 340, y: 180),
                CGPoint(x: 400, y: 250),
                CGPoint(x: 470, y: 170),
                CGPoint(x: 560, y: 230)
            ], red, 3)], .pen, .mosaic, nil),
            ("07-text", selection, [.text(CGPoint(x: 280, y: 180), L10n.string(.sampleNote), red, Style.textSize)], .text, .mosaic, nil),
            ("08-mosaic", selection, [.veil([
                CGPoint(x: 210, y: 192),
                CGPoint(x: 560, y: 192)
            ], 34, .mosaic)], .veil, .mosaic, nil),
            ("09-blur", selection, [.veil([
                CGPoint(x: 210, y: 152),
                CGPoint(x: 500, y: 152)
            ], 32, .blur)], .veil, .blur, nil)
        ]

        for shot in shots {
            guard let image = render(
                source: source,
                selection: shot.1,
                shapes: shot.2,
                tool: shot.3,
                veil: shot.4,
                rubber: shot.5
            ) else {
                fputs("\(L10n.string(.shotFailed, ("{name}", shot.0)))\n", stderr)
                exit(1)
            }
            try? PNG.write(image, to: folder.appendingPathComponent(shot.0).appendingPathExtension("png"), dpi: 144)
            fputs("\(shot.0)\n", stdout)
        }

        if let icon = renderIcon(), let menu = renderMenuIcon() {
            try? PNG.write(icon, to: folder.appendingPathComponent("10-app-icon.png"), dpi: 72)
            try? PNG.write(menu, to: folder.appendingPathComponent("11-menu-bar-icon.png"), dpi: 144)
            fputs("icons\n", stdout)
        }
        renderStatusMenu(to: folder.appendingPathComponent("12-menu.png"))
        fputs("ok\n", stdout)
        exit(0)
    }

    static func overview(_ red: NSColor) -> [AnnotShape] {
        [
            .rect(CGRect(x: 230, y: 250, width: 180, height: 90), red, 3),
            .ellipse(CGRect(x: 250, y: 280, width: 56, height: 56), red, 3),
            .arrow(CGPoint(x: 440, y: 300), CGPoint(x: 700, y: 200), red, 3),
            .pen([
                CGPoint(x: 460, y: 150),
                CGPoint(x: 510, y: 190),
                CGPoint(x: 560, y: 140),
                CGPoint(x: 640, y: 180)
            ], red, 3),
            .text(CGPoint(x: 230, y: 150), L10n.string(.sampleNoteShort), red, Style.textSize)
        ]
    }

    static func page() -> CGImage? {
        let pixels = NSSize(width: pointSize.width * scale, height: pointSize.height * scale)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: Int(pixels.width),
            height: Int(pixels.height),
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.translateBy(x: 0, y: pixels.height)
        ctx.scaleBy(x: scale, y: -scale)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)

        NSColor(srgbRed: 0.93, green: 0.94, blue: 0.95, alpha: 1).setFill()
        NSRect(origin: .zero, size: pointSize).fill()
        NSColor(srgbRed: 0.86, green: 0.90, blue: 0.86, alpha: 1).setFill()
        NSRect(x: 0, y: 0, width: 150, height: pointSize.height).fill()

        let card = NSRect(x: 180, y: 28, width: 740, height: 500)
        NSColor.white.setFill()
        NSBezierPath(roundedRect: card, xRadius: 12, yRadius: 12).fill()

        drawLine(L10n.string(.sampleOrder), at: NSPoint(x: 220, y: 70), size: 22, weight: .bold, color: .black)
        drawLine(L10n.string(.sampleCustomer), at: NSPoint(x: 220, y: 140), size: 16, weight: .regular, color: NSColor(white: 0.15, alpha: 1))
        drawLine(L10n.string(.sampleDocument), at: NSPoint(x: 220, y: 180), size: 16, weight: .regular, color: NSColor(white: 0.15, alpha: 1))
        drawLine(L10n.string(.sampleAmount), at: NSPoint(x: 220, y: 220), size: 16, weight: .regular, color: NSColor(white: 0.15, alpha: 1))
        drawLine(L10n.string(.sampleStatus), at: NSPoint(x: 220, y: 260), size: 16, weight: .regular, color: NSColor(white: 0.15, alpha: 1))

        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }

    static func drawLine(_ text: String, at origin: NSPoint, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
        let font = NSFont.systemFont(ofSize: size, weight: weight)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        (text as NSString).draw(at: origin, withAttributes: attrs)
    }

    static func render(
        source: CGImage,
        selection: CGRect?,
        shapes: [AnnotShape],
        tool: Tool,
        veil: Veil,
        rubber: (CGPoint, CGPoint)?
    ) -> CGImage? {
        let canvas = CanvasView(source: source, pointSize: pointSize)
        let window = KeyWindow(
            contentRect: NSRect(origin: NSPoint(x: 40, y: 80), size: pointSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = canvas
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.setFrame(NSRect(origin: NSPoint(x: 40, y: 80), size: pointSize), display: true)
        window.orderFrontRegardless()
        canvas.showDocumentation(selection: selection, shapes: shapes, tool: tool, veilMode: veil, rubber: rubber)
        window.display()
        canvas.layoutSubtreeIfNeeded()
        canvas.display()
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        guard let rep = canvas.bitmapImageRepForCachingDisplay(in: canvas.bounds) else { return nil }
        canvas.cacheDisplay(in: canvas.bounds, to: rep)
        window.orderOut(nil)
        return rep.cgImage
    }

    static func renderIcon() -> CGImage? {
        MarkIcon.appIcon(pixels: 512)
    }

    static func renderMenuIcon() -> CGImage? {
        let width = 360
        let height = 64
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.setFillColor(CGColor(red: 0.12, green: 0.12, blue: 0.13, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let icon = MarkIcon.menuImage()
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
        icon.isTemplate = false
        NSColor.white.setFill()
        let symbol = NSRect(x: 168, y: 14, width: 36, height: 36)
        icon.draw(in: symbol, from: .zero, operation: .sourceOver, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }

    static func renderStatusMenu(to url: URL) {
        let menu = NSMenu()
        let capture = NSMenuItem(title: L10n.string(.newCapture), action: nil, keyEquivalent: "6")
        capture.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(capture)
        menu.addItem(.separator())
        let folder = NSMenuItem(title: L10n.string(.folderLine, ("{path}", "~/Downloads/Prints")), action: nil, keyEquivalent: "")
        folder.isEnabled = false
        menu.addItem(folder)
        menu.addItem(NSMenuItem(title: L10n.string(.openFolder), action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L10n.string(.chooseFolder), action: nil, keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: L10n.string(.language), action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: L10n.string(.howToUse), action: nil, keyEquivalent: ""))
        let quit = NSMenuItem(title: L10n.string(.quit), action: nil, keyEquivalent: "q")
        menu.addItem(quit)

        let host = NSWindow(
            contentRect: NSRect(x: 80, y: 200, width: 280, height: 40),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 40))
        host.contentView = view
        host.level = .floating
        host.orderFrontRegardless()

        let timer = Timer(timeInterval: 0.45, repeats: false) { _ in
            let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
            let pid = ProcessInfo.processInfo.processIdentifier
            var best: (CGWindowID, CGRect)?
            for window in info {
                let owner = window[kCGWindowOwnerPID as String] as? pid_t
                guard owner == pid else { continue }
                let bounds = window[kCGWindowBounds as String] as? [String: CGFloat]
                let w = bounds?["Width"] ?? 0
                let h = bounds?["Height"] ?? 0
                guard h > 80, w > 140 else { continue }
                let id = window[kCGWindowNumber as String] as? CGWindowID ?? 0
                let rect = CGRect(x: bounds?["X"] ?? 0, y: bounds?["Y"] ?? 0, width: w, height: h)
                if best == nil || h > best!.1.height {
                    best = (id, rect)
                }
            }
            if let best, let image = CGWindowListCreateImage(best.1, .optionIncludingWindow, best.0, [.boundsIgnoreFraming, .bestResolution]) {
                try? PNG.write(image, to: url, dpi: 144)
                fputs("menu\n", stdout)
            } else {
                fputs("\(L10n.string(.shotMenuMissing))\n", stdout)
            }
            host.orderOut(nil)
            menu.cancelTracking()
        }
        RunLoop.current.add(timer, forMode: .common)
        menu.popUp(positioning: nil, at: NSPoint(x: 20, y: 36), in: view)
    }
}
