import Foundation
import SwiftUI

final class NetworkWidget: GhostWidget {
    let id = "network"
    let title = "Network"
    let icon = "network"
    let updateInterval = Constants.networkUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    func refresh() {
        let speed = NetworkReader.speed()
        data = [
            WidgetData(
                id: "network",
                icon: "arrow.down",
                label: "↓",
                value: speed.downloadFormatted,
                secondaryIcon: "arrow.up",
                secondaryValue: speed.uploadFormatted
            )
        ]
    }
}
