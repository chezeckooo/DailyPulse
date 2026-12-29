import SwiftUI

struct ChecklistView: View {
    @Environment(Store.self) private var store
    @State private var editing: HygieneTask?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("\(store.streak) day streak", systemImage: "flame.fill")
                    NavigationLink("History") { HistoryView() }
                }
                ForEach(Period.allCases) { period in
                    Section(period.rawValue) {
                        ForEach(store.data.tasks.filter { $0.period == period }) { task in
                            Button { store.toggle(task) } label: {
                                Label(task.name, systemImage: store.isDone(task) ? "checkmark.circle.fill" : "circle")
                            }
                            .foregroundStyle(.primary)
                            .swipeActions {
                                Button("Delete", role: .destructive) { store.delete(task) }
                                Button("Edit") { editing = task }.tint(.blue)
                            }
                        }
                    }
                }
            }
            .navigationTitle("DailyPulse")
            .toolbar {
                Button("Add", systemImage: "plus") { editing = HygieneTask(name: "", period: .morning) }
            }
            .sheet(item: $editing) { TaskEditor(task: $0) }
        }
    }
}

struct TaskEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var task: HygieneTask

    var body: some View {
        NavigationStack {
            Form {
                TextField("Task name", text: $task.name)
                Picker("When", selection: $task.period) {
                    ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            .navigationTitle("Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { store.upsert(task); dismiss() }
                        .disabled(task.name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

struct HistoryView: View {
    @Environment(Store.self) private var store

    var body: some View {
        List(store.data.days.keys.sorted(by: >), id: \.self) { key in
            let record = store.data.days[key]!
            LabeledContent(Day.date(key).formatted(date: .abbreviated, time: .omitted),
                           value: "\(record.done.count)/\(record.total)\(record.complete ? " ✅" : "")")
        }
        .navigationTitle("History")
    }
}
