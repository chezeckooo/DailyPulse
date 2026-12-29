import SwiftUI

struct WaterView: View {
    @Environment(Store.self) private var store
    private var total: Int { store.data.water[store.today] ?? 0 }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Gauge(value: min(Double(total) / Double(store.data.settings.waterGoal), 1)) {
                    Text("Water")
                } currentValueLabel: {
                    Text("\(total)")
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .tint(.blue)
                .scaleEffect(3)
                .frame(height: 200)

                Text("\(total) of \(store.data.settings.waterGoal) oz").font(.title2.bold())
                HStack {
                    Button("+ 8 oz") { add(8) }
                    Button("+ 16 oz") { add(16) }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Button("Undo 8 oz") { add(-8) }.disabled(total == 0)
            }
            .navigationTitle("Water")
        }
    }

    private func add(_ oz: Int) {
        store.refreshDay()
        store.data.water[store.today] = max(0, total + oz)
    }
}
