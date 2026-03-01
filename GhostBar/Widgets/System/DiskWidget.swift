import Foundation
import SwiftUI

final class DiskWidget: GhostWidget {
    let id = "disk"
    let title = "Disk"
    let icon = "internaldrive"
    let updateInterval = Constants.diskUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    func refresh() {
        let disk = DiskReader.usage()
        data = [
            WidgetData(
                id: "disk",
                icon: "internaldrive",
                label: "SSD",
                value: String(format: "%.0f / %.0f GB", disk.usedGB, disk.totalGB)
            )
        ]
    }
}
