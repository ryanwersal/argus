import Foundation

public enum Metric: String, CaseIterable, Codable, Identifiable {
    case uptime, load

    public var id: Self { self }
    public var title: String {
        switch self {
        case .uptime: return "Uptime"
        case .load: return "System load"
        }
    }
    public var symbol: String {
        switch self {
        case .uptime: return "clock"
        case .load: return "waveform.path"
        }
    }
}

public enum Presentation: String, CaseIterable, Codable, Identifiable {
    case named, compact

    public var id: Self { self }
    public var title: String {
        switch self {
        case .named: return "Name and value"
        case .compact: return "Value only"
        }
    }
}

public struct Settings: Equatable, Codable {
    public private(set) var order = Metric.allCases
    public private(set) var enabled: Set<Metric> = [.uptime]
    public var presentation = Presentation.named

    public init() {}

    public var visible: [Metric] { order.filter(enabled.contains) }

    public mutating func setEnabled(_ metric: Metric, _ isEnabled: Bool) {
        if isEnabled {
            enabled.insert(metric)
        } else {
            enabled.remove(metric)
        }
    }

    public mutating func move(_ metric: Metric, by offset: Int) {
        guard let index = order.firstIndex(of: metric) else { return }
        let (destination, overflow) = index.addingReportingOverflow(offset)
        guard !overflow, order.indices.contains(destination) else { return }
        order.swapAt(index, destination)
    }
}

public struct SettingsStore {
    private let defaults: UserDefaults
    private let key = "metric-settings-v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> Settings {
        guard let data = defaults.data(forKey: key),
              var settings = try? JSONDecoder().decode(Settings.self, from: data) else {
            return Settings()
        }
        settings.restoreOrder()
        return settings
    }

    public func save(_ settings: Settings) throws {
        defaults.set(try JSONEncoder().encode(settings), forKey: key)
    }
}

private extension Settings {
    mutating func restoreOrder() {
        var seen: Set<Metric> = []
        order = (order + Metric.allCases).filter { seen.insert($0).inserted }
    }
}
