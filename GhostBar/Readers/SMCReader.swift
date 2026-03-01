import Foundation
import IOKit

/// Reads CPU temperature via IOKit SMC (System Management Controller).
/// Note: On Apple Silicon Macs without SIP disabled, SMC temperature
/// reading may return nil. The Temperature widget gracefully handles this.
struct SMCReader {
    private static let smcService = "AppleSMC"
    private static var connection: io_connect_t = 0
    private static var isOpen = false

    // SMC data structures matching kernel interface
    private static let smcKeySize = 32

    /// Attempt to read CPU temperature. Returns nil if unavailable.
    static func cpuTemperature() -> Double? {
        guard openConnection() else { return nil }

        // Try common CPU temperature keys
        let keys = ["TC0P", "TC0D", "TC0E", "TC0F", "Tp09", "Tp01"]
        for key in keys {
            if let temp = readKey(key), temp > 0 && temp < 130 {
                return temp
            }
        }

        return nil
    }

    private static func openConnection() -> Bool {
        if isOpen { return true }

        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching(smcService)
        )
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }

        let result = IOServiceOpen(service, mach_task_self_, 0, &connection)
        guard result == kIOReturnSuccess else { return false }

        isOpen = true
        return true
    }

    private static func readKey(_ keyStr: String) -> Double? {
        // Encode key as UInt32
        let key = fourCharCode(keyStr)

        // SMC input/output structures
        var inputStruct = Data(count: 80)
        var outputStruct = Data(count: 80)

        // Set key in input structure
        inputStruct.withUnsafeMutableBytes { ptr in
            ptr.storeBytes(of: key, toByteOffset: 0, as: UInt32.self)
            ptr.storeBytes(of: UInt8(5), toByteOffset: 4, as: UInt8.self) // kSMCReadKey command
        }

        var outputSize = 80

        let result = inputStruct.withUnsafeBytes { inPtr in
            outputStruct.withUnsafeMutableBytes { outPtr in
                IOConnectCallStructMethod(
                    connection,
                    2, // kSMCHandleYPCEvent
                    inPtr.baseAddress!,
                    80,
                    outPtr.baseAddress!,
                    &outputSize
                )
            }
        }

        guard result == kIOReturnSuccess else { return nil }

        // Parse sp78 format (signed 7.8 fixed point) from output bytes
        let temp = outputStruct.withUnsafeBytes { ptr -> Double? in
            let byte0 = ptr.load(fromByteOffset: 32, as: UInt8.self)
            let byte1 = ptr.load(fromByteOffset: 33, as: UInt8.self)
            let intPart = Double(byte0)
            let fracPart = Double(byte1) / 256.0
            return intPart + fracPart
        }

        return temp
    }

    private static func fourCharCode(_ str: String) -> UInt32 {
        var result: UInt32 = 0
        for (i, byte) in str.utf8.enumerated() where i < 4 {
            result |= UInt32(byte) << UInt32((3 - i) * 8)
        }
        return result
    }
}
