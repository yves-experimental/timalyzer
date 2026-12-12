import DeviceActivity
import FamilyControls
import SwiftUI

struct UsageScreen: View {
    @State private var period = Period.today
    @State private var selection = SelectionStorage.load()
    @State private var isPickerPresented = false
    /// Bumped to make the system render the report again with fresh data.
    @State private var reloadToken = 0

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    Picker("Zeitraum", selection: $period) {
                        ForEach(Period.allCases) { period in
                            Text(period.title).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)

                    Button {
                        isPickerPresented = true
                    } label: {
                        HStack {
                            Label(selectionSummary, systemImage: "line.3.horizontal.decrease.circle")
                            Spacer()
                            Text("Ändern")
                        }
                    }
                }
                .padding()

                // Rendered by the TimalyzerReport extension; the app itself never sees the numbers.
                DeviceActivityReport(.categoryUsage, filter: filter)
                    .id(reloadToken)
            }
            .navigationTitle("Bildschirmzeit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Button("Aktualisieren", systemImage: "arrow.clockwise") {
                    reloadToken += 1
                }
            }
            .familyActivityPicker(
                headerText: "Welche Kategorien und Apps sollen zählen?",
                isPresented: $isPickerPresented,
                selection: $selection
            )
            .onChange(of: selection) {
                SelectionStorage.save(selection)
            }
            .onChange(of: scenePhase) {
                if scenePhase == .active {
                    reloadToken += 1
                }
            }
        }
    }

    /// An empty selection means "no restriction", so the report then covers everything.
    private var filter: DeviceActivityFilter {
        DeviceActivityFilter(
            segment: .daily(during: period.interval()),
            users: .all,
            devices: .all,
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens
        )
    }

    private var selectionSummary: String {
        let parts = [
            (selection.categoryTokens.count, "Kategorie", "Kategorien"),
            (selection.applicationTokens.count, "App", "Apps"),
            (selection.webDomainTokens.count, "Website", "Websites"),
        ]
        .filter { $0.0 > 0 }
        .map { "\($0.0) \($0.0 == 1 ? $0.1 : $0.2)" }

        return parts.isEmpty ? "Alle Kategorien" : parts.joined(separator: ", ")
    }
}

enum Period: String, CaseIterable, Identifiable {
    case today, yesterday, week

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Heute"
        case .yesterday: "Gestern"
        case .week: "7 Tage"
        }
    }

    func interval(now: Date = .now, calendar: Calendar = .current) -> DateInterval {
        let today = calendar.startOfDay(for: now)
        func day(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }
        return switch self {
        case .today: DateInterval(start: today, end: day(1))
        case .yesterday: DateInterval(start: day(-1), end: today)
        case .week: DateInterval(start: day(-6), end: day(1))
        }
    }
}

/// Persists the picked categories/apps. The tokens are opaque and only valid on this device.
enum SelectionStorage {
    private static let key = "activitySelection"

    static func load() -> FamilyActivitySelection {
        guard let data = UserDefaults.standard.data(forKey: key),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data)
        else { return FamilyActivitySelection() }
        return selection
    }

    static func save(_ selection: FamilyActivitySelection) {
        guard let data = try? JSONEncoder().encode(selection) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
