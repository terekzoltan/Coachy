import Foundation
import HealthKit

@MainActor
class HealthKitManager: ObservableObject {
    let healthStore = HKHealthStore()
    
    @Published var isAuthorized: Bool = UserDefaults.standard.bool(forKey: "HealthKitAuthorized") {
        didSet {
            UserDefaults.standard.set(isAuthorized, forKey: "HealthKitAuthorized")
        }
    }
    @Published var authorizationStatus: HKAuthorizationStatus = .notDetermined
    @Published var lastError: String?
    
    // MARK: - Data Types
    private let typesToRead: Set<HKObjectType> = [
        HKQuantityType(.restingHeartRate),
        HKQuantityType(.heartRateVariabilitySDNN),
        HKQuantityType(.stepCount),
        HKQuantityType(.activeEnergyBurned),
        HKCategoryType(.sleepAnalysis)
    ]
    
    // MARK: - Availability
    var isHealthDataAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }
    
    // MARK: - Authorization
    func requestAuthorization() async -> Bool {
        guard isHealthDataAvailable else {
            lastError = "HealthKit nem elérhető ezen az eszközön"
            return false
        }
        
        do {
            try await healthStore.requestAuthorization(toShare: [], read: typesToRead)
            isAuthorized = true
            return true
        } catch {
            lastError = "Engedélyezés sikertelen: \(error.localizedDescription)"
            return false
        }
    }
    
    // MARK: - Resting Heart Rate
    func getRestingHeartRate(for date: Date = Date()) async -> Double? {
        let type = HKQuantityType(.restingHeartRate)
        let predicate = HKQuery.predicateForSamples(
            withStart: Calendar.current.startOfDay(for: date),
            end: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: date))
        )
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
            ) { _, samples, error in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                let value = sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }
    
    // MARK: - HRV
    func getHRV(for date: Date = Date()) async -> Double? {
        let type = HKQuantityType(.heartRateVariabilitySDNN)
        let predicate = HKQuery.predicateForSamples(
            withStart: Calendar.current.startOfDay(for: date),
            end: Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: date))
        )
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: 1,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
            ) { _, samples, error in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                let value = sample.quantity.doubleValue(for: .secondUnit(with: .milli))
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }
    
    // MARK: - Steps
    func getSteps(for date: Date = Date()) async -> Int? {
        let type = HKQuantityType(.stepCount)
        let startOfDay = Calendar.current.startOfDay(for: date)
        let endOfDay = Calendar.current.date(byAdding: .day, value: 1, to: startOfDay)!
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: endOfDay)
        
        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, result, error in
                guard let sum = result?.sumQuantity() else {
                    continuation.resume(returning: nil)
                    return
                }
                let steps = Int(sum.doubleValue(for: .count()))
                continuation.resume(returning: steps)
            }
            healthStore.execute(query)
        }
    }
    
    // MARK: - Sleep
    func getSleepAnalysis(for date: Date = Date()) async -> SleepData? {
        let type = HKCategoryType(.sleepAnalysis)
        
        // Get sleep from the night before (6pm previous day to 12pm today)
        let calendar = Calendar.current
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: date)!
        let previousEvening = calendar.date(byAdding: .hour, value: -18, to: noon)!
        
        let predicate = HKQuery.predicateForSamples(withStart: previousEvening, end: noon)
        
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
            ) { _, samples, error in
                guard let samples = samples as? [HKCategorySample], !samples.isEmpty else {
                    continuation.resume(returning: nil)
                    return
                }
                
                var totalSleep: TimeInterval = 0
                var inBed: TimeInterval = 0
                var deepSleep: TimeInterval = 0
                var remSleep: TimeInterval = 0
                
                for sample in samples {
                    let duration = sample.endDate.timeIntervalSince(sample.startDate)
                    
                    switch sample.value {
                    case HKCategoryValueSleepAnalysis.inBed.rawValue:
                        inBed += duration
                    case HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                         HKCategoryValueSleepAnalysis.asleepCore.rawValue:
                        totalSleep += duration
                    case HKCategoryValueSleepAnalysis.asleepDeep.rawValue:
                        deepSleep += duration
                        totalSleep += duration
                    case HKCategoryValueSleepAnalysis.asleepREM.rawValue:
                        remSleep += duration
                        totalSleep += duration
                    default:
                        break
                    }
                }
                
                let sleepData = SleepData(
                    totalMinutes: Int(totalSleep / 60),
                    inBedMinutes: Int(inBed / 60),
                    deepSleepMinutes: Int(deepSleep / 60),
                    remMinutes: Int(remSleep / 60)
                )
                continuation.resume(returning: sleepData)
            }
            healthStore.execute(query)
        }
    }
    
    // MARK: - 7-Day Averages
    func getRestingHeartRateAverage(days: Int = 7) async -> Double? {
        var values: [Double] = []
        
        for dayOffset in 0..<days {
            if let date = Calendar.current.date(byAdding: .day, value: -dayOffset, to: Date()),
               let rhr = await getRestingHeartRate(for: date) {
                values.append(rhr)
            }
        }
        
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }
    
    // MARK: - Full Health Snapshot
    func getHealthSnapshot(for date: Date = Date()) async -> HealthMetricsSnapshot {
        async let rhr = getRestingHeartRate(for: date)
        async let hrv = getHRV(for: date)
        async let steps = getSteps(for: date)
        async let sleep = getSleepAnalysis(for: date)
        async let rhrAvg = getRestingHeartRateAverage(days: 7)
        
        var snapshot = HealthMetricsSnapshot(date: date)
        snapshot.restingHr = await rhr
        snapshot.hrvSdnn = await hrv
        snapshot.steps = await steps
        snapshot.rhrAvg7d = await rhrAvg
        
        if let sleepData = await sleep {
            snapshot.sleepMinutes = sleepData.totalMinutes
            snapshot.sleepScore = sleepData.calculateScore()
        }
        
        // Determine trends
        if let current = snapshot.restingHr, let avg = snapshot.rhrAvg7d {
            let diff = current - avg
            if diff > 3 {
                snapshot.restingHrTrend = .rising
            } else if diff < -3 {
                snapshot.restingHrTrend = .falling
            } else {
                snapshot.restingHrTrend = .stable
            }
        }
        
        return snapshot
    }
}

// MARK: - Sleep Data

struct SleepData {
    var totalMinutes: Int
    var inBedMinutes: Int
    var deepSleepMinutes: Int
    var remMinutes: Int
    
    var totalHours: Double {
        Double(totalMinutes) / 60.0
    }
    
    var efficiency: Double {
        guard inBedMinutes > 0 else { return 0 }
        return Double(totalMinutes) / Double(inBedMinutes)
    }
    
    func calculateScore() -> Int {
        var score = 50
        
        // Duration component (max 30 points)
        if totalMinutes >= 420 && totalMinutes <= 540 {  // 7-9 hours optimal
            score += 30
        } else if totalMinutes >= 360 && totalMinutes < 420 {  // 6-7 hours
            score += 20
        } else if totalMinutes >= 300 && totalMinutes < 360 {  // 5-6 hours
            score += 10
        }
        
        // Deep sleep component (max 10 points)
        let deepRatio = Double(deepSleepMinutes) / Double(max(totalMinutes, 1))
        if deepRatio >= 0.15 {
            score += 10
        } else if deepRatio >= 0.10 {
            score += 5
        }
        
        // REM component (max 10 points)
        let remRatio = Double(remMinutes) / Double(max(totalMinutes, 1))
        if remRatio >= 0.20 {
            score += 10
        } else if remRatio >= 0.15 {
            score += 5
        }
        
        return min(100, score)
    }
}
