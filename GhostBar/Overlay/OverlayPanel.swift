import Cocoa
import SwiftUI

final class OverlayPanel: NSPanel {
    private let widgetManager: WidgetManager

    init(widgetManager: WidgetManager) {
        self.widgetManager = widgetManager

        // Calculate position: top-right, below menu bar
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let panelWidth: CGFloat = 220
        let panelHeight: CGFloat = 300
        let padding: CGFloat = 12
        let panelRect = NSRect(
            x: screenFrame.maxX - panelWidth - padding,
            y: screenFrame.maxY - panelHeight - padding,
            width: panelWidth,
            height: panelHeight
        )

        super.init(
            contentRect: panelRect,
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )

        // Transparent, floating, click-through
        level = .floating
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        ignoresMouseEvents = UserDefaults.standard.object(forKey: Constants.clickThroughKey) as? Bool ?? Constants.defaultClickThrough
        isMovableByWindowBackground = false

        // SwiftUI content — frame pinned to panel bounds, auto-resizes
        let contentView = OverlayContentView(widgetManager: widgetManager)
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.frame = NSRect(origin: .zero, size: panelRect.size)
        hostingView.autoresizingMask = [.width, .height]
        self.contentView = hostingView
    }

    func show() {
        orderFrontRegardless()
    }

    func updateClickThrough(_ enabled: Bool) {
        ignoresMouseEvents = enabled
    }

    func updatePosition(x: CGFloat, y: CGFloat) {
        setFrameOrigin(NSPoint(x: x, y: y))
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
