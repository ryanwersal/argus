#if DEBUG
import AppKit
import ArgusCore

enum SmokeCheck {
    private static var arguments: [String] { Array(CommandLine.arguments.dropFirst()) }
    private static var enabled: Bool { arguments.count == 3 && arguments[0] == "--smoke" }

    static var store: SettingsStore? {
        guard enabled, let defaults = UserDefaults(suiteName: arguments[2]) else { return nil }
        if arguments[1] == "configure" {
            defaults.removePersistentDomain(forName: arguments[2])
        }
        return SettingsStore(defaults: defaults)
    }

    static func schedule(for model: AppDelegate) {
        guard enabled else { return }
        DispatchQueue.main.async {
            let menu = require(model.statusItem.menu, "status menu")
            let button = require(model.statusItem.button, "status button")
            check(button.window?.isVisible == true, "status button is attached to a visible window")
            let initialTitle = button.title
            menu.performActionForItem(at: menu.indexOfItem(withTitle: "Metric Details"))
            let detail = require(model.detailsWindow, "detail window")
            check(detail.isVisible && (detail.contentView?.bounds.width ?? 0) > 0, "detail window is visible with content")

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                check(button.title != initialTitle, "live status changed from \(initialTitle) to \(button.title)")
                menu.performActionForItem(at: menu.indexOfItem(withTitle: "Settings…"))
                let window = require(model.settingsWindow, "settings window")
                let content = require(window.contentView, "settings content")
                check(window.isVisible, "settings window is visible")

                let toggle = require(controls(in: content, as: NSButton.self).first {
                    $0.title == "System load"
                }, "load checkbox")
                let moveUp = require(controls(in: content, as: NSButton.self).first {
                    $0.accessibilityLabel() == "Move System load up"
                }, "load move-up button")
                let style = require(controls(in: content, as: NSSegmentedControl.self).first,
                                    "presentation control")

                switch arguments[1] {
                case "configure":
                    check(initialTitle.hasPrefix("Uptime "), "default status identifies uptime")
                    toggle.performClick(nil)
                    check(button.title.contains("System load "), "load checkbox adds system load")
                    moveUp.performClick(nil)
                    check(button.title.hasPrefix("System load "), "move-up puts load first")
                    style.selectedSegment = 1
                    style.performClick(nil)
                    let uptime = require(controls(in: content, as: NSButton.self).first {
                        $0.title == "Uptime"
                    }, "uptime checkbox")
                    uptime.performClick(nil)
                    check(button.title == model.snapshot.value(for: .load), "uptime checkbox hides uptime")
                    toggle.performClick(nil)
                    check(button.title.isEmpty && button.image != nil, "gauge remains when all metrics are hidden")
                    toggle.performClick(nil)
                    uptime.performClick(nil)
                case "relaunch":
                    check(toggle.state == .on && !moveUp.isEnabled && style.selectedSegment == 1,
                          "settings controls restored selection, order and presentation")
                default:
                    fatalError("Unknown smoke phase")
                }
                let values = [model.snapshot.value(for: .load), model.snapshot.value(for: .uptime)]
                check(button.title == values.joined(separator: "  ·  "),
                      "status displays compact load followed by uptime: \(button.title)")
                print("PASS: \(arguments[1])")
                fflush(stdout)
                menu.performActionForItem(at: menu.indexOfItem(withTitle: "Quit Argus"))
            }
        }
    }

    private static func controls<T: NSView>(in view: NSView, as type: T.Type) -> [T] {
        (view as? T).map { [$0] } ?? view.subviews.flatMap { controls(in: $0, as: type) }
    }

    private static func check(_ condition: Bool, _ description: String) {
        precondition(condition, description)
        print(description)
    }

    private static func require<T>(_ value: T?, _ description: String) -> T {
        guard let value else { fatalError("Missing \(description)") }
        return value
    }
}
#endif
