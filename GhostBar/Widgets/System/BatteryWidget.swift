import Foundation
import SwiftUI

final class BatteryWidget: GhostWidget {
    let id = "battery"
    let title = "Battery"
    let icon = "battery.100"
    let updateInterval = Constants.batteryUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    func refresh() {
        let info = BatteryReader.info()
        guard info.hasBattery else {
            data = []
            return
        }

        let batteryIcon: String
        if info.isCharging {
            batteryIcon = "battery.100.bolt"
        } else if info.percentage > 75 {
            batteryIcon = "battery.100"
        } else if info.percentage > 50 {
            batteryIcon = "battery.75"
        } else if info.percentage > 25 {
            batteryIcon = "battery.50"
        } else {
            batteryIcon = "battery.25"
        }

        let suffix = info.isCharging ? " ⚡" : (info.isPluggedIn ? " ⏚" : "")

        data = [
            WidgetData(
                id: "battery",
                icon: batteryIcon,
                label: "BAT",
                value: "\(info.percentage)%\(suffix)"
            )
        ]
    }
}
