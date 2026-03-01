import Foundation
import SwiftUI

final class CPUWidget: GhostWidget {
    let id = "cpu"
    let title = "CPU"
    let icon = "cpu"
    let updateInterval = Constants.cpuUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    func refresh() {
        let usage = CPUReader.usage()
        data = [
            WidgetData(
                id: "cpu",
                icon: "cpu",
                label: "CPU",
                value: String(format: "%.0f%%", usage)
            )
        ]
    }
}
