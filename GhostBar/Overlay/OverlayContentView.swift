import SwiftUI

struct OverlayContentView: View {
    @ObservedObject var widgetManager: WidgetManager
    @AppStorage(Constants.opacityKey) private var opacity: Double = Constants.defaultOpacity
    @AppStorage(Constants.fontSizeKey) private var fontSizeRaw: String = Constants.defaultFontSize.rawValue
    @AppStorage(Constants.glassmorphismKey) private var glassmorphism: Bool = Constants.defaultGlassmorphism

    private var fontSize: FontSizeOption {
        FontSizeOption(rawValue: fontSizeRaw) ?? .medium
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            ForEach(widgetManager.activeWidgets, id: \.id) { widget in
                widget.makeView(fontSize: fontSize.size)
            }
        }
        .padding(8)
        .background {
            if glassmorphism {
                GlassmorphismBackground()
            }
        }
        .opacity(opacity)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}

/// NSVisualEffectView wrapped for SwiftUI — real macOS vibrancy blur
struct GlassmorphismBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .hudWindow
        view.blendingMode = .behindWindow
        view.state = .active
        view.wantsLayer = true
        view.layer?.cornerRadius = 10
        view.layer?.masksToBounds = true
        view.layer?.borderWidth = 0.5
        view.layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
