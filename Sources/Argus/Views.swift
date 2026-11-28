import ArgusCore
import SwiftUI

struct DetailsView: View {
    @ObservedObject var model: AppDelegate

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Uptime", systemImage: Metric.uptime.symbol).font(.headline)
            Text(model.snapshot.value(for: .uptime)).font(.title.monospacedDigit())
            Text("Awake time since startup, excluding system sleep.").foregroundStyle(.secondary)
            Divider()
            Label("System load", systemImage: Metric.load.symbol).font(.headline)
            HStack(spacing: 32) {
                ForEach(Array([1, 5, 15].enumerated()), id: \.offset) { index, minutes in
                    VStack(alignment: .leading) {
                        Text(model.snapshot.loadValue(at: index)).font(.title3.monospacedDigit())
                        Text("\(minutes) min").foregroundStyle(.secondary)
                    }
                }
            }
            Text("Average system load over each interval.").foregroundStyle(.secondary)
            Text("Updated \(model.snapshot.sampledAt.formatted(date: .omitted, time: .standard))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 440, alignment: .leading)
    }
}
