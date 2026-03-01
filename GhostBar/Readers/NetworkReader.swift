import Foundation
import Darwin

struct NetworkReader {
    struct NetworkUsage {
        let bytesIn: UInt64
        let bytesOut: UInt64
    }

    struct NetworkSpeed {
        let downloadBytesPerSec: Double
        let uploadBytesPerSec: Double

        var downloadFormatted: String { Self.formatBytes(downloadBytesPerSec) }
        var uploadFormatted: String { Self.formatBytes(uploadBytesPerSec) }

        private static func formatBytes(_ bytes: Double) -> String {
            if bytes >= 1_048_576 {
                return String(format: "%.1f MB/s", bytes / 1_048_576)
            } else if bytes >= 1024 {
                return String(format: "%.0f KB/s", bytes / 1024)
            } else {
                return String(format: "%.0f B/s", bytes)
            }
        }
    }

    @MainActor private static var previousUsage: NetworkUsage?
    @MainActor private static var previousTime: Date?

    static func totalBytes() -> NetworkUsage {
        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0
        var seen = Set<String>()

        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else {
            return NetworkUsage(bytesIn: 0, bytesOut: 0)
        }
        defer { freeifaddrs(ifaddr) }

        var cursor: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let addr = cursor {
            let name = String(cString: addr.pointee.ifa_name)
            // Only physical interfaces, deduplicate across address families
            if name.hasPrefix("en"), !seen.contains(name) {
                seen.insert(name)
                if let data = addr.pointee.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                    totalIn += UInt64(networkData.ifi_ibytes)
                    totalOut += UInt64(networkData.ifi_obytes)
                }
            }
            cursor = addr.pointee.ifa_next
        }

        return NetworkUsage(bytesIn: totalIn, bytesOut: totalOut)
    }

    @MainActor static func speed() -> NetworkSpeed {
        let now = Date()
        let current = totalBytes()

        defer {
            previousUsage = current
            previousTime = now
        }

        guard let prev = previousUsage, let prevTime = previousTime else {
            return NetworkSpeed(downloadBytesPerSec: 0, uploadBytesPerSec: 0)
        }

        let elapsed = now.timeIntervalSince(prevTime)
        guard elapsed > 0 else {
            return NetworkSpeed(downloadBytesPerSec: 0, uploadBytesPerSec: 0)
        }

        let dIn  = current.bytesIn  >= prev.bytesIn  ? Double(current.bytesIn  - prev.bytesIn)  : 0
        let dOut = current.bytesOut >= prev.bytesOut ? Double(current.bytesOut - prev.bytesOut) : 0

        return NetworkSpeed(
            downloadBytesPerSec: dIn / elapsed,
            uploadBytesPerSec: dOut / elapsed
        )
    }
}
