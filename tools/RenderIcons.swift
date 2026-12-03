import AppKit
import ImageIO
import UniformTypeIdentifiers

@main
struct RenderIcons {
    static func main() {
        guard CommandLine.arguments.count > 1 else {
            fputs("\(L10n.string(.renderIconsUsage))\n", stderr)
            exit(1)
        }
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let iconset = root.appendingPathComponent("AppIcon.iconset", isDirectory: true)
        let fileManager = FileManager.default
        try? fileManager.removeItem(at: iconset)
        do {
            try fileManager.createDirectory(at: iconset, withIntermediateDirectories: true)
        } catch {
            fputs("\(error.localizedDescription)\n", stderr)
            exit(1)
        }

        let sizes = [
            ("icon_16x16.png", 16),
            ("icon_16x16@2x.png", 32),
            ("icon_32x32.png", 32),
            ("icon_32x32@2x.png", 64),
            ("icon_128x128.png", 128),
            ("icon_128x128@2x.png", 256),
            ("icon_256x256.png", 256),
            ("icon_256x256@2x.png", 512),
            ("icon_512x512.png", 512),
            ("icon_512x512@2x.png", 1024)
        ]
        for (name, pixels) in sizes {
            write(MarkIcon.appIcon(pixels: pixels), to: iconset.appendingPathComponent(name))
        }

        let icns = root.appendingPathComponent("AppIcon.icns")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
        task.arguments = ["-c", "icns", iconset.path, "-o", icns.path]
        do {
            try task.run()
        } catch {
            fputs("\(error.localizedDescription)\n", stderr)
            exit(1)
        }
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            exit(task.terminationStatus)
        }
    }

    private static func write(_ image: CGImage, to url: URL) {
        guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            exit(1)
        }
        CGImageDestinationAddImage(dest, image, nil)
        if !CGImageDestinationFinalize(dest) {
            exit(1)
        }
    }
}
