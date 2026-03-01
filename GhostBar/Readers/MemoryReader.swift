import Foundation
import Darwin

struct MemoryReader {
    struct MemoryUsage {
        let used: UInt64      // bytes
        let total: UInt64     // bytes
        var usedGB: Double { Double(used) / 1_073_741_824 }
        var totalGB: Double { Double(total) / 1_073_741_824 }
        var percentage: Double { total > 0 ? Double(used) / Double(total) * 100 : 0 }
    }

    static func usage() -> MemoryUsage {
        let total = ProcessInfo.processInfo.physicalMemory

        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)

        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return MemoryUsage(used: 0, total: total)
        }

        let pageSize = UInt64(vm_kernel_page_size)
        let active = UInt64(stats.active_count) * pageSize
        let wired = UInt64(stats.wire_count) * pageSize
        let compressed = UInt64(stats.compressor_page_count) * pageSize
        // speculative and inactive are "available" memory
        let used = active + wired + compressed

        return MemoryUsage(used: used, total: total)
    }
}
