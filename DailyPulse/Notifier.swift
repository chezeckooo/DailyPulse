import UserNotifications

final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notifier()
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func reschedule(_ s: AppSettings) {
        center.removeAllPendingNotificationRequests()
        if s.routinesOn {
            add("morning", s.morning, "Morning routine", "Time for your morning checklist.")
            add("afternoon", s.afternoon, "Afternoon routine", "Check off your afternoon tasks.")
            add("night", s.night, "Night routine", "Wind down and finish your checklist.")
        }
        if s.waterOn && s.waterStart <= s.waterEnd {
            for m in stride(from: s.waterStart, through: s.waterEnd, by: s.waterHours * 60) {
                add("water-\(m)", m, "Drink water 💧", "Have a glass and log it.")
            }
        }
    }

    private func add(_ id: String, _ minutes: Int, _ title: String, _ body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let time = DateComponents(hour: minutes / 60, minute: minutes % 60)
        let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
