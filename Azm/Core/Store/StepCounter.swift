import CoreMotion
import Foundation
import Observation

/// Steps (and, from Apple Health, active energy) for the last seven days.
/// Source order: Apple Health when connected, then the phone's motion coprocessor, else an
/// illustrative week that the screens label as a sample.
@MainActor
@Observable
final class StepCounter {
    enum Source { case health, motion, sample, unavailable }

    var days: [Int] = []          // last seven days, oldest first
    var source: Source = .sample
    var activeKcal: Int?          // today's active energy from Health, when connected

    var isSample: Bool { source == .sample }
    var today: Int { days.last ?? 0 }

    private let pedometer = CMPedometer()

    init() {
        days = Self.sample
    }

    /// Reads the last seven days. The first call may ask for Motion permission, so it is made from
    /// Home, after onboarding, never at launch.
    func refresh(useHealth: Bool) {
        if useHealth {
            Task {
                if let week = await HealthService.shared.weekSteps(), week.contains(where: { $0 > 0 }) {
                    days = week
                    source = .health
                    activeKcal = await HealthService.shared.weekEnergy()?.last
                    return
                }
                readMotion()
            }
        } else {
            activeKcal = nil
            readMotion()
        }
    }

    private func readMotion() {
        guard CMPedometer.isStepCountingAvailable(), !QA.flag("-samplesteps") else { return }
        switch CMPedometer.authorizationStatus() {
        case .denied, .restricted:
            days = Array(repeating: 0, count: 7)
            source = .unavailable
            return
        default: break
        }
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        var result = Array(repeating: 0, count: 7)
        var anyFailed = false
        let group = DispatchGroup()
        for i in 0..<7 {
            guard let from = cal.date(byAdding: .day, value: i - 6, to: today) else { continue }
            let to = i == 6 ? Date.now : (cal.date(byAdding: .day, value: 1, to: from) ?? .now)
            group.enter()
            pedometer.queryPedometerData(from: from, to: to) { data, error in
                let steps = data?.numberOfSteps.intValue
                DispatchQueue.main.async {
                    if let steps { result[i] = steps } else if error != nil { anyFailed = true }
                    group.leave()
                }
            }
        }
        group.notify(queue: .main) { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.days = result
                self.source = anyFailed ? .unavailable : .motion
            }
        }
    }

    private static let sample = [7_420, 9_310, 6_880, 10_240, 8_105, 11_030, 8_752]
}
