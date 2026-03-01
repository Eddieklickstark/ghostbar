import Foundation

enum Constants {
    // MARK: - UserDefaults Keys
    static let opacityKey = "ghostbar.opacity"
    static let fontSizeKey = "ghostbar.fontSize"
    static let clickThroughKey = "ghostbar.clickThrough"
    static let launchAtLoginKey = "ghostbar.launchAtLogin"
    static let enabledWidgetsKey = "ghostbar.enabledWidgets"
    static let widgetOrderKey = "ghostbar.widgetOrder"
    static let overlayXKey = "ghostbar.overlayX"
    static let overlayYKey = "ghostbar.overlayY"
    static let glassmorphismKey = "ghostbar.glassmorphism"
    static let showPercentageKey = "ghostbar.showPercentage"

    // MARK: - Defaults
    static let defaultOpacity: Double = 0.4
    static let defaultFontSize: FontSizeOption = .medium
    static let defaultClickThrough = true
    static let defaultGlassmorphism = false

    // MARK: - Update Intervals (seconds)
    static let cpuUpdateInterval: TimeInterval = 2
    static let memoryUpdateInterval: TimeInterval = 5
    static let networkUpdateInterval: TimeInterval = 2
    static let batteryUpdateInterval: TimeInterval = 30
    static let diskUpdateInterval: TimeInterval = 30
    static let temperatureUpdateInterval: TimeInterval = 5
    static let agentUpdateInterval: TimeInterval = 3

    // MARK: - Agent Detection
    static let claudeProjectsPath = "~/.claude/projects"
    static let jsonlStaleThreshold: TimeInterval = 3600 // 1 hour
    static let knownAgentBinaries = ["claude", "gemini", "aider", "opencode"]
}

enum FontSizeOption: String, CaseIterable, Codable {
    case small, medium, large

    var size: CGFloat {
        switch self {
        case .small: return 11
        case .medium: return 13
        case .large: return 15
        }
    }
}
