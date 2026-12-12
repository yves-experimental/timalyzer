import DeviceActivity
import ExtensionKit
import FamilyControls
// The tokens are immutable values, but ManagedSettings does not mark them Sendable yet.
@preconcurrency import ManagedSettings
import SwiftUI

/// Usage for the period and the categories/apps selected in the app, aggregated per category.
nonisolated struct CategoryUsage: Sendable {
    struct Item: Identifiable, Sendable {
        enum Kind: Sendable {
            case app(ApplicationToken?)
            case website
        }

        let id: String
        let name: String
        let kind: Kind
        var duration: TimeInterval
    }

    struct Category: Identifiable, Sendable {
        let id: String
        let name: String
        let token: ActivityCategoryToken?
        var duration: TimeInterval
        var items: [Item]
    }

    struct Day: Identifiable, Sendable {
        var id: Date { date }
        let date: Date
        var duration: TimeInterval
    }

    var total: TimeInterval = 0
    var categories: [Category] = []
    var days: [Day] = []

    var dailyAverage: TimeInterval {
        days.isEmpty ? total : total / Double(days.count)
    }
}

nonisolated struct CategoryUsageReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .categoryUsage
    let content: (CategoryUsage) -> CategoryUsageView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> CategoryUsage {
        var total: TimeInterval = 0
        var days: [Date: TimeInterval] = [:]
        var categories: [String: CategoryUsage.Category] = [:]
        // Items per category, keyed by category id, then item id.
        var items: [String: [String: CategoryUsage.Item]] = [:]

        func add(_ item: CategoryUsage.Item, to categoryID: String) {
            guard item.duration > 0 else { return }
            items[categoryID, default: [:]][item.id, default: item.zeroed].duration += item.duration
        }

        // One entry per user and device, each split into one segment per day.
        for await deviceData in data {
            for await segment in deviceData.activitySegments {
                total += segment.totalActivityDuration
                days[segment.dateInterval.start, default: 0] += segment.totalActivityDuration

                for await categoryActivity in segment.categories {
                    let category = categoryActivity.category
                    let name = category.localizedDisplayName ?? "Unbekannte Kategorie"
                    let categoryID = category.localizedDisplayName
                        ?? category.token.map { "token-\($0.hashValue)" }
                        ?? "unknown"

                    categories[categoryID, default: .init(
                        id: categoryID, name: name, token: category.token, duration: 0, items: []
                    )].duration += categoryActivity.totalActivityDuration

                    for await appActivity in categoryActivity.applications {
                        let app = appActivity.application
                        let name = app.localizedDisplayName ?? app.bundleIdentifier ?? "Unbekannte App"
                        add(.init(
                            id: "app-" + (app.bundleIdentifier ?? name),
                            name: name,
                            kind: .app(app.token),
                            duration: appActivity.totalActivityDuration
                        ), to: categoryID)
                    }

                    for await webActivity in categoryActivity.webDomains {
                        let domain = webActivity.webDomain.domain ?? "Unbekannte Website"
                        add(.init(
                            id: "web-" + domain,
                            name: domain,
                            kind: .website,
                            duration: webActivity.totalActivityDuration
                        ), to: categoryID)
                    }
                }
            }
        }

        return CategoryUsage(
            total: total,
            categories: categories.values
                .filter { $0.duration > 0 }
                .map { category in
                    var category = category
                    category.items = (items[category.id] ?? [:]).values
                        .sorted { ($0.duration, $1.name) > ($1.duration, $0.name) }
                    return category
                }
                .sorted { ($0.duration, $1.name) > ($1.duration, $0.name) },
            days: days
                .map { CategoryUsage.Day(date: $0.key, duration: $0.value) }
                .sorted { $0.date < $1.date }
        )
    }
}

private nonisolated extension CategoryUsage.Item {
    var zeroed: Self {
        var copy = self
        copy.duration = 0
        return copy
    }
}
