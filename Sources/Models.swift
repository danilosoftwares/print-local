import AppKit

enum Tool: Int {
    case rectangle = 1
    case ellipse = 2
    case arrow = 3
    case pen = 4
    case text = 5
    case veil = 6
}

enum Veil: Equatable {
    case mosaic
    case blur
}

enum AnnotShape {
    case rect(CGRect, NSColor, CGFloat)
    case ellipse(CGRect, NSColor, CGFloat)
    case arrow(CGPoint, CGPoint, NSColor, CGFloat)
    case pen([CGPoint], NSColor, CGFloat)
    case text(CGPoint, String, NSColor, CGFloat)
    case veil([CGPoint], CGFloat, Veil)
}

enum Palette {
    static let colors: [NSColor] = [
        NSColor(srgbRed: 0.94, green: 0.27, blue: 0.23, alpha: 1),
        NSColor(srgbRed: 1.00, green: 0.58, blue: 0.00, alpha: 1),
        NSColor(srgbRed: 0.99, green: 0.80, blue: 0.00, alpha: 1),
        NSColor(srgbRed: 0.20, green: 0.78, blue: 0.35, alpha: 1),
        NSColor(srgbRed: 0.00, green: 0.48, blue: 1.00, alpha: 1),
        NSColor(srgbRed: 0.69, green: 0.32, blue: 0.87, alpha: 1),
        NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1),
        NSColor(srgbRed: 0.11, green: 0.11, blue: 0.12, alpha: 1)
    ]

    static let accent = NSColor(srgbRed: 0.83, green: 0.88, blue: 0.29, alpha: 1)
    static let selection = NSColor(srgbRed: 0.04, green: 0.48, blue: 0.98, alpha: 1)
}

enum Style {
    static let textSize: CGFloat = 22
    static let defaultWidth: CGFloat = 3
}

struct ArrowParts {
    var neck: CGPoint
    var tip: CGPoint
    var left: CGPoint
    var right: CGPoint
}

func arrowParts(from: CGPoint, to: CGPoint, lineWidth: CGFloat) -> ArrowParts {
    let angle = atan2(to.y - from.y, to.x - from.x)
    let head = max(12, lineWidth * 3.4)
    let spread = CGFloat.pi / 6.2
    let neck = CGPoint(
        x: to.x - cos(angle) * head * 0.62,
        y: to.y - sin(angle) * head * 0.62
    )
    let left = CGPoint(
        x: to.x - cos(angle - spread) * head,
        y: to.y - sin(angle - spread) * head
    )
    let right = CGPoint(
        x: to.x - cos(angle + spread) * head,
        y: to.y - sin(angle + spread) * head
    )
    return ArrowParts(neck: neck, tip: to, left: left, right: right)
}

func box(_ a: CGPoint, _ b: CGPoint) -> CGRect {
    CGRect(
        x: min(a.x, b.x),
        y: min(a.y, b.y),
        width: abs(a.x - b.x),
        height: abs(a.y - b.y)
    )
}

enum Handle: CaseIterable {
    case nw, n, ne, e, se, s, sw, w

    static let hitOrder: [Handle] = [.nw, .ne, .se, .sw, .n, .e, .s, .w]

    func point(in rect: CGRect) -> CGPoint {
        switch self {
        case .nw: return CGPoint(x: rect.minX, y: rect.minY)
        case .n: return CGPoint(x: rect.midX, y: rect.minY)
        case .ne: return CGPoint(x: rect.maxX, y: rect.minY)
        case .e: return CGPoint(x: rect.maxX, y: rect.midY)
        case .se: return CGPoint(x: rect.maxX, y: rect.maxY)
        case .s: return CGPoint(x: rect.midX, y: rect.maxY)
        case .sw: return CGPoint(x: rect.minX, y: rect.maxY)
        case .w: return CGPoint(x: rect.minX, y: rect.midY)
        }
    }

    var cursor: NSCursor {
        switch self {
        case .e, .w: return .resizeLeftRight
        case .n, .s: return .resizeUpDown
        default: return .crosshair
        }
    }

    func resized(_ rect: CGRect, to point: CGPoint, limit: CGRect) -> CGRect {
        var minX = rect.minX
        var maxX = rect.maxX
        var minY = rect.minY
        var maxY = rect.maxY
        switch self {
        case .nw: minX = point.x; minY = point.y
        case .n: minY = point.y
        case .ne: maxX = point.x; minY = point.y
        case .e: maxX = point.x
        case .se: maxX = point.x; maxY = point.y
        case .s: maxY = point.y
        case .sw: minX = point.x; maxY = point.y
        case .w: minX = point.x
        }

        let minSize: CGFloat = 24
        if maxX - minX < minSize {
            if self == .nw || self == .w || self == .sw {
                minX = maxX - minSize
            } else {
                maxX = minX + minSize
            }
        }
        if maxY - minY < minSize {
            if self == .nw || self == .n || self == .ne {
                minY = maxY - minSize
            } else {
                maxY = minY + minSize
            }
        }

        var result = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
        if result.width > limit.width {
            result.size.width = limit.width
            result.origin.x = limit.minX
        }
        if result.height > limit.height {
            result.size.height = limit.height
            result.origin.y = limit.minY
        }
        result.origin.x = min(max(result.origin.x, limit.minX), limit.maxX - result.width)
        result.origin.y = min(max(result.origin.y, limit.minY), limit.maxY - result.height)
        return result
    }
}
