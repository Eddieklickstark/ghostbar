import Foundation
import Darwin

private let kPathBufferSize = 4096 // PROC_PIDPATHINFO_MAXSIZE

struct ProcessReader {
    /// Check if a process with a given name is currently running
    static func isRunning(name: String) -> Bool {
        let bufferSize = proc_listallpids(nil, 0)
        guard bufferSize > 0 else { return false }

        var pids = [pid_t](repeating: 0, count: Int(bufferSize))
        let actualCount = proc_listallpids(&pids, Int32(pids.count) * Int32(MemoryLayout<pid_t>.size))
        guard actualCount > 0 else { return false }

        let nameToFind = name.lowercased()

        for i in 0..<Int(actualCount) {
            let pid = pids[i]
            guard pid > 0 else { continue }

            var pathBuffer = [CChar](repeating: 0, count: kPathBufferSize)
            let pathLen = proc_pidpath(pid, &pathBuffer, UInt32(pathBuffer.count))
            guard pathLen > 0 else { continue }

            let path = String(cString: pathBuffer)
            let binary = (path as NSString).lastPathComponent.lowercased()

            if binary == nameToFind || binary.hasPrefix(nameToFind) {
                return true
            }
        }

        return false
    }

    /// List all PIDs matching a given binary name
    static func pidsFor(name: String) -> [pid_t] {
        let bufferSize = proc_listallpids(nil, 0)
        guard bufferSize > 0 else { return [] }

        var pids = [pid_t](repeating: 0, count: Int(bufferSize))
        let actualCount = proc_listallpids(&pids, Int32(pids.count) * Int32(MemoryLayout<pid_t>.size))
        guard actualCount > 0 else { return [] }

        let nameToFind = name.lowercased()
        var result: [pid_t] = []

        for i in 0..<Int(actualCount) {
            let pid = pids[i]
            guard pid > 0 else { continue }

            var pathBuffer = [CChar](repeating: 0, count: kPathBufferSize)
            let pathLen = proc_pidpath(pid, &pathBuffer, UInt32(pathBuffer.count))
            guard pathLen > 0 else { continue }

            let path = String(cString: pathBuffer)
            let binary = (path as NSString).lastPathComponent.lowercased()

            if binary == nameToFind || binary.hasPrefix(nameToFind) {
                result.append(pid)
            }
        }

        return result
    }
}
