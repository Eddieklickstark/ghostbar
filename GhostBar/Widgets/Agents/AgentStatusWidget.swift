import Foundation
import SwiftUI

/// Detects running CLI coding agents (Claude Code, Gemini CLI, etc.)
/// Uses two strategies:
/// 1. Claude Code: Watch ~/.claude/projects/ for active .jsonl sessions
/// 2. Other CLIs: Process scanning via proc_listallpids()
final class AgentStatusWidget: GhostWidget {
    let id = "agents"
    let title = "Agents"
    let icon = "person.2"
    let updateInterval = Constants.agentUpdateInterval
    var isEnabled = true

    @Published var data: [WidgetData] = []

    private struct AgentSession {
        let name: String        // "Claude", "Gemini", etc.
        let state: String       // "coding", "reading", "running", "idle", etc.
        let project: String?    // Project folder name
        let detail: String?     // e.g. file being edited
    }

    func refresh() {
        var sessions: [AgentSession] = []

        // 1. Claude Code — parse JSONL files
        sessions.append(contentsOf: detectClaudeSessions())

        // 2. Other CLIs — process scan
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

        if sessions.isEmpty {
            data = []
            return
        }

        data = sessions.map { session in
            let stateEmoji: String
            let color: Color
            switch session.state {
            case "coding":
                stateEmoji = "coding"
                color = .green
            case "reading":
                stateEmoji = "reading"
                color = .blue
            case "running":
                stateEmoji = "running"
                color = .orange
            case "thinking":
                stateEmoji = "thinking"
                color = .purple
            case "idle":
                stateEmoji = "idle"
                color = .gray
            case "listening", "needs-input":
                stateEmoji = "waiting"
                color = .yellow
            default:
                stateEmoji = "active"
                color = .green
            }

            let label = session.project.map { "\(session.name) · \($0)" } ?? session.name
            return WidgetData(
                id: "agent-\(session.name)-\(session.project ?? "unknown")",
                icon: "terminal",
                label: label,
                value: stateEmoji,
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

                // Skip stale files (older than 1 hour)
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
        // Read last ~50KB of the file to find the most recent entries
        guard let fileHandle = FileHandle(forReadingAtPath: filePath) else { return nil }
        defer { fileHandle.closeFile() }

        let fileSize = fileHandle.seekToEndOfFile()
        let readStart = fileSize > 50_000 ? fileSize - 50_000 : 0
        fileHandle.seek(toFileOffset: readStart)

        guard let data = try? fileHandle.availableData,
              let text = String(data: data, encoding: .utf8)
        else { return nil }

        let lines = text.components(separatedBy: "\n").filter { !$0.isEmpty }
        // If we started mid-file, skip first partial line
        let validLines = readStart > 0 ? Array(lines.dropFirst()) : lines

        var latestState = "idle"
        var latestDetail: String?
        var lastAssistantTs: String?
        var lastUserTs: String?

        for line in validLines {
            guard let jsonData = line.data(using: .utf8),
                  let entry = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
            else { continue }

            let type = entry["type"] as? String ?? ""
            let timestamp = entry["timestamp"] as? String

            if type == "assistant" {
                lastAssistantTs = timestamp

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
                lastUserTs = timestamp
                latestState = "listening"
            }
        }

        // If last entry was assistant, agent might need input
        if let assistantTs = lastAssistantTs {
            if lastUserTs == nil || assistantTs > (lastUserTs ?? "") {
                latestState = "needs-input"
            }
        }

        // Extract project name from folder
        let project = projectDir
            .replacingOccurrences(of: "-Users-", with: "")
            .components(separatedBy: "-")
            .last ?? projectDir

        return AgentSession(name: "Claude", state: latestState, project: project, detail: latestDetail)
    }
}
