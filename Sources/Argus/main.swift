import AppKit
import ArgusCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    @Published private(set) var settings: ArgusCore.Settings
    @Published private(set) var snapshot = Snapshot.sample()
    @Published private(set) var settingsError: String?

    private let store: SettingsStore
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private(set) var settingsWindow: NSWindow?
    private(set) var detailsWindow: NSWindow?
    private var timer: Timer?

    init(store: SettingsStore) {
        self.store = store
        settings = store.load()
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.addItem(withTitle: "Metric Details", action: #selector(showDetails), keyEquivalent: "")
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Argus", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.items[0].target = self
        menu.items[1].target = self
        statusItem.menu = menu
        refresh()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        #if DEBUG
        SmokeCheck.schedule(for: self)
        #endif
    }

    func changeSettings(_ update: (inout ArgusCore.Settings) -> Void) {
        var updated = settings
        update(&updated)
        do {
            try store.save(updated)
            settings = updated
            settingsError = nil
            (settingsWindow?.contentViewController as? SettingsController)?.render()
            renderStatus()
        } catch {
            settingsError = "Argus could not save your settings."
            (settingsWindow?.contentViewController as? SettingsController)?.render()
        }
    }

    private func refresh() {
        snapshot = .sample()
        renderStatus()
    }

    private func renderStatus() {
        guard let button = statusItem.button else { return }
        let visible = settings.visible
        let namedValues = visible.map { "\($0.title) \(snapshot.value(for: $0))" }
        button.title = (settings.presentation == .named ? namedValues : visible.map {
            snapshot.value(for: $0)
        }).joined(separator: "  ·  ")
        button.image = visible.isEmpty ? NSImage(systemSymbolName: "gauge.with.dots.needle.50percent",
                                                accessibilityDescription: "Argus") : nil
        button.setAccessibilityLabel((["Argus"] + namedValues).joined(separator: ", "))
        button.toolTip = (["Argus"] + namedValues).joined(separator: "\n")
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            settingsWindow = makeWindow("Argus Settings", controller: SettingsController(model: self))
        }
        show(settingsWindow)
    }

    @objc private func showDetails() {
        if detailsWindow == nil {
            detailsWindow = makeWindow("Argus Metric Details", controller: NSHostingController(rootView: DetailsView(model: self)))
        }
        show(detailsWindow)
    }

    private func makeWindow(_ title: String, controller: NSViewController) -> NSWindow {
        let window = NSWindow(contentViewController: controller)
        window.title = title
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private func show(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

let application = NSApplication.shared
#if DEBUG
let store = SmokeCheck.store ?? SettingsStore()
#else
let store = SettingsStore()
#endif
let delegate = AppDelegate(store: store)
application.setActivationPolicy(.accessory)
application.delegate = delegate
application.run()
