import SwiftUI
import Combine

@main
struct DailyPulseApp: App {
    @State private var store = Store()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            TabView {
                ChecklistView().tabItem { Label("Routine", systemImage: "checklist") }
                WeightView().tabItem { Label("Weight", systemImage: "scalemass") }
                WaterView().tabItem { Label("Water", systemImage: "drop.fill") }
                SettingsView().tabItem { Label("Settings", systemImage: "gear") }
            }
            .environment(store)
            .task {
                await Notifier.shared.requestPermission()
                Notifier.shared.reschedule(store.data.settings)
            }
            .onChange(of: phase) { if phase == .active { store.refreshDay() } }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)
                .receive(on: RunLoop.main)) { _ in store.refreshDay() }
        }
    }
}
