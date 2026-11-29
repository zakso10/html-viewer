
import AppKit
import WebKit
import UniformTypeIdentifiers

// MARK: - Application Entry Point

@main
enum HTMLViewerApplication {

    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()

        application.setActivationPolicy(.regular)
        application.delegate = delegate

        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}

// MARK: - Application Delegate

final class AppDelegate: NSObject,
                         NSApplicationDelegate,
                         NSWindowDelegate,
                         WKNavigationDelegate {

    private var window: NSWindow?
    private var webView: WKWebView?
    private var isReady = false
    private var pendingURL: URL?

    // MARK: Application Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildWindow()
        buildMenu()

        guard window != nil else {
            NSApp.terminate(nil)
            return
        }

        showWindow()
        isReady = true

        if let url = pendingURL {
            pendingURL = nil
            showHTMLFile(url)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.showOpenPanel()
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        true
    }

    // MARK: Finder File Opening

    func application(
        _ application: NSApplication,
        open urls: [URL]
    ) {
        guard let url = urls.first(where: { Self.isHTMLFile($0) }) else {
            return
        }

        handleIncomingFile(url)
    }

    func application(
        _ sender: NSApplication,
        openFile filename: String
    ) -> Bool {
        let url = URL(fileURLWithPath: filename)

        guard Self.isHTMLFile(url) else {
            return false
        }

        handleIncomingFile(url)
        return true
    }

    private func handleIncomingFile(_ url: URL) {
        guard isReady else {
            pendingURL = url
            return
        }

        showHTMLFile(url)
    }

    // MARK: Window Creation

    private func buildWindow() {
        let configuration = WKWebViewConfiguration()

        let browser = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        browser.translatesAutoresizingMaskIntoConstraints = false
        browser.navigationDelegate = self

        let contentView = HTMLDropView(frame: .zero)

        contentView.onFileDrop = { [weak self] url in
            self?.showHTMLFile(url)
        }

        contentView.addSubview(browser)

        NSLayoutConstraint.activate([
            browser.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor
            ),
            browser.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor
            ),
            browser.topAnchor.constraint(
                equalTo: contentView.topAnchor
            ),
            browser.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor
            )
        ])

        let newWindow = NSWindow(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: 1100,
                height: 760
            ),
            styleMask: [
                .titled,
                .closable,
                .miniaturizable,
                .resizable,
                .fullSizeContentView
            ],
            backing: .buffered,
            defer: false
        )

        newWindow.contentView = contentView
        newWindow.center()
        newWindow.delegate = self
        newWindow.isReleasedWhenClosed = false

        newWindow.title = "HTML Viewer"
        newWindow.titleVisibility = .hidden
        newWindow.titlebarAppearsTransparent = true
        newWindow.titlebarSeparatorStyle = .none

        newWindow.backgroundColor = .windowBackgroundColor
        newWindow.minSize = NSSize(width: 420, height: 300)

        self.webView = browser
        self.window = newWindow
    }

    private func showWindow() {
        guard let window = window else {
            return
        }

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Menu Bar

    private func buildMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu(title: "HTML Viewer")

        let aboutItem = NSMenuItem(
            title: "About HTML Viewer",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        appMenu.addItem(aboutItem)

        appMenu.addItem(NSMenuItem.separator())

        appMenu.addItem(
            withTitle: "Quit HTML Viewer",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )

        appMenuItem.title = "HTML Viewer"
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let fileMenuItem = NSMenuItem()
        let fileMenu = NSMenu(title: "File")

        let openItem = NSMenuItem(
            title: "Open…",
            action: #selector(openDocument),
            keyEquivalent: "o"
        )
        openItem.target = self

        fileMenu.addItem(openItem)

        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private func openDocument() {
        showOpenPanel()
    }

    @objc private func showAbout() {
        let alert = NSAlert()

        alert.messageText = "HTML Viewer"
        alert.informativeText = "A minimal native HTML viewer for macOS."
        alert.alertStyle = .informational

        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    // MARK: File Selection

    private func showOpenPanel() {
        guard let window = window else {
            return
        }

        let panel = NSOpenPanel()

        // Accept files and validate their extensions ourselves.
        // This avoids relying on a nonexistent UTType.htm constant.
        panel.allowedContentTypes = [.item]
        panel.allowsOtherFileTypes = true

        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        panel.prompt = "Open"
        panel.message = "Choose an HTML document"

        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK,
                  let url = panel.url else {
                return
            }

            self?.showHTMLFile(url)
        }
    }

    // MARK: HTML Loading

    private func showHTMLFile(_ url: URL) {
        guard Self.isHTMLFile(url) else {
            showError(
                title: "Unsupported File",
                message: "HTML Viewer only supports .html and .htm files."
            )
            return
        }

        guard FileManager.default.fileExists(atPath: url.path) else {
            showError(
                title: "File Not Found",
                message: "The selected HTML document could not be found."
            )
            return
        }

        guard let webView = webView else {
            return
        }

        showWindow()

        webView.loadFileURL(
            url,
            allowingReadAccessTo: url.deletingLastPathComponent()
        )
    }

    private static func isHTMLFile(_ url: URL) -> Bool {
        guard url.isFileURL else {
            return false
        }

        let ext = url.pathExtension.lowercased()

        return ext == "html" || ext == "htm"
    }

    // MARK: WebKit Error Handling

    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        handleNavigationError(error)
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        handleNavigationError(error)
    }

    private func handleNavigationError(_ error: Error) {
        let nsError = error as NSError

        guard nsError.code != NSURLErrorCancelled else {
            return
        }

        showError(
            title: "Unable to Load HTML",
            message: error.localizedDescription
        )
    }

    // MARK: Error Dialog

    private func showError(title: String, message: String) {
        let alert = NSAlert()

        alert.messageText = title
        alert.informativeText = message
        alert.alertStyle = .warning

        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

// MARK: - Drag and Drop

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

    override func draggingEntered(
        _ sender: NSDraggingInfo
    ) -> NSDragOperation {
        firstHTMLURL(from: sender) != nil ? .copy : []
    }

    override func draggingUpdated(
        _ sender: NSDraggingInfo
    ) -> NSDragOperation {
        firstHTMLURL(from: sender) != nil ? .copy : []
    }

    override func performDragOperation(
        _ sender: NSDraggingInfo
    ) -> Bool {
        guard let url = firstHTMLURL(from: sender) else {
            return false
        }

        onFileDrop?(url)
        return true
    }

    private func firstHTMLURL(
        from sender: NSDraggingInfo
    ) -> URL? {
        guard let urls = sender.draggingPasteboard.readObjects(
            forClasses: [NSURL.self],
            options: [.urlReadingFileURLsOnly: true]
        ) as? [URL] else {
            return nil
        }

        return urls.first {
            let ext = $0.pathExtension.lowercased()
            return ext == "html" || ext == "htm"
        }
    }
}
