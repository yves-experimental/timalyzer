import DeviceActivity
import ExtensionKit
import SwiftUI

/// Screen Time data never leaves this extension: the system hands it the usage data,
/// it renders the view, and the app only embeds the rendered result.
@main
struct TimalyzerReport: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        CategoryUsageReport { usage in
            CategoryUsageView(usage: usage)
        }
    }
}
