import HidwintCore
import SwiftUI

/// Which way text was fixed, as a share of all fixes.
struct StatisticsSettingsView: View {
    @ObservedObject var viewModel: StatisticsViewModel
    @State private var isConfirmingReset = false

    var body: some View {
        Form {
            Section {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(viewModel.statistics.total)").font(.system(size: 28, weight: .semibold))
                            .monospacedDigit()
                        Text(sinceText).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Reset…") { isConfirmingReset = true }
                        .disabled(viewModel.statistics.total == 0)
                }
            } footer: {
                Text(
                    "Counted: auto-correction, mid-word switches and double Shift. Undone fixes don't count. Only numbers are stored, never what you type."
                )
                .foregroundStyle(.secondary)
            }

            Section("By direction") {
                if viewModel.statistics.rows.isEmpty {
                    Text("No fixes yet").foregroundStyle(.secondary)
                }
                ForEach(viewModel.statistics.rows, id: \.pair) { row in
                    StatisticsRow(row: row)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { viewModel.refresh() }
        .confirmationDialog("Reset statistics?", isPresented: $isConfirmingReset) {
            Button("Reset", role: .destructive) { viewModel.reset() }
        } message: {
            Text("All counters start again from zero.")
        }
    }

    private var sinceText: String {
        guard let since = viewModel.statistics.since else { return "fixes" }
        return "fixes since \(since.formatted(date: .abbreviated, time: .omitted))"
    }
}

private struct StatisticsRow: View {
    let row: CorrectionStatistics.Row

    var body: some View {
        HStack(spacing: 12) {
            Text(StatisticsViewModel.title(of: row.pair))
                .font(.body.monospaced().weight(.medium))
                .frame(width: 84, alignment: .leading)
                .help(StatisticsViewModel.subtitle(of: row.pair))
            ShareBar(share: row.share)
            Text(StatisticsViewModel.percent(row.share))
                .monospacedDigit()
                .frame(width: 44, alignment: .trailing)
            Text("\(row.count)")
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .trailing)
        }
    }
}

private struct ShareBar: View {
    let share: Double

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Theme.brandStart, Theme.brandEnd], startPoint: .leading, endPoint: .trailing)
                    )
                    .frame(width: max(geometry.size.width * share, share > 0 ? 6 : 0))
            }
        }
        .frame(height: 8)
    }
}
