import CoreMotion
import HealthKit

class EfficientSensorManager {
    private let motionManager = CMMotionManager()
    private let healthStore = HKHealthStore()
    private var timer: Timer?

    // Start collecting motion data with reduced frequency
    func startMotionUpdates() {
        guard motionManager.isAccelerometerAvailable, motionManager.isGyroAvailable else { return }

        motionManager.accelerometerUpdateInterval = 1.0 // 1 update per second
        motionManager.gyroUpdateInterval = 1.0

        motionManager.startAccelerometerUpdates()
        motionManager.startGyroUpdates()

        // Batch processing every 5 seconds
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            if let accelData = self.motionManager.accelerometerData,
               let gyroData = self.motionManager.gyroData {
                self.processSensorData(accel: accelData, gyro: gyroData)
            }
        }
    }

    // Example health data query (e.g., heart rate)
    func fetchHeartRateData() {
        guard let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }

        let now = Date()
        let predicate = HKQuery.predicateForSamples(withStart: now.addingTimeInterval(-60), end: now, options: .strictEndDate)

        let query = HKSampleQuery(sampleType: heartRateType, predicate: predicate, limit: 10, sortDescriptors: nil) { _, results, _ in
            guard let samples = results as? [HKQuantitySample] else { return }
            for sample in samples {
                let bpm = sample.quantity.doubleValue(for: HKUnit(from: "count/min"))
                print("Heart Rate: \(bpm) BPM")
            }
        }

        healthStore.execute(query)
    }

    private func processSensorData(accel: CMAccelerometerData, gyro: CMGyroData) {
        // Efficient processing logic here
        print("Accel: \(accel.acceleration), Gyro: \(gyro.rotationRate)")
    }

    func stopMotionUpdates() {
        motionManager.stopAccelerometerUpdates()
        motionManager.stopGyroUpdates()
        timer?.invalidate()
    }
}
