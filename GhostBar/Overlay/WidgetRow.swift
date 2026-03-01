import SwiftUI

/// Renders a single widget data row: icon + label + value
struct WidgetRow: View {
    let data: WidgetData
    let fontSize: CGFloat

    var body: some View {
        HStack(spacing: 6) {
            if let color = data.statusColor {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
            } else {
                Image(systemName: data.icon)
                    .font(.system(size: fontSize - 1, weight: .medium, design: .monospaced))
                    .frame(width: 14, alignment: .center)
            }

            Text(data.label)
                .font(.system(size: fontSize, weight: .regular, design: .monospaced))

            Text(data.value)
                .font(.system(size: fontSize, weight: .semibold, design: .monospaced))

            if let secIcon = data.secondaryIcon, let secVal = data.secondaryValue {
                Image(systemName: secIcon)
                    .font(.system(size: fontSize - 1, weight: .medium, design: .monospaced))
                    .frame(width: 14, alignment: .center)
                Text(secVal)
                    .font(.system(size: fontSize, weight: .semibold, design: .monospaced))
            }
        }
        .foregroundColor(.white)
    }
}

/// Renders all rows for a widget (some widgets produce multiple rows)
struct WidgetRowGroup<W: ObservableObject & Identifiable>: View {
    @ObservedObject var widget: W
    let fontSize: CGFloat

    var body: some View {
        let rows = dataFromWidget()
        ForEach(rows) { row in
            WidgetRow(data: row, fontSize: fontSize)
        }
    }

    private func dataFromWidget() -> [WidgetData] {
        if let w = widget as? AnyWidget {
            return w.data
        }
        if let w = widget as? (any GhostWidget) {
            return w.data
        }
        return []
    }
}
