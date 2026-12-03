import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

enum PNG {
    static func data(from image: CGImage, dpi: CGFloat) -> Data? {
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
            return nil
        }
        let props = [
            kCGImagePropertyDPIWidth: dpi,
            kCGImagePropertyDPIHeight: dpi
        ] as CFDictionary
        CGImageDestinationAddImage(dest, image, props)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    static func write(_ image: CGImage, to url: URL, dpi: CGFloat) throws {
        guard let data = data(from: image, dpi: dpi) else {
            throw SaveError.png
        }
        try data.write(to: url, options: .atomic)
    }
}

enum SaveError: LocalizedError {
    case png
    case folder(String)

    var errorDescription: String? {
        switch self {
        case .png:
            return L10n.string(.couldNotMakePNG)
        case .folder(let message):
            return message
        }
    }
}

enum ExportRenderer {
    static func render(
        source: CGImage,
        selection: CGRect,
        shapes: [AnnotShape],
        scaleX: CGFloat,
        scaleY: CGFloat
    ) -> CGImage? {
        guard selection.width > 1, selection.height > 1, scaleX > 0, scaleY > 0 else { return nil }

        let pixelW = max(1, Int((selection.width * scaleX).rounded()))
        let pixelH = max(1, Int((selection.height * scaleY).rounded()))
        let colorSpace = source.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pixelW,
            height: pixelH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.interpolationQuality = .high
        ctx.setAllowsAntialiasing(true)
        ctx.setShouldAntialias(true)
        ctx.setShouldSmoothFonts(true)

        let imageRect = CGRect(
            x: -selection.minX * scaleX,
            y: CGFloat(pixelH) + selection.minY * scaleY - CGFloat(source.height),
            width: CGFloat(source.width),
            height: CGFloat(source.height)
        )
        ctx.draw(source, in: imageRect)

        var effects: [Veil: CGImage] = [:]
        for shape in shapes {
            draw(
                shape,
                in: ctx,
                source: source,
                imageRect: imageRect,
                effects: &effects,
                selection: selection,
                pixelH: pixelH,
                scaleX: scaleX,
                scaleY: scaleY
            )
        }
        return ctx.makeImage()
    }

    private static func toContext(_ point: CGPoint, selection: CGRect, pixelH: Int, scaleX: CGFloat, scaleY: CGFloat) -> CGPoint {
        CGPoint(
            x: (point.x - selection.minX) * scaleX,
            y: CGFloat(pixelH) - (point.y - selection.minY) * scaleY
        )
    }

    private static func toContext(_ rect: CGRect, selection: CGRect, pixelH: Int, scaleX: CGFloat, scaleY: CGFloat) -> CGRect {
        let topLeft = toContext(CGPoint(x: rect.minX, y: rect.minY), selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
        let width = rect.width * scaleX
        let height = rect.height * scaleY
        return CGRect(x: topLeft.x, y: topLeft.y - height, width: width, height: height)
    }

    private static func cgColor(_ color: NSColor) -> CGColor {
        (color.usingColorSpace(.sRGB) ?? color).cgColor
    }

    private static func draw(
        _ shape: AnnotShape,
        in ctx: CGContext,
        source: CGImage,
        imageRect: CGRect,
        effects: inout [Veil: CGImage],
        selection: CGRect,
        pixelH: Int,
        scaleX: CGFloat,
        scaleY: CGFloat
    ) {
        switch shape {
        case let .rect(rect, color, width):
            let r = toContext(rect, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            ctx.setStrokeColor(cgColor(color))
            ctx.setLineWidth(width * scaleX)
            ctx.setLineJoin(.round)
            ctx.stroke(r)
        case let .ellipse(rect, color, width):
            let r = toContext(rect, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            ctx.setStrokeColor(cgColor(color))
            ctx.setLineWidth(width * scaleX)
            ctx.strokeEllipse(in: r)
        case let .arrow(start, end, color, width):
            let a = toContext(start, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            let b = toContext(end, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            let parts = arrowParts(from: a, to: b, lineWidth: width * scaleX)
            ctx.setStrokeColor(cgColor(color))
            ctx.setFillColor(cgColor(color))
            ctx.setLineWidth(width * scaleX)
            ctx.setLineCap(.round)
            ctx.beginPath()
            ctx.move(to: a)
            ctx.addLine(to: parts.neck)
            ctx.strokePath()
            ctx.beginPath()
            ctx.move(to: parts.tip)
            ctx.addLine(to: parts.left)
            ctx.addLine(to: parts.right)
            ctx.closePath()
            ctx.fillPath()
        case let .pen(points, color, width):
            guard let first = points.first else { return }
            ctx.setStrokeColor(cgColor(color))
            ctx.setLineWidth(width * scaleX)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            ctx.beginPath()
            ctx.move(to: toContext(first, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY))
            for point in points.dropFirst() {
                ctx.addLine(to: toContext(point, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY))
            }
            ctx.strokePath()
        case let .text(origin, string, color, fontSize):
            let font = NSFont.systemFont(ofSize: fontSize * scaleX, weight: .semibold)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: color
            ]
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: attrs))
            let top = toContext(origin, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            ctx.saveGState()
            ctx.setFillColor(cgColor(color))
            ctx.textPosition = CGPoint(x: top.x, y: top.y - font.ascender)
            CTLineDraw(line, ctx)
            ctx.restoreGState()
        case let .veil(points, diameter, mode):
            let effect = effects[mode] ?? Redaction.effect(source, mode: mode, scale: scaleX)
            guard let effect else { return }
            effects[mode] = effect
            let mapped = points.map {
                toContext($0, selection: selection, pixelH: pixelH, scaleX: scaleX, scaleY: scaleY)
            }
            ctx.saveGState()
            Redaction.clip(ctx, points: mapped, diameter: diameter * scaleX)
            ctx.interpolationQuality = mode == .mosaic ? .none : .high
            ctx.draw(effect, in: imageRect)
            ctx.restoreGState()
        }
    }
}

enum Redaction {
    static let blockPoints: CGFloat = 14
    static let blurPoints: CGFloat = 18

    static func diameter(for lineWidth: CGFloat) -> CGFloat {
        18 + lineWidth * 2.4
    }

    static func effect(_ image: CGImage, mode: Veil, scale: CGFloat) -> CGImage? {
        switch mode {
        case .mosaic:
            return mosaic(image, block: max(4, Int((blockPoints * scale).rounded())))
        case .blur:
            return blur(image, radius: blurPoints * scale)
        }
    }

    static func clip(_ ctx: CGContext, points: [CGPoint], diameter: CGFloat) {
        guard let first = points.first, diameter > 0 else { return }
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.setLineWidth(diameter)
        ctx.beginPath()
        if points.count == 1 {
            let radius = diameter / 2
            ctx.addEllipse(in: CGRect(x: first.x - radius, y: first.y - radius, width: diameter, height: diameter))
        } else {
            ctx.move(to: first)
            for point in points.dropFirst() {
                ctx.addLine(to: point)
            }
            ctx.replacePathWithStrokedPath()
        }
        ctx.clip()
    }

    private static func mosaic(_ image: CGImage, block: Int) -> CGImage? {
        let smallW = max(1, image.width / block)
        let smallH = max(1, image.height / block)
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let small = CGContext(
            data: nil,
            width: smallW,
            height: smallH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        small.interpolationQuality = .none
        small.draw(image, in: CGRect(x: 0, y: 0, width: smallW, height: smallH))
        guard let tiny = small.makeImage() else { return nil }
        guard let big = CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        big.interpolationQuality = .none
        big.draw(tiny, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return big.makeImage()
    }

    private static func blur(_ image: CGImage, radius: CGFloat) -> CGImage? {
        let divisor = max(8, Int((radius / 1.6).rounded()))
        let smallW = max(1, image.width / divisor)
        let smallH = max(1, image.height / divisor)
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let small = CGContext(
            data: nil,
            width: smallW,
            height: smallH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        small.interpolationQuality = .high
        small.draw(image, in: CGRect(x: 0, y: 0, width: smallW, height: smallH))
        guard let tiny = small.makeImage() else { return nil }
        guard let big = CGContext(
            data: nil,
            width: image.width,
            height: image.height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        big.interpolationQuality = .high
        big.draw(tiny, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return big.makeImage()
    }
}

enum SelfTest {
    static func run() -> Int32 {
        let width = 240
        let height = 140
        guard let source = makeSource(width: width, height: height) else {
            fputs("\(L10n.string(.selfTestCreateFailed))\n", stderr)
            return 1
        }
        let selection = CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height))
        let red = NSColor(srgbRed: 0.9, green: 0.15, blue: 0.12, alpha: 1)
        let shapes: [AnnotShape] = [
            .rect(CGRect(x: 10, y: 10, width: 46, height: 24), red, 3),
            .text(CGPoint(x: 66, y: 10), L10n.string(.sampleTop), .black, 18),
            .ellipse(CGRect(x: 16, y: 78, width: 36, height: 28), .white, 3),
            .arrow(CGPoint(x: 70, y: 100), CGPoint(x: 180, y: 92), .white, 3),
            .text(CGPoint(x: 70, y: 108), L10n.string(.sampleBottom), .white, 16)
        ]
        guard let output = ExportRenderer.render(
            source: source,
            selection: selection,
            shapes: shapes,
            scaleX: 1,
            scaleY: 1
        ) else {
            fputs("\(L10n.string(.selfTestExportFailed))\n", stderr)
            return 1
        }

        let folder = URL(fileURLWithPath: "/Users/adm/Downloads/print-local", isDirectory: true)
        let full = folder.appendingPathComponent("selftest.png")
        let top = folder.appendingPathComponent("selftest-top.png")
        do {
            try PNG.write(output, to: full, dpi: 72)
            let topSelection = CGRect(x: 0, y: 0, width: CGFloat(width), height: 50)
            if let topImage = ExportRenderer.render(
                source: source,
                selection: topSelection,
                shapes: shapes,
                scaleX: 1,
                scaleY: 1
            ) {
                try PNG.write(topImage, to: top, dpi: 72)
            }
        } catch {
            fputs("self-test: \(error.localizedDescription)\n", stderr)
            return 1
        }
        fputs("self-test ok\n", stdout)
        return 0
    }

    private static func makeSource(width: Int, height: Int) -> CGImage? {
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
        ctx.setFillColor(CGColor(red: 0.12, green: 0.38, blue: 0.92, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height / 2))
        ctx.setFillColor(CGColor(red: 0.25, green: 0.78, blue: 0.38, alpha: 1))
        ctx.fill(CGRect(x: 0, y: height / 2, width: width, height: height - height / 2))
        return ctx.makeImage()
    }
}

enum PreviewImage {
    static func make(pixelSize: CGSize) -> CGImage? {
        let width = Int(pixelSize.width)
        let height = Int(pixelSize.height)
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

        ctx.setFillColor(CGColor(red: 0.96, green: 0.95, blue: 0.93, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.setFillColor(CGColor(red: 0.90, green: 0.93, blue: 0.88, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 280, height: height))
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 320, y: 80, width: width - 420, height: height - 180))
        return ctx.makeImage()
    }
}
