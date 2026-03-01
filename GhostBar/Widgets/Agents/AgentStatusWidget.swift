import Foundation
import SwiftUI

/// Detects running CLI coding agents (Claude Code, Gemini CLI, etc.)
/// Uses two strategies:
/// 1. Claude Code: Watch ~/.claude/projects/ for active .jsonl sessions
/// 2. Other CLIs: Process scanning via proc_listallpids()
///
/// All I/O runs on a background queue to avoid blocking the main thread.
final class AgentStatusWidget: GhostWidget {
    let id = "agents"
    let title = "Agents"
    let icon = "person.2"
    let updateInterval = Constants.agentUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    private let workQueue = DispatchQueue(label: "com.ghostbar.agents", qos: .utility)

    private struct AgentSession {
        let name: String
        let state: String
        let project: String?
        let detail: String?
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    func refresh() {
        workQueue.async { [weak self] in
            guard let self else { return }
            var sessions: [AgentSession] = []

            sessions.append(contentsOf: detectClaudeSessions())

            for binary in Constants.knownAgentBinaries where binary != "claude" {
                if ProcessReader.isRunning(name: binary) {
                    sessions.append(AgentSession(
                        name: binary.capitalized,
                        state: "running",
                        project: nil,
                        detail: nil
                    ))
                }
            }

            let newData = self.buildWidgetData(from: sessions)

            DispatchQueue.main.async {
                self.data = newData
            }
        }
    }

    private func buildWidgetData(from sessions: [AgentSession]) -> [WidgetData] {
        guard !sessions.isEmpty else { return [] }

        return sessions.map { session in
            let stateLabel: String
            let color: Color
            switch session.state {
            case "coding":      stateLabel = "coding";   color = .green
            case "reading":     stateLabel = "reading";  color = .blue
            case "running":     stateLabel = "running";  color = .orange
            case "thinking":    stateLabel = "thinking"; color = .purple
            case "idle":        stateLabel = "idle";     color = .gray
            case "listening", "needs-input":
                                stateLabel = "waiting";  color = .yellow
            default:            stateLabel = "active";   color = .green
            }

            let label = session.project.map { "\(session.name) · \($0)" } ?? session.name
            return WidgetData(
                id: "agent-\(session.name)-\(session.project ?? "unknown")",
                icon: "terminal",
                label: label,
                value: stateLabel,
                statusColor: color
            )
        }
    }

    // MARK: - Claude Session Detection

    private func detectClaudeSessions() -> [AgentSession] {
        let claudeProjectsPath = NSString(string: Constants.claudeProjectsPath).expandingTildeInPath
        let fm = FileManager.default

        guard let projectDirs = try? fm.contentsOfDirectory(atPath: claudeProjectsPath) else {
            return []
        }

        var sessions: [AgentSession] = []

        for projectDir in projectDirs {
            let projectPath = (claudeProjectsPath as NSString).appendingPathComponent(projectDir)
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: projectPath, isDirectory: &isDir), isDir.boolValue else { continue }

            guard let files = try? fm.contentsOfDirectory(atPath: projectPath) else { continue }

            for file in files where file.hasSuffix(".jsonl") {
                let filePath = (projectPath as NSString).appendingPathComponent(file)

                guard let attrs = try? fm.attributesOfItem(atPath: filePath),
                      let modDate = attrs[.modificationDate] as? Date,
                      Date().timeIntervalSince(modDate) < Constants.jsonlStaleThreshold
                else { continue }

                if let session = parseClaudeSession(filePath: filePath, projectDir: projectDir) {
                    sessions.append(session)
                }
            }
        }

        return sessions
    }

    private func parseClaudeSession(filePath: String, projectDir: String) -> AgentSession? {
        guard let fileHandle = FileHandle(forReadingAtPath: filePath) else { return nil }
        defer { fileHandle.closeFile() }

        // Read last ~50KB for recent entries
        let fileSize = fileHandle.seekToEndOfFile()
        let readStart = fileSize > 50_000 ? fileSize - 50_000 : 0
        fileHandle.seek(toFileOffset: readStart)

        guard let rawData = try? fileHandle.availableData,
              let text = String(data: rawData, encoding: .utf8)
        else { return nil }

        let lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
        let validLines = readStart > 0 ? Array(lines.dropFirst()) : lines

        var latestState = "idle"
        var latestDetail: String?
        var lastAssistantDate: Date?
        var lastUserDate: Date?

        for line in validLines {
            guard let jsonData = line.data(using: .utf8),
                  let entry = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
            else { continue }

            let type = entry["type"] as? String ?? ""
            let timestamp = entry["timestamp"] as? String

            let date = timestamp.flatMap { Self.isoFormatter.date(from: $0) }

            if type == "assistant" {
                lastAssistantDate = date ?? lastAssistantDate

                if let message = entry["message"] as? [String: Any],
                   let content = message["content"] as? [[String: Any]] {
                    let toolUses = content.filter { ($0["type"] as? String) == "tool_use" }
                    let textBlocks = content.filter { ($0["type"] as? String) == "text" }

                    if let lastTool = toolUses.last {
                        let toolName = lastTool["name"] as? String ?? ""
                        let input = lastTool["input"] as? [String: Any] ?? [:]

                        if ["Write", "Edit", "NotebookEdit"].contains(toolName) {
                            latestState = "coding"
                            latestDetail = (input["file_path"] as? String)?.components(separatedBy: "/").last
                        } else if ["Read", "Glob", "Grep"].contains(toolName) {
                            latestState = "reading"
                            latestDetail = (input["pattern"] as? String) ?? (input["file_path"] as? String)?.components(separatedBy: "/").last
                        } else if toolName == "Bash" {
                            latestState = "running"
                            latestDetail = (input["command"] as? String).map { String($0.prefix(40)) }
                        } else if toolName.contains("Search") || toolName.contains("Fetch") {
                            latestState = "browsing"
                        } else {
                            latestState = "working"
                        }
                    } else if !textBlocks.isEmpty {
                        latestState = "talking"
                    } else {
                        latestState = "thinking"
                    }
                }
            } else if type == "user" {
                lastUserDate = date ?? lastUserDate
                latestState = "listening"
            }
        }

        // Agent needs input if last entry was assistant
        if let assistantDate = lastAssistantDate {
            if lastUserDate == nil || assistantDate > (lastUserDate ?? .distantPast) {
                latestState = "needs-input"
            }
        }

        let project = projectDir
            .replacingOccurrences(of: "-Users-", with: "")
            .components(separatedBy: "-")
            .last ?? projectDir

        return AgentSession(name: "Claude", state: latestState, project: project, detail: latestDetail)
    }
}
