import Cocoa
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var overlayPanel: OverlayPanel?
    private var widgetManager: WidgetManager?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        let manager = WidgetManager()
        widgetManager = manager

        let panel = OverlayPanel(widgetManager: manager)
        overlayPanel = panel
        panel.show()

        manager.startAll()
    }

    /// Called when the user clicks the app icon in /Applications, Spotlight, or Dock.
    /// Since the overlay runs as .accessory (no Dock icon), this is the primary
    /// way to access Settings. The app briefly appears in the Dock while the
    /// Settings window is open, then disappears again when it's closed.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    @objc private func openSettings() {
        // Show Dock icon temporarily while Settings is open
        NSApp.setActivationPolicy(.regular)

        if let window = settingsWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        guard let manager = widgetManager, let panel = overlayPanel else { return }

        let settingsView = SettingsView(widgetManager: manager, overlayPanel: panel)
        let hostingController = NSHostingController(rootView: settingsView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "GhostBar Settings"
        window.setContentSize(NSSize(width: 380, height: 480))
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        settingsWindow = window
    }
}

// MARK: - NSWindowDelegate

extension AppDelegate: NSWindowDelegate {
    /// When Settings window closes, hide from Dock again
    func windowWillClose(_ notification: Notification) {
        guard let closingWindow = notification.object as? NSWindow,
              closingWindow === settingsWindow else { return }

        DispatchQueue.main.async {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}
