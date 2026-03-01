import Foundation
import IOKit.ps

struct BatteryReader {
    struct BatteryInfo {
        let percentage: Int
        let isCharging: Bool
        let isPluggedIn: Bool
        let hasBattery: Bool
    }

    static func info() -> BatteryInfo {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              !sources.isEmpty
        else {
            return BatteryInfo(percentage: 0, isCharging: false, isPluggedIn: false, hasBattery: false)
        }

        for source in sources {
            guard let desc = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }

            let percentage = desc[kIOPSCurrentCapacityKey as String] as? Int ?? 0
            let isCharging = desc[kIOPSIsChargingKey as String] as? Bool ?? false
            let powerSource = desc[kIOPSPowerSourceStateKey as String] as? String ?? ""
            let isPluggedIn = powerSource == kIOPSACPowerValue as String

            return BatteryInfo(
                percentage: percentage,
                isCharging: isCharging,
                isPluggedIn: isPluggedIn,
                hasBattery: true
            )
        }

        return BatteryInfo(percentage: 0, isCharging: false, isPluggedIn: false, hasBattery: false)
    }
}
