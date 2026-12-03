import AppKit
import CoreText

enum MarkIcon {
    /// Ícone da barra em 22 pt, nítido na tela comum e na Retina.
    static func menuImage() -> NSImage {
        let image = NSImage(size: NSSize(width: 22, height: 22))
        if let regular = menuRepresentation(pixels: 22) {
            image.addRepresentation(regular)
        }
        if let retina = menuRepresentation(pixels: 44) {
            image.addRepresentation(retina)
        }
        image.isTemplate = true
        return image
    }

    static func appIcon(pixels: Int) -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: pixels,
            height: pixels,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return emptyImage()
        }

        let canvas = CGRect(x: 0, y: 0, width: pixels, height: pixels)
        ctx.setFillColor(CGColor(red: 0.965, green: 0.965, blue: 0.97, alpha: 1))
        let radius = CGFloat(pixels) * 0.2237
        ctx.addPath(CGPath(roundedRect: canvas, cornerWidth: radius, cornerHeight: radius, transform: nil))
        ctx.fillPath()
        let pad = CGFloat(pixels) * 0.18
        drawMark(in: ctx, rect: canvas.insetBy(dx: pad, dy: pad))
        return ctx.makeImage() ?? emptyImage()
    }

    private static func menuRepresentation(pixels: Int) -> NSBitmapImageRep? {
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixels,
            pixelsHigh: pixels,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else { return nil }

        rep.size = NSSize(width: 22, height: 22)
        guard let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.imageInterpolation = .none
        drawMark(in: context.cgContext, rect: CGRect(x: 0, y: 0, width: 22, height: 22))
        NSGraphicsContext.restoreGraphicsState()
        return rep
    }

    private static func drawMark(in ctx: CGContext, rect: CGRect) {
        let side = min(rect.width, rect.height)
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        ctx.saveGState()
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))

        let inset = side * 0.09
        let thickness = side * 0.095
        let arm = side * 0.23
        let last = side - inset
        let bars = [
            CGRect(x: inset, y: last - thickness, width: arm, height: thickness),
            CGRect(x: inset, y: last - arm, width: thickness, height: arm),
            CGRect(x: last - arm, y: last - thickness, width: arm, height: thickness),
            CGRect(x: last - thickness, y: last - arm, width: thickness, height: arm),
            CGRect(x: inset, y: inset, width: arm, height: thickness),
            CGRect(x: inset, y: inset, width: thickness, height: arm),
            CGRect(x: last - arm, y: inset, width: arm, height: thickness),
            CGRect(x: last - thickness, y: inset, width: thickness, height: arm)
        ]
        for bar in bars {
            ctx.fill(bar)
        }

        let font = NSFont.systemFont(ofSize: side * 0.50, weight: .heavy)
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "P", attributes: [
            .font: font,
            .foregroundColor: NSColor.black
        ]))
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
        let baseline = side / 2 - (ascent - descent) / 2 + side * 0.035
        ctx.textPosition = CGPoint(x: (side - width) / 2, y: baseline)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }

    private static func emptyImage() -> CGImage {
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let ctx = CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        return ctx.makeImage()!
    }
}
