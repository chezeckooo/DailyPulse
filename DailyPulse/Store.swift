import SwiftUI
import Observation

enum Period: String, Codable, CaseIterable, Identifiable {
    case morning = "Morning", afternoon = "Afternoon", night = "Night"
    var id: String { rawValue }
}

struct HygieneTask: Codable, Identifiable {
    var id = UUID()
    var name: String
    var period: Period
}

struct DayRecord: Codable {
    var done: Set<UUID> = []
    var total = 0
    var complete: Bool { total > 0 && done.count >= total }
}

struct WeighIn: Codable {
    var morning: Double?
    var night: Double?
}

struct AppSettings: Codable, Equatable {
    // Times are minutes after midnight
    var morning = 7 * 60
    var afternoon = 13 * 60
    var night = 21 * 60
    var routinesOn = true
    var waterOn = true
    var waterStart = 9 * 60
    var waterEnd = 21 * 60
    var waterHours = 2
    var waterGoal = 64
}

struct AppData: Codable {
    var tasks: [HygieneTask] = [
        .init(name: "Brush Teeth", period: .morning),
        .init(name: "Wash Face", period: .morning),
        .init(name: "Deodorant", period: .morning),
        .init(name: "Drink a glass of water", period: .afternoon),
        .init(name: "Shower", period: .night),
        .init(name: "Brush Teeth", period: .night),
        .init(name: "Wash Face", period: .night)
    ]
    var days: [String: DayRecord] = [:]
    var weights: [String: WeighIn] = [:]
    var water: [String: Int] = [:]
    var settings = AppSettings()
}

enum Day {
    static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func key(_ d: Date) -> String { formatter.string(from: d) }
    static func date(_ k: String) -> Date { formatter.date(from: k) ?? .now }
    static func ago(_ n: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -n, to: Calendar.current.startOfDay(for: .now))!
    }
}

@Observable
final class Store {
    var data: AppData { didSet { save() } }
    var today = Day.key(.now)

    init() {
        if let raw = UserDefaults.standard.data(forKey: "appData"),
           let saved = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = saved
        } else {
            data = AppData()
        }
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: "appData")
        }
    }

    func refreshDay() { today = Day.key(.now) }

    func isDone(_ t: HygieneTask) -> Bool { data.days[today]?.done.contains(t.id) ?? false }

    func toggle(_ t: HygieneTask) {
        refreshDay()
        var r = data.days[today] ?? DayRecord()
        if r.done.remove(t.id) == nil { r.done.insert(t.id) }
        r.total = data.tasks.count
        data.days[today] = r
    }

    func upsert(_ t: HygieneTask) {
        if let i = data.tasks.firstIndex(where: { $0.id == t.id }) {
            data.tasks[i] = t
        } else {
            data.tasks.append(t)
        }
        data.days[today]?.total = data.tasks.count
    }

    func delete(_ t: HygieneTask) {
        data.tasks.removeAll { $0.id == t.id }
        data.days[today]?.done.remove(t.id)
        data.days[today]?.total = data.tasks.count
    }

    var streak: Int {
        var n = data.days[today]?.complete == true ? 1 : 0
        var back = 1
        while data.days[Day.key(Day.ago(back))]?.complete == true {
            n += 1
            back += 1
        }
        return n
    }
}
