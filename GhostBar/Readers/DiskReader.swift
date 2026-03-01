import Foundation

struct DiskReader {
    struct DiskUsage {
        let used: UInt64
        let total: UInt64
        var usedGB: Double { Double(used) / 1_000_000_000 }
        var totalGB: Double { Double(total) / 1_000_000_000 }
        var percentage: Double { total > 0 ? Double(used) / Double(total) * 100 : 0 }
    }

    static func usage() -> DiskUsage {
        let url = URL(fileURLWithPath: "/")
        do {
            let values = try url.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey])
            let total = UInt64(values.volumeTotalCapacity ?? 0)
            let available = UInt64(values.volumeAvailableCapacityForImportantUsage ?? 0)
            let used = total > available ? total - available : 0
            return DiskUsage(used: used, total: total)
        } catch {
            return DiskUsage(used: 0, total: 0)
        }
    }
}
