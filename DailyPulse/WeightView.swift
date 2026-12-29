import SwiftUI
import Charts

private struct Point: Identifiable {
    let date: Date
    let series: String
    let lbs: Double
    var id: String { series + Day.key(date) }
}

struct WeightView: View {
    @Environment(Store.self) private var store
    @State private var date = Date.now
    @State private var morning = ""
    @State private var night = ""
    @State private var range = 7
    @FocusState private var typing: Bool

    private var points: [Point] {
        let cutoff = range == 0 ? Date.distantPast : Day.ago(range - 1)
        return store.data.weights.keys.sorted().flatMap { key -> [Point] in
            let d = Day.date(key)
            guard d >= cutoff, let w = store.data.weights[key] else { return [] }
            var out: [Point] = []
            if let m = w.morning { out.append(Point(date: d, series: "Morning", lbs: m)) }
            if let n = w.night { out.append(Point(date: d, series: "Night", lbs: n)) }
            return out
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Log (lbs)") {
                    DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                    TextField("Morning weight", text: $morning).keyboardType(.decimalPad).focused($typing)
                    TextField("Night weight", text: $night).keyboardType(.decimalPad).focused($typing)
                    Button("Save", action: save)
                }
                Section("Trend") {
                    Picker("Range", selection: $range) {
                        Text("7 days").tag(7)
                        Text("30 days").tag(30)
                        Text("All").tag(0)
                    }
                    .pickerStyle(.segmented)
                    if points.isEmpty {
                        Text("No entries in this range.").foregroundStyle(.secondary)
                    } else {
                        Chart(points) { p in
                            LineMark(x: .value("Date", p.date), y: .value("lbs", p.lbs))
                                .foregroundStyle(by: .value("Time", p.series))
                            PointMark(x: .value("Date", p.date), y: .value("lbs", p.lbs))
                                .foregroundStyle(by: .value("Time", p.series))
                        }
                        .chartYScale(domain: .automatic(includesZero: false))
                        .frame(height: 240)
                    }
                }
                Section("Entries (swipe to delete)") {
                    ForEach(store.data.weights.keys.sorted(by: >), id: \.self) { key in
                        let w = store.data.weights[key]!
                        LabeledContent(key, value: "AM \(text(w.morning, "–"))  PM \(text(w.night, "–"))")
                            .swipeActions {
                                Button("Delete", role: .destructive) {
                                    store.data.weights[key] = nil
                                    load()
                                }
                            }
                    }
                }
            }
            .navigationTitle("Weight")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { typing = false }
                }
            }
            .onAppear(perform: load)
            .onChange(of: date) { load() }
        }
    }

    private func text(_ v: Double?, _ empty: String = "") -> String {
        v.map { String(format: "%.1f", $0) } ?? empty
    }

    private func parse(_ s: String) -> Double? {
        guard let v = Double(s.replacingOccurrences(of: ",", with: ".")), v > 0 else { return nil }
        return v
    }

    private func load() {
        let w = store.data.weights[Day.key(date)]
        morning = text(w?.morning)
        night = text(w?.night)
    }

    private func save() {
        let w = WeighIn(morning: parse(morning), night: parse(night))
        store.data.weights[Day.key(date)] = (w.morning == nil && w.night == nil) ? nil : w
        typing = false
        load()
    }
}
