import ArgusCore
import Darwin
import Foundation

struct Snapshot {
    let uptime: TimeInterval
    let load: [Double]
    let sampledAt: Date

    static func sample() -> Self {
        var averages = [Double](repeating: 0, count: 3)
        let count = Int(getloadavg(&averages, Int32(averages.count)))
        return Self(
            uptime: ProcessInfo.processInfo.systemUptime,
            load: Array(averages.prefix(max(0, count))),
            sampledAt: Date()
        )
    }

    func value(for metric: Metric) -> String {
        switch metric {
        case .uptime:
            let seconds = Int(uptime)
            let days = seconds / 86_400
            let time = String(format: "%02d:%02d:%02d", seconds / 3_600 % 24, seconds / 60 % 60, seconds % 60)
            return days == 0 ? time : "\(days)d \(time)"
        case .load:
            return loadValue(at: 0)
        }
    }

    func loadValue(at index: Int) -> String {
        guard load.indices.contains(index) else { return "Unavailable" }
        return load[index].formatted(.number.precision(.fractionLength(2)))
    }
}
