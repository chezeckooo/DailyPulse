import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase
    @State private var allowed = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Notifications") {
                    LabeledContent("Permission", value: allowed ? "Allowed" : "Not allowed")
                    Button("Request permission") {
                        Task {
                            await Notifier.shared.requestPermission()
                            await check()
                            Notifier.shared.reschedule(store.data.settings)
                        }
                    }
                    Button("Open iOS Settings") {
                        openURL(URL(string: UIApplication.openSettingsURLString)!)
                    }
                }
                Section("Routine reminders") {
                    Toggle("Enabled", isOn: $store.data.settings.routinesOn)
                    time("Morning", $store.data.settings.morning)
                    time("Afternoon", $store.data.settings.afternoon)
                    time("Night", $store.data.settings.night)
                }
                Section("Water") {
                    Stepper("Goal: \(store.data.settings.waterGoal) oz",
                            value: $store.data.settings.waterGoal, in: 8...256, step: 8)
                    Toggle("Reminders", isOn: $store.data.settings.waterOn)
                    Stepper("Every \(store.data.settings.waterHours) hr",
                            value: $store.data.settings.waterHours, in: 1...6)
                    time("From", $store.data.settings.waterStart)
                    time("Until", $store.data.settings.waterEnd)
                }
            }
            .navigationTitle("Settings")
            .task { await check() }
            .onChange(of: phase) { Task { await check() } }
            .onChange(of: store.data.settings) { Notifier.shared.reschedule(store.data.settings) }
        }
    }

    private func check() async {
        let s = await UNUserNotificationCenter.current().notificationSettings()
        allowed = s.authorizationStatus == .authorized
    }

    private func time(_ title: String, _ minutes: Binding<Int>) -> some View {
        let date = Binding<Date>(
            get: {
                Calendar.current.date(bySettingHour: minutes.wrappedValue / 60,
                                      minute: minutes.wrappedValue % 60, second: 0, of: .now) ?? .now
            },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                minutes.wrappedValue = c.hour! * 60 + c.minute!
            })
        return DatePicker(title, selection: date, displayedComponents: .hourAndMinute)
    }
}
