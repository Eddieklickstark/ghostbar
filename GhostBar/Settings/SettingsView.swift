import SwiftUI
import ServiceManagement

struct SettingsView: View {
    @ObservedObject var widgetManager: WidgetManager
    let overlayPanel: OverlayPanel

    var body: some View {
        TabView {
            AppearanceSettings(overlayPanel: overlayPanel)
                .tabItem {
                    Label("Appearance", systemImage: "paintbrush")
                }

            WidgetToggleList(widgetManager: widgetManager)
                .tabItem {
                    Label("Widgets", systemImage: "square.grid.2x2")
                }

            GeneralSettings()
                .tabItem {
                    Label("General", systemImage: "gear")
                }
        }
        .frame(width: 360, height: 420)
        .padding(12)
    }
}

struct GeneralSettings: View {
    @AppStorage(Constants.launchAtLoginKey) private var launchAtLogin = false

    var body: some View {
        Form {
            Section("Startup") {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in
                        setLaunchAtLogin(newValue)
                    }
            }

            Section("About") {
                LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                LabeledContent("Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                Link("GitHub", destination: URL(string: "https://github.com/Eddieklickstark/ghostbar")!)
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        // ServiceManagement framework for modern macOS launch-at-login
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Launch at login error: \(error)")
            }
        }
    }
}
