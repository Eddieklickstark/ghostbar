import SwiftUI

struct WidgetToggleList: View {
    @ObservedObject var widgetManager: WidgetManager

    var body: some View {
        Form {
            Section("Enabled Widgets") {
                Text("Toggle widgets on/off. Drag to reorder.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                List {
                    ForEach(widgetManager.widgets, id: \.id) { widget in
                        HStack {
                            Image(systemName: widget.icon)
                                .frame(width: 20)
                                .foregroundColor(.secondary)

                            Text(widget.title)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Toggle("", isOn: Binding(
                                get: { widget.isEnabled },
                                set: { newValue in
                                    widget.isEnabled = newValue
                                    widgetManager.saveEnabledState()
                                    widgetManager.objectWillChange.send()
                                }
                            ))
                            .toggleStyle(.switch)
                            .labelsHidden()
                        }
                    }
                    .onMove { source, destination in
                        widgetManager.moveWidget(from: source, to: destination)
                    }
                }
                .frame(height: 260)
            }
        }
        .formStyle(.grouped)
    }
}
