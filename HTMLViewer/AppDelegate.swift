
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

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {

    private var window: NSWindow!
    private var webView: WKWebView!
    private var isReady = false
    private var pendingURL: URL?

    // MARK: Application Launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildWindow()
        buildMenu()

        showWindow()

        isReady = true

        if let url = pendingURL {
            showHTMLFile(url)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.showOpenPanel()
            }
        }
    }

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

    func applicationShouldTerminateAfterLastWindowClosed(
        _ sender: NSApplication
    ) -> Bool {
        return true
    }

    // MARK: Window Creation

    private func buildWindow() {

        let configuration = WKWebViewConfiguration()

        webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        let contentView = HTMLDropView(frame: .zero)

        contentView.onFileDrop = { [weak self] url in
            self?.showHTMLFile(url)
        }

        webView.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor
            ),
            webView.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor
            ),
            webView.topAnchor.constraint(
                equalTo: contentView.topAnchor
            ),
            webView.bottomAnchor.constraint(
                equalTo: contentView.bottomAnchor
            )
        ])

        window = NSWindow(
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

        window.contentView = contentView
        window.center()
        window.delegate = self
        window.isReleasedWhenClosed = false

        window.title = "HTML Viewer"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none

        window.backgroundColor = .clear
        window.minSize = NSSize(width: 420, height: 300)
    }

    private func showWindow() {
        guard window != nil else {
            return
        }

        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()

        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Menu

    private func buildMenu() {

        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()

        appMenu.addItem(
            withTitle: "Quit HTML Viewer",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )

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

    // MARK: HTML File Selection

    private func showOpenPanel() {

        guard window != nil else {
            return
        }

        let panel = NSOpenPanel()

        panel.allowedContentTypes = [.html]
        panel.allowsOtherFileTypes = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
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

    // MARK: HTML Display

    private func showHTMLFile(_ url: URL) {

        guard Self.isHTMLFile(url) else {
            return
        }

        showWindow()

        webView.loadFileURL(
            url,
            allowingReadAccessTo: url.deletingLastPathComponent()
        )
    }

    private static func isHTMLFile(_ url: URL) -> Bool {

        let extensionName = url.pathExtension.lowercased()

        return extensionName == "html" || extensionName == "htm"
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

        return firstHTMLURL(from: sender) != nil ? .copy : []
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
            Self.isHTMLFile($0)
        }
    }

    private static func isHTMLFile(_ url: URL) -> Bool {

        let extensionName = url.pathExtension.lowercased()

        return extensionName == "html" || extensionName == "htm"
    }
}
