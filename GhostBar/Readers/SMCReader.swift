import Foundation
import IOKit

/// Reads CPU temperature via IOKit SMC (System Management Controller).
///
/// On Apple Silicon Macs, direct SMC access requires running without App Sandbox
/// and may still return nil depending on SIP configuration. The Temperature widget
/// handles nil gracefully by showing "N/A".
struct SMCReader {
    private static let smcServiceName = "AppleSMC"
    private static var connection: io_connect_t = 0
    private static var isOpen = false

    // SMC struct layout matching AppleSMC.kext interface
    private struct SMCParamStruct {
        struct SMCVersion {
            var major: CUnsignedChar = 0
            var minor: CUnsignedChar = 0
            var build: CUnsignedChar = 0
            var reserved: CUnsignedChar = 0
            var release: CUnsignedShort = 0
        }

        struct SMCPLimitData {
            var version: UInt16 = 0
            var length: UInt16 = 0
            var cpuPLimit: UInt32 = 0
            var gpuPLimit: UInt32 = 0
            var memPLimit: UInt32 = 0
        }

        struct SMCKeyInfoData {
            var dataSize: UInt32 = 0
            var dataType: UInt32 = 0
            var dataAttributes: UInt8 = 0
        }

        var key: UInt32 = 0
        var vers = SMCVersion()
        var pLimitData = SMCPLimitData()
        var keyInfo = SMCKeyInfoData()
        var padding: UInt16 = 0
        var result: UInt8 = 0
        var status: UInt8 = 0
        var data8: UInt8 = 0
        var data32: UInt32 = 0
        var bytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                    UInt8, UInt8, UInt8, UInt8) =
            (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
    }

    private static let kSMCHandleYPCEvent: UInt32 = 2
    private static let kSMCGetKeyInfo: UInt8 = 9
    private static let kSMCReadKey: UInt8 = 5

    /// Attempt to read CPU temperature. Returns nil if unavailable.
    static func cpuTemperature() -> Double? {
        guard openConnection() else { return nil }

        // Try common CPU temperature SMC keys
        let keys = ["TC0P", "TC0D", "TC0E", "TC0F", "Tp09", "Tp01"]
        for key in keys {
            if let temp = readTemperature(key: key), temp > 0, temp < 130 {
                return temp
            }
        }
        return nil
    }

    private static func readTemperature(key: String) -> Double? {
        let fourCC = encodeFourCC(key)

        // Phase 1: Get key info (data type + size)
        var infoInput = SMCParamStruct()
        infoInput.key = fourCC
        infoInput.data8 = kSMCGetKeyInfo

        guard let infoOutput = callSMC(infoInput) else { return nil }
        guard infoOutput.keyInfo.dataSize > 0 else { return nil }

        // Phase 2: Read key value
        var readInput = SMCParamStruct()
        readInput.key = fourCC
        readInput.keyInfo.dataSize = infoOutput.keyInfo.dataSize
        readInput.data8 = kSMCReadKey

        guard let readOutput = callSMC(readInput) else { return nil }

        // Parse sp78 format (signed 7.8 fixed point)
        let integerPart = Double(readOutput.bytes.0)
        let fractionalPart = Double(readOutput.bytes.1) / 256.0
        return integerPart + fractionalPart
    }

    private static func callSMC(_ input: SMCParamStruct) -> SMCParamStruct? {
        var inputCopy = input
        var output = SMCParamStruct()
        let inputSize = MemoryLayout<SMCParamStruct>.stride
        var outputSize = MemoryLayout<SMCParamStruct>.stride

        let result = IOConnectCallStructMethod(
            connection,
            kSMCHandleYPCEvent,
            &inputCopy,
            inputSize,
            &output,
            &outputSize
        )

        return result == kIOReturnSuccess ? output : nil
    }

    private static func openConnection() -> Bool {
        if isOpen { return true }

        let service = IOServiceGetMatchingService(
            kIOMainPortDefault,
            IOServiceMatching(smcServiceName)
        )
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }

        let result = IOServiceOpen(service, mach_task_self_, 0, &connection)
        guard result == kIOReturnSuccess else { return false }

        isOpen = true
        return true
    }

    private static func encodeFourCC(_ str: String) -> UInt32 {
        var result: UInt32 = 0
        for (i, byte) in str.utf8.enumerated() where i < 4 {
            result |= UInt32(byte) << UInt32((3 - i) * 8)
        }
        return result
    }
}
