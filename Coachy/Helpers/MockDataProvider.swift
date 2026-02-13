import Foundation
import SwiftData

/// Mock data generator for testing and previews
struct MockDataProvider {
    
    // MARK: - User Profile
    
    static func createMockProfile() -> UserProfile {
        let profile = UserProfile(
            name: "Zoltán",
            birthYear: 2004,
            heightCm: 173,
            weightKg: 61.0
        )
        
        profile.primaryGoal = .muscleBuilding
        profile.targetDaysPerWeek = 4
        profile.availableEquipment = [.dumbbellLight, .pullupBar, .resistanceBand]
        profile.hasPoolAccess = false
        profile.hasOutdoorAccess = true
        profile.timePerSessionMin = 45
        profile.preferredTime = .evening
        
        // Add a minor injury
        let kneeInjury = Injury(
            area: .kneeRight,
            severity: .mild,
            notes: "Enyhe fájdalom guggoláskor",
            activeUntil: Calendar.current.date(byAdding: .day, value: 7, to: Date())
        )
        profile.injuries = [kneeInjury]
        
        profile.appleHealthEnabled = true
        profile.coachTone = .encouraging
        profile.detailLevel = .detailed
        
        return profile
    }
    
    // MARK: - Readiness Entry
    
    static func createMockReadiness(score: Int = 75) -> ReadinessEntry {
        let entry = ReadinessEntry()
        entry.sleepQuality = 4
        entry.sleepHours = 7.5
        entry.energyLevel = 4
        entry.muscleSoreness = 2
        entry.motivation = 4
        entry.stressLevel = 2
        entry.readinessScore = score
        entry.recommendation = SessionRecommendation.from(score: score)
        
        // Add context
        entry.contextFactors = [
            ContextFactor(factor: "good_sleep", impact: 5, description: "Jó alvás"),
            ContextFactor(factor: "low_stress", impact: 3, description: "Alacsony stressz")
        ]
        
        return entry
    }
    
    // MARK: - Session Log
    
    static func createMockSession() -> SessionLog {
        let log = SessionLog(sessionType: .strength, category: .upperPull)
        log.date = Date()
        log.startTime = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!
        log.endTime = Date()
        
        // Add exercises
        log.exercises = [
            ExerciseLog(
                name: "Húzódzkodás",
                sets: [
                    SetLog(reps: 8, weight: nil, rpe: 7, isCompleted: true),
                    SetLog(reps: 7, weight: nil, rpe: 8, isCompleted: true),
                    SetLog(reps: 6, weight: nil, rpe: 9, isCompleted: true)
                ]
            ),
            ExerciseLog(
                name: "Evezés súlyzóval",
                sets: [
                    SetLog(reps: 10, weight: 12.0, rpe: 6, isCompleted: true),
                    SetLog(reps: 10, weight: 12.0, rpe: 7, isCompleted: true),
                    SetLog(reps: 9, weight: 12.0, rpe: 8, isCompleted: true)
                ]
            ),
            ExerciseLog(
                name: "Face pull",
                sets: [
                    SetLog(reps: 15, weight: nil, rpe: 5, isCompleted: true),
                    SetLog(reps: 15, weight: nil, rpe: 6, isCompleted: true)
                ]
            )
        ]
        
        log.overallRpe = 7
        log.painLevel = 1
        log.mood = .good
        log.notes = "Jó edzés, progresszió van!"
        
        return log
    }
    
    // MARK: - Weekly Plan
    
    static func createMockWeeklyPlan() -> WeeklyPlan {
        let weekStart = Calendar.current.startOfWeek(for: Date())
        let plan = WeeklyPlan(weekStart: weekStart)
        
        plan.phase = .build
        plan.phaseReason = "Izomépítés fázis"
        plan.weekNumber = 4
        plan.strengthDays = 4
        plan.targetSets = 44
        
        // Generate 7 days
        var days: [PlannedDay] = []
        let pattern: [DayType] = [.training, .training, .rest, .training, .training, .activeRecovery, .rest]
        let categories: [SessionCategory] = [.upperPush, .lower, .stretch, .upperPull, .fullBody, .stretch, .stretch]
        
        for dayOffset in 0..<7 {
            guard let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: weekStart) else { continue }
            
            let dayType = pattern[dayOffset]
            var plannedSession: PlannedSession?
            
            if dayType == .training {
                let category = categories[dayOffset]
                plannedSession = PlannedSession(
                    type: .strength,
                    category: category,
                    focus: categoryFocus(category),
                    durationMin: 45,
                    intensity: .moderate,
                    volumeMultiplier: 1.0,
                    exercises: mockExercises(for: category),
                    notes: nil
                )
            }
            
            var day = PlannedDay(
                date: date,
                dayType: dayType,
                plannedSession: plannedSession
            )
            
            // Mark past days as completed
            if date < Date() {
                day.isCompleted = true
            }
            
            days.append(day)
        }
        
        plan.days = days
        
        return plan
    }
    
    private static func categoryFocus(_ category: SessionCategory) -> [String] {
        switch category {
        case .upperPush: return ["Mellkas", "Vállak", "Tricepsz"]
        case .upperPull: return ["Hát", "Bicepsz"]
        case .lower: return ["Láb", "Fenék"]
        case .fullBody: return ["Teljes test"]
        default: return []
        }
    }
    
    private static func mockExercises(for category: SessionCategory) -> [PlannedExercise] {
        switch category {
        case .upperPush:
            return [
                PlannedExercise(name: "Fekvenyomás súlyzóval", targetSets: 3, targetReps: "8-10"),
                PlannedExercise(name: "Vállából nyomás", targetSets: 3, targetReps: "10-12"),
                PlannedExercise(name: "Tricepsz nyújtás", targetSets: 2, targetReps: "12-15")
            ]
        case .upperPull:
            return [
                PlannedExercise(name: "Húzódzkodás", targetSets: 3, targetReps: "6-8"),
                PlannedExercise(name: "Evezés súlyzóval", targetSets: 3, targetReps: "10-12"),
                PlannedExercise(name: "Bicepsz curl", targetSets: 2, targetReps: "12")
            ]
        case .lower:
            return [
                PlannedExercise(name: "Guggolás súlyzóval", targetSets: 3, targetReps: "10-12"),
                PlannedExercise(name: "Romániai felhúzás", targetSets: 3, targetReps: "10"),
                PlannedExercise(name: "Kitörés", targetSets: 2, targetReps: "10/láb")
            ]
        case .fullBody:
            return [
                PlannedExercise(name: "Felállás (burpee)", targetSets: 3, targetReps: "10"),
                PlannedExercise(name: "Fekvőtámasz", targetSets: 3, targetReps: "12-15"),
                PlannedExercise(name: "Plank", targetSets: 2, targetReps: "45s")
            ]
        default:
            return []
        }
    }
    
    // MARK: - Health Metrics
    
    static func createMockHealthSnapshot() -> HealthMetricsSnapshot {
        var snapshot = HealthMetricsSnapshot(date: Date())
        snapshot.restingHr = 58.0
        snapshot.rhrAvg7d = 60.0
        snapshot.restingHrTrend = .falling
        snapshot.hrvSdnn = 45.0
        snapshot.sleepMinutes = 450  // 7.5 hours
        snapshot.sleepScore = 82
        snapshot.steps = 8500
        return snapshot
    }
}
