import ArgusCore
import Foundation
import XCTest

final class SettingsTests: XCTestCase {
    func testSelectionAndOrderingIncludePreviouslyHiddenMetrics() {
        var settings = Settings()
        XCTAssertEqual(settings.visible, [.uptime])
        settings.move(.load, by: -1)
        XCTAssertEqual(settings.visible, [.uptime])
        settings.setEnabled(.load, true)
        XCTAssertEqual(settings.visible, [.load, .uptime])
        settings.setEnabled(.uptime, false)
        settings.setEnabled(.load, false)
        XCTAssertTrue(settings.visible.isEmpty)
    }

    func testOutOfBoundsMovesPreserveOrder() {
        var settings = Settings()
        settings.move(.uptime, by: -1)
        settings.move(.load, by: 1)
        settings.move(.load, by: .max)
        XCTAssertEqual(settings.order, [.uptime, .load])
    }

    func testPreferencesReloadThroughSeparateStore() throws {
        let suite = "ArgusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var settings = Settings()
        settings.setEnabled(.uptime, false)
        settings.setEnabled(.load, true)
        settings.move(.load, by: -1)
        settings.presentation = .compact
        try SettingsStore(defaults: defaults).save(settings)

        let reloaded = try XCTUnwrap(UserDefaults(suiteName: suite))
        XCTAssertEqual(SettingsStore(defaults: reloaded).load(), settings)
    }

    func testMalformedPreferencesFallBackToDefaults() throws {
        let suite = "ArgusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("invalid JSON".utf8), forKey: "metric-settings-v1")
        XCTAssertEqual(SettingsStore(defaults: defaults).load(), Settings())
    }

    func testIncompleteOrderRestoresMissingMetricsAndRemovesDuplicates() throws {
        let suite = "ArgusTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data(#"{"order":["load","load"],"enabled":["load","uptime"],"presentation":"compact"}"#.utf8),
                     forKey: "metric-settings-v1")
        XCTAssertEqual(SettingsStore(defaults: defaults).load().visible, [.load, .uptime])
    }
}
