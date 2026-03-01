import Foundation
import SwiftUI

final class TemperatureWidget: GhostWidget {
    let id = "temperature"
    let title = "Temperature"
    let icon = "thermometer.medium"
    let updateInterval = Constants.temperatureUpdateInterval
    var isEnabled = false  // Disabled by default — SMC access may not work on all Macs

    @Published var data: [WidgetData] = []

    func refresh() {
        guard let temp = SMCReader.cpuTemperature() else {
            data = [
                WidgetData(
                    id: "temperature",
                    icon: "thermometer.medium",
                    label: "TEMP",
                    value: "N/A"
                )
            ]
            return
        }

        let icon: String
        if temp > 90 {
            icon = "thermometer.high"
        } else if temp > 60 {
            icon = "thermometer.medium"
        } else {
            icon = "thermometer.low"
        }

        data = [
            WidgetData(
                id: "temperature",
                icon: icon,
                label: "TEMP",
                value: String(format: "%.0f°C", temp)
            )
        ]
    }
}
