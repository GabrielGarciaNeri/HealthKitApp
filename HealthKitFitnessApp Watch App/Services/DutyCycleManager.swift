import CoreMotion

class DutyCycleSensorManager {
    private let motionManager = CMMotionManager()
    private var dutyCycleTimer: Timer?
    private var isCollecting = false
    
    // Start duty cycling
    func startDutyCycle(interval: TimeInterval = 10.0, activeDuration: TimeInterval = 3.0) {
        dutyCycleTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            self.startSensorCollection()
            DispatchQueue.main.asyncAfter(deadline: .now() + activeDuration) {
                self.stopSensorCollection()
            }
        }
    }

    private func startSensorCollection() {
        guard !isCollecting else { return }
        isCollecting = true
        motionManager.accelerometerUpdateInterval = 0.5
        motionManager.startAccelerometerUpdates(to: .main) { data, error in
            if let accel = data {
                print("Accel: \(accel.acceleration)")
            }
        }
        print("Sensor ON")
    }

    private func stopSensorCollection() {
        guard isCollecting else { return }
        motionManager.stopAccelerometerUpdates()
        isCollecting = false
        print("Sensor OFF")
    }

    func stopDutyCycle() {
        dutyCycleTimer?.invalidate()
        stopSensorCollection()
    }
}
