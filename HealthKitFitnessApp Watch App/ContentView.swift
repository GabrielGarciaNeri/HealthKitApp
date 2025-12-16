
import SwiftUI
import HealthKit
import Charts
import Combine

// MARK .- Manager
class HealthDataManager: ObservableObject {
    private var healthStore = HKHealthStore()
    @Published var heartRates: [HKQuantitySample] = []
    @Published var steps: Double = 0
    @Published var activeEnergy: Double = 0

    init() {
        requestAuthorization()
    }

    func requestAuthorization() {
        let typesToShare: Set = [
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKObjectType.quantityType(forIdentifier: .heartRate)!
        ]
        let typesToRead: Set = [
            HKObjectType.quantityType(forIdentifier: .heartRate)!,
            HKObjectType.quantityType(forIdentifier: .stepCount)!,
            HKObjectType.quantityType(forIdentifier: .activeEnergyBurned)!
        ]

        healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { success, error in
            if success {
                self.fetchHealthData()
            }
        }
    }

    func fetchHealthData() {
        fetchHeartRate()
        fetchSteps()
        fetchActiveEnergy()
    }

    func fetchHeartRate() {
        guard let sampleType = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }
        let startDate = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)

        let query = HKSampleQuery(sampleType: sampleType, predicate: predicate, limit: 100, sortDescriptors: [NSSortDescriptor(key: "startDate", ascending: true)]) { _, samples, _ in
            DispatchQueue.main.async {
                self.heartRates = (samples as? [HKQuantitySample]) ?? []
            }
        }
        healthStore.execute(query)
    }

    func fetchSteps() {
        guard let sampleType = HKSampleType.quantityType(forIdentifier: .stepCount) else { return }
        let startDate = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)

        let query = HKStatisticsQuery(quantityType: sampleType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
            DispatchQueue.main.async {
                self.steps = result?.sumQuantity()?.doubleValue(for: HKUnit.count()) ?? 0
            }
        }
        healthStore.execute(query)
    }

    func fetchActiveEnergy() {
        guard let sampleType = HKSampleType.quantityType(forIdentifier: .activeEnergyBurned) else { return }
        let startDate = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)

        let query = HKStatisticsQuery(quantityType: sampleType, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, result, _ in
            DispatchQueue.main.async {
                self.activeEnergy = result?.sumQuantity()?.doubleValue(for: HKUnit.kilocalorie()) ?? 0
            }
        }
        healthStore.execute(query)
    }

    func addCalories(_ calories: Double) {
        guard let type = HKObjectType.quantityType(forIdentifier: .activeEnergyBurned) else { return }
        let quantity = HKQuantity(unit: HKUnit.kilocalorie(), doubleValue: calories)
        let sample = HKQuantitySample(type: type, quantity: quantity, start: Date(), end: Date())

        healthStore.save(sample) { success, error in
            if success {
                self.fetchActiveEnergy()
            }
        }
    }

    func addHeartRate(_ bpm: Double) {
        guard let type = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }
        let quantity = HKQuantity(unit: HKUnit.count().unitDivided(by: HKUnit.minute()), doubleValue: bpm)
        let now = Date()
        let sample = HKQuantitySample(type: type, quantity: quantity, start: now, end: now)

        healthStore.save(sample) { success, error in
            if success {
                self.fetchHeartRate()
            }
        }
    }
}

struct AddCaloriesView: View {
    @ObservedObject var manager: HealthDataManager
    @State private var calorieInput: String = ""

    var body: some View {
        VStack {
            TextField("Add Calories", text: $calorieInput)
            Button("Add") {
                if let value = Double(calorieInput) {
                    manager.addCalories(value)
                    calorieInput = ""
                }
            }
        }
        .padding()
        .navigationTitle("Add Calories")
    }
}

struct AddHeartRateView: View {
    @ObservedObject var manager: HealthDataManager
    @State private var heartRateValue: Double = 70.0

    var body: some View {
        VStack(spacing: 12) {
            Text("Heart Rate: \(Int(heartRateValue)) BPM")
                .focusable(true)
                .digitalCrownRotation(
                    $heartRateValue,
                    from: 40,
                    through: 180,
                    by: 1,
                    sensitivity: .medium,
                    isContinuous: false,
                    isHapticFeedbackEnabled: true
                )

            Button("Add Heart Rate") {
                manager.addHeartRate(heartRateValue)
            }
        }
        .padding()
        .navigationTitle("Add Heart Rate")
    }
}

struct CalorieRingView: View {
    var activeEnergy: Double
    let goal: Double = 2500

    var body: some View {
        VStack {
            ProgressView(value: activeEnergy, total: goal)
                .progressViewStyle(CircularProgressViewStyle(tint: .orange))
                .frame(width: 100, height: 100)

            Text("\(Int(activeEnergy)) / \(Int(goal)) kcal")
                .font(.caption)
        }
        .padding()
    }
}

struct StepsRingView: View {
    var steps: Double
    let goal: Double = 10000

    var body: some View {
        VStack {
            ProgressView(value: steps, total: goal)
                .progressViewStyle(CircularProgressViewStyle(tint: .orange))
                .frame(width: 100, height: 100)

            Text("\(Int(steps)) / \(Int(goal)) steps")
                .font(.caption)
        }
        .padding()
    }
}

struct MetricChartsView: View {
    @ObservedObject var manager: HealthDataManager

    var body: some View {
        VStack(spacing: 16) {
            // Heart Rate Chart
            if !manager.heartRates.isEmpty {
                Text("Heart Rate")
                    .font(.headline)
                Chart(manager.heartRates, id: \.startDate) {
                    LineMark(
                        x: .value("Time", $0.startDate),
                        y: .value("HR", $0.quantity.doubleValue(for: HKUnit.count().unitDivided(by: HKUnit.minute())))
                    )
                    .foregroundStyle(.red)
                }
                .frame(height: 100)
                .animation(.easeInOut, value: manager.heartRates)
            }

            // Steps Chart
            Text("Steps")
                .font(.headline)
            StepsRingView(steps: manager.steps)

            // Calories Chart
            Text("Calories")
                .font(.headline)
            CalorieRingView(activeEnergy: manager.activeEnergy)
        }
        .padding()
    }
}


struct ContentView: View {
    @StateObject private var manager = HealthDataManager()

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                MetricChartsView(manager: manager)

                NavigationLink("Add Calories") {
                    AddCaloriesView(manager: manager)
                }

                NavigationLink("Add Heart Rate") {
                    AddHeartRateView(manager: manager)
                }
            }
            .padding()
        }
        .navigationTitle("Health Dashboard")
    }
}


