import SwiftUI

struct AppearanceSettings: View {
    let overlayPanel: OverlayPanel

    @AppStorage(Constants.opacityKey) private var opacity: Double = Constants.defaultOpacity
    @AppStorage(Constants.fontSizeKey) private var fontSizeRaw: String = Constants.defaultFontSize.rawValue
    @AppStorage(Constants.clickThroughKey) private var clickThrough: Bool = Constants.defaultClickThrough
    @AppStorage(Constants.glassmorphismKey) private var glassmorphism: Bool = Constants.defaultGlassmorphism
    @AppStorage(Constants.showPercentageKey) private var showPercentage: Bool = false

    var body: some View {
        Form {
            Section("Background") {
                Toggle("Glassmorphism", isOn: $glassmorphism)
                Text("Frosted glass background for better contrast")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Opacity") {
                HStack {
                    Text("\(Int(opacity * 100))%")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                    Slider(value: $opacity, in: 0.1...1.0, step: 0.05)
                        .onChange(of: opacity) { _, _ in
                            // Overlay updates automatically via @AppStorage
                        }
                }
            }

            Section("Font Size") {
                Picker("Size", selection: $fontSizeRaw) {
                    ForEach(FontSizeOption.allCases, id: \.rawValue) { option in
                        Text(option.rawValue.capitalized).tag(option.rawValue)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Display") {
                Toggle("RAM & Disk as percentage", isOn: $showPercentage)
            }

            Section("Interaction") {
                Toggle("Click-through (clicks pass to windows behind)", isOn: $clickThrough)
                    .onChange(of: clickThrough) { _, newValue in
                        overlayPanel.updateClickThrough(newValue)
                    }
            }

            Section("Preview") {
                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        previewRow(icon: "cpu", label: "CPU", value: "42%")
                        previewRow(icon: "memorychip", label: "RAM", value: "8.2 / 16 GB")
                        previewRow(icon: "arrow.down", label: "↓", value: "12.4 MB/s")
                    }
                    .padding(8)
                    .background {
                        if glassmorphism {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(.white.opacity(0.15), lineWidth: 0.5)
                                )
                        } else {
                            Color.clear
                        }
                    }
                    .opacity(opacity)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func previewRow(icon: String, label: String, value: String) -> some View {
        let fontSize = (FontSizeOption(rawValue: fontSizeRaw) ?? .medium).size
        return HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: fontSize - 1, weight: .medium, design: .monospaced))
                .frame(width: 14)
            Text(label)
                .font(.system(size: fontSize, weight: .regular, design: .monospaced))
            Text(value)
                .font(.system(size: fontSize, weight: .semibold, design: .monospaced))
        }
        .foregroundColor(.white)
    }
}
