import Charts
import FamilyControls
import ManagedSettings
import SwiftUI

struct CategoryUsageView: View {
    let usage: CategoryUsage

    @State private var expanded: Set<String> = []

    var body: some View {
        if usage.categories.isEmpty {
            ContentUnavailableView(
                "Keine Nutzung",
                systemImage: "hourglass",
                description: Text("Für diesen Zeitraum und diese Auswahl wurde keine Bildschirmzeit erfasst.")
            )
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    summary
                    if usage.days.count > 1 {
                        dayChart
                    }
                    categoryList
                }
                .padding()
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Gesamt")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(usage.total.formattedDuration)
                .font(.system(.largeTitle, design: .rounded, weight: .bold))
            if usage.days.count > 1 {
                Text("⌀ \(usage.dailyAverage.formattedDuration) pro Tag")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var dayChart: some View {
        Chart(usage.days) { day in
            BarMark(
                x: .value("Tag", day.date, unit: .day),
                y: .value("Stunden", day.duration / 3600)
            )
            .cornerRadius(4)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.short), centered: true)
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let hours = value.as(Double.self) {
                        Text("\(hours.formatted(.number.precision(.fractionLength(0...1)))) h")
                    }
                }
            }
        }
        .frame(height: 140)
    }

    private var categoryList: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Kategorien")
                .font(.headline)
                .padding(.bottom, 8)

            ForEach(usage.categories) { category in
                CategoryRow(
                    category: category,
                    share: usage.categories.first.map { category.duration / $0.duration } ?? 0,
                    isExpanded: expanded.contains(category.id)
                ) {
                    withAnimation(.snappy) {
                        if !expanded.insert(category.id).inserted {
                            expanded.remove(category.id)
                        }
                    }
                }
                Divider()
            }
        }
    }
}

private struct CategoryRow: View {
    let category: CategoryUsage.Category
    /// Duration relative to the most used category, 0...1.
    let share: Double
    let isExpanded: Bool
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: toggle) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        title
                        Spacer()
                        Text(category.duration.formattedDuration)
                            .monospacedDigit()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    }
                    ProgressView(value: min(max(share, 0), 1))
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)

            if isExpanded {
                ForEach(category.items) { item in
                    HStack(spacing: 8) {
                        ItemIcon(kind: item.kind)
                        Text(item.name)
                            .lineLimit(1)
                        Spacer()
                        Text(item.duration.formattedDuration)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding(.vertical, 10)
    }

    @ViewBuilder private var title: some View {
        if let token = category.token {
            // System-provided label: localized category name with its Screen Time icon.
            Label(token)
        } else {
            Text(category.name)
        }
    }
}

private struct ItemIcon: View {
    let kind: CategoryUsage.Item.Kind

    var body: some View {
        Group {
            switch kind {
            case .app(let token?):
                Label(token).labelStyle(.iconOnly)
            case .app(nil):
                Image(systemName: "app.dashed")
            case .website:
                Image(systemName: "globe")
            }
        }
        .foregroundStyle(.secondary)
        .frame(width: 24, height: 24)
    }
}

private extension TimeInterval {
    /// "2 Std. 5 Min." – falls back to seconds for anything under a minute.
    var formattedDuration: String {
        let units: Set<Duration.UnitsFormatStyle.Unit> = self < 60 ? [.seconds] : [.hours, .minutes]
        return Duration.seconds(self).formatted(.units(allowed: units, width: .abbreviated))
    }
}
