import AppKit
import ScreenCaptureKit

enum CaptureError: LocalizedError {
    case noScreen
    case noDisplay
    case permission

    var errorDescription: String? {
        switch self {
        case .noScreen:
            return L10n.string(.noScreen)
        case .noDisplay:
            return L10n.string(.noDisplay)
        case .permission:
            return L10n.string(.permissionDenied)
        }
    }
}

struct ScreenShot {
    let image: CGImage
    let screen: NSScreen
}

enum CaptureService {
    static func captureScreenUnderMouse() async throws -> ScreenShot {
        if !CGPreflightScreenCaptureAccess() {
            if !CGRequestScreenCaptureAccess() {
                throw CaptureError.permission
            }
        }

        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        let mouse = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) ?? NSScreen.main else {
            throw CaptureError.noScreen
        }
        let displayID = screen.directDisplayID
        guard let display = content.displays.first(where: { $0.displayID == displayID }) ?? content.displays.first else {
            throw CaptureError.noDisplay
        }

        let filter = SCContentFilter(display: display, excludingWindows: [])
        let config = SCStreamConfiguration()
        config.width = CGDisplayPixelsWide(display.displayID)
        config.height = CGDisplayPixelsHigh(display.displayID)
        config.showsCursor = false
        config.captureResolution = .best
        config.scalesToFit = false
        config.preservesAspectRatio = true

        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        return ScreenShot(image: image, screen: screen)
    }
}

extension NSScreen {
    var directDisplayID: CGDirectDisplayID {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        let number = deviceDescription[key] as? NSNumber
        return CGDirectDisplayID(number?.uint32Value ?? 0)
    }
}
