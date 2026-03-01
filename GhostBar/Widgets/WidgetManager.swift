import Foundation
import Combine
import SwiftUI

@MainActor
final class WidgetManager: ObservableObject {
    @Published var widgets: [AnyWidget] = []
    @Published private(set) var activeWidgets: [AnyWidget] = []
    private var timers: [String: Timer] = [:]
    private var cancellables = Set<AnyCancellable>()

    init() {
        let cpuWidget = CPUWidget()
        let memoryWidget = MemoryWidget()
        let networkWidget = NetworkWidget()
        let batteryWidget = BatteryWidget()
        let diskWidget = DiskWidget()
        let temperatureWidget = TemperatureWidget()
        let agentWidget = AgentStatusWidget()

        let allWidgets: [AnyWidget] = [
            AnyWidget(cpuWidget),
            AnyWidget(memoryWidget),
            AnyWidget(networkWidget),
            AnyWidget(batteryWidget),
            AnyWidget(diskWidget),
            AnyWidget(temperatureWidget),
            AnyWidget(agentWidget),
        ]

        // Restore enabled state from UserDefaults
        if let enabledSet = UserDefaults.standard.stringArray(forKey: Constants.enabledWidgetsKey) {
            for w in allWidgets {
                w.isEnabled = enabledSet.contains(w.id)
            }
        }

        self.widgets = allWidgets

        // Forward changes from child widgets
        for widget in allWidgets {
            widget.objectWillChange.sink { [weak self] _ in
                self?.objectWillChange.send()
            }.store(in: &cancellables)
        }

        rebuildActiveWidgets()
    }

    func startAll() {
        for widget in widgets {
            startTimer(for: widget)
        }
    }

    func stopAll() {
        for (_, timer) in timers {
            timer.invalidate()
        }
        timers.removeAll()
    }

    func saveEnabledState() {
        let enabled = widgets.filter(\.isEnabled).map(\.id)
        UserDefaults.standard.set(enabled, forKey: Constants.enabledWidgetsKey)
        rebuildActiveWidgets()
    }

    func saveOrder(_ ids: [String]) {
        UserDefaults.standard.set(ids, forKey: Constants.widgetOrderKey)
        rebuildActiveWidgets()
    }

    func moveWidget(from source: IndexSet, to destination: Int) {
        var order = activeWidgets.map(\.id)
        order.move(fromOffsets: source, toOffset: destination)
        saveOrder(order)
    }

    private func rebuildActiveWidgets() {
        let order = UserDefaults.standard.stringArray(forKey: Constants.widgetOrderKey) ?? widgets.map(\.id)
        activeWidgets = widgets
            .filter { $0.isEnabled }
            .sorted { a, b in
                let ia = order.firstIndex(of: a.id) ?? Int.max
                let ib = order.firstIndex(of: b.id) ?? Int.max
                return ia < ib
            }
    }

    private func startTimer(for widget: AnyWidget) {
        widget.refresh()
        let timer = Timer.scheduledTimer(withTimeInterval: widget.updateInterval, repeats: true) { _ in
            widget.refresh()
        }
        RunLoop.main.add(timer, forMode: .common)
        timers[widget.id] = timer
    }
}
