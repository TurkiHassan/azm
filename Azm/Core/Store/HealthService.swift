import Foundation
import HealthKit

/// Apple Health, like openGym's Health sync: every finished workout is saved as a strength workout
/// with its energy, every weigh-in as body mass, and steps, active energy and weight are read back.
/// Nothing is sent anywhere else; the person grants each type in Apple's own sheet.
@MainActor
final class HealthService {
    static let shared = HealthService()
    private let store = HKHealthStore()

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    private let steps = HKQuantityType(.stepCount)
    private let energy = HKQuantityType(.activeEnergyBurned)
    private let mass = HKQuantityType(.bodyMass)

    private var shareTypes: Set<HKSampleType> { [HKWorkoutType.workoutType(), energy, mass] }
    private var readTypes: Set<HKObjectType> { [steps, energy, mass, HKWorkoutType.workoutType()] }

    /// Shows Apple's permission sheet. True when the sheet completed (Health never says what was granted for reading).
    func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
            return true
        } catch {
            return false
        }
    }

    /// Saves a finished session as a traditional strength workout with its estimated energy.
    func save(workout w: Workout, kcal: Int, title: String) async {
        guard isAvailable, store.authorizationStatus(for: HKWorkoutType.workoutType()) == .sharingAuthorized,
              let end = w.end else { return }
        let config = HKWorkoutConfiguration()
        config.activityType = .traditionalStrengthTraining
        config.locationType = .indoor
        let builder = HKWorkoutBuilder(healthStore: store, configuration: config, device: .local())
        do {
            try await builder.beginCollection(at: w.start)
            let sample = HKQuantitySample(type: energy, quantity: HKQuantity(unit: .kilocalorie(), doubleValue: Double(kcal)),
                                          start: w.start, end: end)
            try await builder.addSamples([sample])
            try await builder.addMetadata([HKMetadataKeyWorkoutBrandName: "Azm", "AzmRoutine": title])
            try await builder.endCollection(at: end)
            _ = try await builder.finishWorkout()
        } catch {
            // Health refused (permission revoked mid-way): the workout stays in Azm's own log.
        }
    }

    func save(bodyMass kg: Double, at date: Date) async {
        guard isAvailable, store.authorizationStatus(for: mass) == .sharingAuthorized else { return }
        let sample = HKQuantitySample(type: mass, quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg), start: date, end: date)
        try? await store.save(sample)
    }

    /// Steps per day for the last seven days, oldest first.
    func weekSteps() async -> [Int]? {
        await dailySums(steps, unit: .count())?.map { Int($0) }
    }

    /// Active energy per day for the last seven days, oldest first (kcal).
    func weekEnergy() async -> [Int]? {
        await dailySums(energy, unit: .kilocalorie())?.map { Int($0) }
    }

    /// The most recent body-mass sample.
    func latestBodyMass() async -> (kg: Double, date: Date)? {
        guard isAvailable else { return nil }
        let descriptor = HKSampleQueryDescriptor(predicates: [.quantitySample(type: mass)],
                                                 sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)], limit: 1)
        guard let s = try? await descriptor.result(for: store).first else { return nil }
        return (s.quantity.doubleValue(for: .gramUnit(with: .kilo)), s.endDate)
    }

    private func dailySums(_ type: HKQuantityType, unit: HKUnit) async -> [Double]? {
        guard isAvailable else { return nil }
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        guard let start = cal.date(byAdding: .day, value: -6, to: today) else { return nil }
        let predicate = HKSamplePredicate.quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: start, end: .now))
        let query = HKStatisticsCollectionQueryDescriptor(predicate: predicate, options: .cumulativeSum,
                                                          anchorDate: today, intervalComponents: DateComponents(day: 1))
        guard let collection = try? await query.result(for: store) else { return nil }
        var out: [Double] = []
        collection.enumerateStatistics(from: start, to: .now) { stats, _ in
            out.append(stats.sumQuantity()?.doubleValue(for: unit) ?? 0)
        }
        return out.count == 7 ? out : nil
    }
}
