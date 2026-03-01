import Foundation
import Darwin

struct CPUReader {
    @MainActor private static var previousTicks: (user: UInt64, system: UInt64, idle: UInt64, nice: UInt64)?

    @MainActor static func usage() -> Double {
        var cpuLoadInfo: processor_info_array_t?
        var processorMsgCount: mach_msg_type_number_t = 0
        var processorCount: natural_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &processorCount,
            &cpuLoadInfo,
            &processorMsgCount
        )

        guard result == KERN_SUCCESS, let cpuLoad = cpuLoadInfo else {
            return 0
        }

        var totalUser: UInt64 = 0
        var totalSystem: UInt64 = 0
        var totalIdle: UInt64 = 0
        var totalNice: UInt64 = 0

        for i in 0..<Int(processorCount) {
            let offset = Int(CPU_STATE_MAX) * i
            totalUser += UInt64(cpuLoad[offset + Int(CPU_STATE_USER)])
            totalSystem += UInt64(cpuLoad[offset + Int(CPU_STATE_SYSTEM)])
            totalIdle += UInt64(cpuLoad[offset + Int(CPU_STATE_IDLE)])
            totalNice += UInt64(cpuLoad[offset + Int(CPU_STATE_NICE)])
        }

        let size = vm_size_t(processorMsgCount) * vm_size_t(MemoryLayout<integer_t>.stride)
        vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuLoad), size)

        let current = (user: totalUser, system: totalSystem, idle: totalIdle, nice: totalNice)
        defer { previousTicks = current }

        guard let prev = previousTicks else { return 0 }

        // Guard against counter wrap/reset
        let dUser   = current.user   >= prev.user   ? Double(current.user   - prev.user)   : 0
        let dSystem = current.system >= prev.system ? Double(current.system - prev.system) : 0
        let dIdle   = current.idle   >= prev.idle   ? Double(current.idle   - prev.idle)   : 0
        let dNice   = current.nice   >= prev.nice   ? Double(current.nice   - prev.nice)   : 0
        let total = dUser + dSystem + dIdle + dNice

        guard total > 0 else { return 0 }
        return ((dUser + dSystem + dNice) / total) * 100.0
    }
}
