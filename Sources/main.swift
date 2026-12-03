import AppKit

enum LaunchMode {
    case app
    case preview
    case selfTest
}

let launchMode: LaunchMode = {
    if CommandLine.arguments.contains("--self-test") { return .selfTest }
    if CommandLine.arguments.contains("--preview") { return .preview }
    return .app
}()

if launchMode == .selfTest {
    _ = NSApplication.shared
    exit(SelfTest.run())
}

final class FolderStore {
    private static let key = "saveFolderPath"

    static var folder: URL {
        if let path = UserDefaults.standard.string(forKey: key), !path.isEmpty {
            return URL(fileURLWithPath: path, isDirectory: true)
        }
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Downloads", isDirectory: true)
        return downloads.appendingPathComponent("Prints", isDirectory: true)
    }

    static func set(_ url: URL) {
        UserDefaults.standard.set(url.path, forKey: key)
    }

    static var displayPath: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let path = folder.path
        if path == home || path.hasPrefix(home + "/") {
            return "~" + path.dropFirst(home.count)
        }
        return path
    }
}

enum ImageSaver {
    static func save(_ image: CGImage, dpi: CGFloat) throws -> URL {
        let folder = FolderStore.folder
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            throw SaveError.folder(L10n.string(.couldNotCreateFolder, ("{path}", folder.path)))
        }
        let url = uniqueURL(in: folder)
        do {
            try PNG.write(image, to: url, dpi: dpi)
        } catch {
            throw SaveError.folder(L10n.string(.couldNotWriteFile, ("{name}", url.lastPathComponent)))
        }
        return url
    }

    static func copy(_ image: CGImage, dpi: CGFloat) {
        let scale = max(dpi / 72, 1)
        let nsImage = NSImage(
            cgImage: image,
            size: NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        )
        let pasteboard = NSPasteboard.general
        let png = PNG.data(from: image, dpi: dpi)
        var types: [NSPasteboard.PasteboardType] = [.tiff]
        if png != nil {
            types.append(.png)
        }
        pasteboard.declareTypes(types, owner: nil)
        if let tiff = nsImage.tiffRepresentation {
            pasteboard.setData(tiff, forType: .tiff)
        }
        if let png {
            pasteboard.setData(png, forType: .png)
        }
    }

    private static func uniqueURL(in folder: URL) -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let base = "Print-\(formatter.string(from: Date()))"
        var url = folder.appendingPathComponent(base).appendingPathExtension("png")
        var index = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = folder.appendingPathComponent("\(base)-\(index)").appendingPathExtension("png")
            index += 1
        }
        return url
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var previewMode = false
    private var statusItem: NSStatusItem?
    private var captureItem: NSMenuItem?
    private var folderItem: NSMenuItem?
    private var openFolderItem: NSMenuItem?
    private var chooseFolderItem: NSMenuItem?
    private var languageItem: NSMenuItem?
    private var languageMenu: NSMenu?
    private var helpItem: NSMenuItem?
    private var quitItem: NSMenuItem?
    private var languageObserver: NSObjectProtocol?
    private let hotkey = HotkeyCenter()
    private var overlay: OverlaySession?
    private var busy = false
    private var lastFire = Date.distantPast
    private var statusToken = 0
    private var icon: NSImage?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if previewMode {
            showPreview()
            return
        }
        guard singleInstance() else {
            NSApp.terminate(nil)
            return
        }
        setupStatusItem()
        hotkey.onPress = { [weak self] in self?.trigger() }
        if !hotkey.register() {
            fputs("HOTKEY_FAIL\n", stderr)
            fflush(stderr)
            NSLog("Print Local: \(L10n.string(.hotkeyFailed))")
        }
        showWelcomeIfNeeded()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        previewMode
    }

    func menuWillOpen(_ menu: NSMenu) {
        folderItem?.title = L10n.string(.folderLine, ("{path}", FolderStore.displayPath))
    }

    private func singleInstance() -> Bool {
        let bundleID = Bundle.main.bundleIdentifier ?? "local.printlocal.app"
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        return others.isEmpty
    }

    private func setupStatusItem() {
        icon = MarkIcon.menuImage()
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = icon
        item.button?.imageScaling = .scaleProportionallyDown
        item.button?.imagePosition = .imageOnly
        let menu = NSMenu()
        menu.delegate = self

        let capture = NSMenuItem(title: "", action: #selector(triggerFromMenu), keyEquivalent: "6")
        capture.keyEquivalentModifierMask = [.command, .shift]
        capture.target = self
        captureItem = capture
        menu.addItem(capture)
        menu.addItem(.separator())

        let folder = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        folder.isEnabled = false
        folderItem = folder
        menu.addItem(folder)

        let open = NSMenuItem(title: "", action: #selector(openFolder), keyEquivalent: "")
        open.target = self
        openFolderItem = open
        menu.addItem(open)

        let choose = NSMenuItem(title: "", action: #selector(chooseFolder), keyEquivalent: "")
        choose.target = self
        chooseFolderItem = choose
        menu.addItem(choose)
        menu.addItem(.separator())

        let languages = NSMenu()
        for language in AppLanguage.allCases {
            let choice = NSMenuItem(title: language.nativeName, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            choice.target = self
            choice.representedObject = language.rawValue
            languages.addItem(choice)
        }
        languageMenu = languages
        let language = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        language.submenu = languages
        languageItem = language
        menu.addItem(language)

        let help = NSMenuItem(title: "", action: #selector(showHelp), keyEquivalent: "")
        help.target = self
        helpItem = help
        menu.addItem(help)

        let quit = NSMenuItem(title: "", action: #selector(quit), keyEquivalent: "q")
        quit.target = self
        quitItem = quit
        menu.addItem(quit)

        item.menu = menu
        statusItem = item
        applyLanguage()
        languageObserver = NotificationCenter.default.addObserver(
            forName: LanguageStore.didChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.applyLanguage()
            }
        }
    }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let language = AppLanguage(rawValue: raw) else { return }
        LanguageStore.current = language
    }

    private func applyLanguage() {
        statusItem?.button?.toolTip = L10n.string(.statusTooltip)
        captureItem?.title = L10n.string(.newCapture)
        folderItem?.title = L10n.string(.folderLine, ("{path}", FolderStore.displayPath))
        openFolderItem?.title = L10n.string(.openFolder)
        chooseFolderItem?.title = L10n.string(.chooseFolder)
        languageItem?.title = L10n.string(.language)
        helpItem?.title = L10n.string(.howToUse)
        quitItem?.title = L10n.string(.quit)
        for item in languageMenu?.items ?? [] {
            guard let raw = item.representedObject as? String,
                  let language = AppLanguage(rawValue: raw) else { continue }
            item.state = language == LanguageStore.current ? .on : .off
        }
    }

    @objc private func triggerFromMenu() {
        trigger()
    }

    private func trigger() {
        let now = Date()
        if now.timeIntervalSince(lastFire) < 0.4 { return }
        if overlay != nil || busy { return }
        lastFire = now
        busy = true
        showBusy()
        Task { [weak self] in
            await self?.performCapture()
        }
    }

    private func performCapture() async {
        defer {
            busy = false
            restoreStatusIcon()
        }
        do {
            let shot = try await CaptureService.captureScreenUnderMouse()
            presentOverlay(image: shot.image, frame: shot.screen.frame, shielding: true, seed: false)
        } catch {
            showCaptureError(error)
        }
    }

    private func showPreview() {
        guard let screen = NSScreen.main,
              let image = PreviewImage.make(pixelSize: CGSize(width: 1600, height: 1000)) else {
            NSApp.terminate(nil)
            return
        }
        let size = NSSize(width: 800, height: 500)
        let frame = NSRect(
            x: screen.frame.midX - size.width / 2,
            y: screen.frame.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
        presentOverlay(image: image, frame: frame, shielding: false, seed: true)
    }

    private func presentOverlay(image: CGImage, frame: NSRect, shielding: Bool, seed: Bool) {
        let canvas = CanvasView(source: image, pointSize: frame.size)
        canvas.onDownload = { image, scale in
            _ = try ImageSaver.save(image, dpi: scale * 72)
        }
        canvas.onCopy = { [weak self] image, scale in
            ImageSaver.copy(image, dpi: scale * 72)
            self?.flashStatus(L10n.string(.copied))
        }
        canvas.onClose = { [weak self] in
            self?.closeOverlay()
        }

        let style: NSWindow.StyleMask = shielding ? [.borderless] : [.borderless]
        let window = KeyWindow(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        window.contentView = canvas
        window.isReleasedWhenClosed = false
        window.isOpaque = true
        window.backgroundColor = .black
        window.hasShadow = !shielding
        window.hidesOnDeactivate = false
        window.ignoresMouseEvents = false
        window.acceptsMouseMovedEvents = true
        window.animationBehavior = .none
        if shielding {
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        } else {
            window.level = .floating
        }
        window.setFrame(frame, display: true)
        if seed {
            canvas.seedPreview()
        }
        canvas.pushCrosshair()
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        overlay = OverlaySession(window: window, canvas: canvas)

        if previewMode {
            DispatchQueue.main.async {
                fputs("PREVIEW_WINDOW=\(window.windowNumber)\n", stdout)
                fflush(stdout)
            }
        }
    }

    private func closeOverlay() {
        overlay?.canvas.popCursor()
        overlay?.window.orderOut(nil)
        overlay?.window.close()
        overlay = nil
        if previewMode {
            NSApp.terminate(nil)
        }
    }

    @objc private func openFolder() {
        let folder = FolderStore.folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(folder)
    }

    @objc private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = L10n.string(.choose)
        panel.message = L10n.string(.chooseFolderMessage)
        panel.directoryURL = FolderStore.folder
        NSApp.activate()
        if panel.runModal() == .OK, let url = panel.url {
            FolderStore.set(url)
            folderItem?.title = L10n.string(.folderLine, ("{path}", FolderStore.displayPath))
        }
    }

    @objc private func showHelp() {
        showInstructions()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    private func showWelcomeIfNeeded() {
        if ProcessInfo.processInfo.environment["PRINT_LOCAL_SILENT"] == "1" { return }
        let key = "didShowWelcome"
        if UserDefaults.standard.bool(forKey: key) { return }
        UserDefaults.standard.set(true, forKey: key)
        showInstructions()
    }

    private func showInstructions() {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = L10n.string(.welcomeTitle)
        alert.informativeText = L10n.string(.welcomeBody, ("{path}", FolderStore.displayPath))
        alert.addButton(withTitle: L10n.string(.gotIt))
        alert.runModal()
    }

    private func showCaptureError(_ error: Error) {
        NSApp.activate()
        let alert = NSAlert()
        alert.messageText = L10n.string(.captureFailedTitle)
        alert.informativeText = L10n.string(.captureFailedBody, ("{error}", error.localizedDescription))
        alert.addButton(withTitle: L10n.string(.openSettings))
        alert.addButton(withTitle: L10n.string(.close))
        if alert.runModal() == .alertFirstButtonReturn {
            let url = URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_ScreenCapture")
            if let url {
                NSWorkspace.shared.open(url)
            }
        }
    }

    private func showBusy() {
        statusToken += 1
        statusItem?.length = NSStatusItem.variableLength
        statusItem?.button?.image = nil
        statusItem?.button?.title = "…"
    }

    private func flashStatus(_ text: String) {
        statusToken += 1
        let token = statusToken
        statusItem?.length = NSStatusItem.variableLength
        statusItem?.button?.image = nil
        statusItem?.button?.title = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self] in
            guard let self, self.statusToken == token else { return }
            self.restoreStatusIcon()
        }
    }

    private func restoreStatusIcon() {
        statusItem?.button?.title = ""
        statusItem?.length = NSStatusItem.squareLength
        statusItem?.button?.image = icon
    }
}

final class OverlaySession {
    let window: KeyWindow
    let canvas: CanvasView

    init(window: KeyWindow, canvas: CanvasView) {
        self.window = window
        self.canvas = canvas
    }
}

let app = NSApplication.shared
MainActor.assumeIsolated {
    let delegate = AppDelegate()
    delegate.previewMode = launchMode == .preview
    app.delegate = delegate
    if launchMode == .preview {
        app.setActivationPolicy(.regular)
    } else {
        app.setActivationPolicy(.accessory)
    }
    app.run()
}
