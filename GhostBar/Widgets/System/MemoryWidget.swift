import Foundation
import SwiftUI

final class MemoryWidget: GhostWidget {
    let id = "memory"
    let title = "Memory"
    let icon = "memorychip"
    let updateInterval = Constants.memoryUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    func refresh() {
        let mem = MemoryReader.usage()
        let showPct = UserDefaults.standard.bool(forKey: Constants.showPercentageKey)

        let value: String
        if showPct {
            value = String(format: "%.0f%%", mem.percentage)
        } else {
            value = String(format: "%.1f / %.0f GB", mem.usedGB, mem.totalGB)
        }

        data = [
            WidgetData(id: "memory", icon: "memorychip", label: "RAM", value: value)
        ]
    }
}
