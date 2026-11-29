import AppKit
import WebKit
import UniformTypeIdentifiers

@main
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var window: NSWindow!
    private var webView: WKWebView!
    private var hasPresentedInitialPicker = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildWindow()
        buildMenu()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        // If launched directly rather than by opening an HTML document, let the
        // user choose the page to display.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, !self.hasPresentedInitialPicker else { return }
            self.showOpenPanel()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if let htmlURL = urls.first(where: { Self.isHTMLFile($0) }) {
            show(htmlURL)
        }
    }

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        let url = URL(fileURLWithPath: filename)
        guard Self.isHTMLFile(url) else { return false }
        show(url)
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func buildWindow() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        webView = WKWebView(frame: .zero, configuration: configuration)
        webView.autoresizingMask = [.width, .height]

        let dropView = HTMLDropView(frame: .zero)
        dropView.autoresizingMask = [.width, .height]
        dropView.onFileDrop = { [weak self] url in self?.show(url) }
        dropView.addSubview(webView)
        webView.frame = dropView.bounds
        webView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: dropView.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: dropView.trailingAnchor),
            webView.topAnchor.constraint(equalTo: dropView.topAnchor),
            webView.bottomAnchor.constraint(equalTo: dropView.bottomAnchor)
        ])

        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1100, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.center()
        window.title = ""
        window.titleVisibility = .hidden
        // Let the webpage extend behind the titlebar so the top edge reads as
        // one continuous surface instead of a separate macOS chrome strip.
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = false
        window.backgroundColor = .clear
        window.contentView = dropView
        window.minSize = NSSize(width: 420, height: 300)
        window.delegate = self
    }

    private func buildMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Quit HTML Viewer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")
        let openItem = NSMenuItem(title: "Open…", action: #selector(openDocument), keyEquivalent: "o")
        openItem.target = self
        fileMenu.addItem(openItem)
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)
        NSApp.mainMenu = mainMenu
    }

    @objc private func openDocument() {
        showOpenPanel()
    }

    private func showOpenPanel() {
        hasPresentedInitialPicker = true
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.html]
        panel.allowsOtherFileTypes = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Open"
        panel.message = "Choose an HTML page to display"
        panel.begin { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.show(url)
        }
    }

    private func show(_ url: URL) {
        guard Self.isHTMLFile(url) else { return }
        hasPresentedInitialPicker = true
        if window == nil { buildWindow() }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
    }

    private static func isHTMLFile(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        return ext == "html" || ext == "htm"
    }
}

private final class HTMLDropView: NSView {
    var onFileDrop: ((URL) -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        registerForDraggedTypes([.fileURL])
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        registerForDraggedTypes([.fileURL])
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard firstHTMLURL(from: sender) != nil else { return [] }
        return .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let url = firstHTMLURL(from: sender) else { return false }
        onFileDrop?(url)
        return true
    }

    private func firstHTMLURL(from sender: NSDraggingInfo) -> URL? {
        guard let objects = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] else {
            return nil
        }
        return objects.first { url in
            let ext = url.pathExtension.lowercased()
            return ext == "html" || ext == "htm"
        }
    }
}
