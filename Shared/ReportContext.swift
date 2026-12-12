import DeviceActivity
import SwiftUI

extension DeviceActivityReport.Context {
    /// Links the `DeviceActivityReport` in the app to the scene in the report extension.
    /// Compiled into both targets so the two can never drift apart.
    nonisolated static let categoryUsage = Self("CategoryUsage")
}
