import SwiftUI

/// Describes a single piece of data displayed in the overlay
struct WidgetData: Identifiable {
    let id: String
    let icon: String          // SF Symbol name
    let label: String         // e.g. "CPU", "RAM"
    let value: String         // e.g. "42%", "8.2 / 16 GB"
    var secondaryIcon: String? = nil
    var secondaryValue: String? = nil
    var statusColor: Color? = nil
}

/// Protocol for all GhostBar widgets
protocol GhostWidget: AnyObject, ObservableObject, Identifiable {
    var id: String { get }
    var title: String { get }
    var icon: String { get }
    var isEnabled: Bool { get set }
    var updateInterval: TimeInterval { get }
    var data: [WidgetData] { get }
    func refresh()
}

extension GhostWidget {
    func makeView(fontSize: CGFloat) -> some View {
        WidgetRowGroup(widget: self, fontSize: fontSize)
    }
}

/// Type-erased wrapper so WidgetManager can hold heterogeneous widgets
final class AnyWidget: Identifiable, ObservableObject {
    let id: String
    let title: String
    let icon: String
    let updateInterval: TimeInterval

    private let _isEnabled: () -> Bool
    private let _setEnabled: (Bool) -> Void
    private let _refresh: () -> Void
    private let _data: () -> [WidgetData]
    var isEnabled: Bool {
        get { _isEnabled() }
        set { _setEnabled(newValue) }
    }

    var data: [WidgetData] { _data() }

    init<W: GhostWidget>(_ widget: W) where W.ObjectWillChangePublisher == ObservableObjectPublisher {
        self.id = widget.id
        self.title = widget.title
        self.icon = widget.icon
        self.updateInterval = widget.updateInterval
        self._isEnabled = { widget.isEnabled }
        self._setEnabled = { widget.isEnabled = $0 }
        self._refresh = { widget.refresh() }
        self._data = { widget.data }

        // Forward change notifications
        widget.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }.store(in: &cancellables)
    }

    func refresh() { _refresh() }

    func makeView(fontSize: CGFloat) -> some View {
        WidgetRowGroup(widget: self, fontSize: fontSize)
    }

    private var cancellables = Set<AnyCancellable>()
}

import Combine
