import Foundation
import SwiftData

/// Hybrid workout engine: deterministic rules + LLM creativity
@MainActor
class WorkoutEngine: ObservableObject {
    private let llmService: LLMService
    private let modelContext: ModelContext
    
    @Published var isGenerating = false
    @Published var lastError: String?
    
    init(llmService: LLMService, modelContext: ModelContext) {
        self.llmService = llmService
        self.modelContext = modelContext
    }
    
    // MARK: - Generate Today's Plan
    
    func generateTodayPlan(
        profile: UserProfile,
        readiness: ReadinessEntry,
        weeklyPlan: WeeklyPlan? = nil,
        healthMetrics: HealthMetricsSnapshot? = nil
    ) async -> TodayPlanResult {
        isGenerating = true
        defer { isGenerating = false }
        
        // 1. Get recent sessions
        let recentSessions = getRecentSessions(userId: profile.id, days: 7)
        
        // 2. Calculate effective readiness with health metrics
        var effectiveReadiness = readiness.readinessScore
        
        if let health = healthMetrics {
            let modifier = health.readinessModifier
            effectiveReadiness = max(0, min(100, effectiveReadiness + modifier))
        }
        
        // Apply context factors
        for factor in readiness.contextFactors {
            effectiveReadiness += factor.impact
        }
        effectiveReadiness = max(0, min(100, effectiveReadiness))
        
        // 3. Determine session type from rules
        let recommendation = SessionRecommendation.from(score: effectiveReadiness)
        
        if recommendation == .rest {
            return .rest(reason: readiness.reasoning)
        }
        
        // 4. Check injury constraints
        let activeInjuries = profile.injuries.filter { $0.isActive }
        let severeInjuries = activeInjuries.filter { $0.severity == .severe }
        
        if !severeInjuries.isEmpty {
            return .rest(reason: "Súlyos sérülés aktív: \(severeInjuries.first!.area.displayName). Pihenj és konzultálj szakemberrel.")
        }
        
        // 5. Check overtraining risk
        let highRPECount = recentSessions.prefix(3).filter { $0.overallRpe >= 8 }.count
        if highRPECount >= 3 {
            return .rest(reason: "3+ egymást követő magas intenzitású edzés. Szükséges a regeneráció.")
        }
        
        // 6. Get planned session from weekly plan
        var plannedSession: PlannedSession?
        var category: SessionCategory = .fullBody
        
        if let plan = weeklyPlan,
           let todayPlan = plan.getDay(for: Date()) {
            plannedSession = todayPlan.plannedSession
            category = todayPlan.plannedSession?.category ?? .fullBody
        } else {
            // Determine category from recent sessions (avoid same muscle group)
            category = determineNextCategory(recentSessions: recentSessions, profile: profile)
        }
        
        // 7. Adjust intensity based on readiness
        var targetIntensity: Intensity
        var volumeMultiplier: Double
        
        switch recommendation {
        case .fullSession:
            targetIntensity = .moderate
            volumeMultiplier = 1.0
        case .lightSession:
            targetIntensity = .low
            volumeMultiplier = 0.6
        case .activeRecovery:
            // Override to mobility/stretching
            return await generateRecoverySession(profile: profile, duration: 20)
        case .rest:
            return .rest(reason: "Alacsony readiness.")
        }
        
        // 8. If we have a planned session, adjust it
        if var session = plannedSession {
            session.intensity = targetIntensity
            session.volumeMultiplier = volumeMultiplier
            
            // Filter exercises based on injuries
            session.exercises = filterExercisesForInjuries(
                exercises: session.exercises,
                injuries: activeInjuries
            )
            
            return .ready(session: session, recommendation: recommendation)
        }
        
        // 9. Generate new session via LLM
        guard let generatedSession = await llmService.generateWorkoutPlan(
            profile: profile,
            readiness: readiness,
            recentSessions: Array(recentSessions.prefix(5)),
            healthMetrics: healthMetrics
        ) else {
            lastError = "LLM generation failed"
            return .rest(reason: "Nem sikerült tervet generálni. Próbáld újra később.")
        }
        
        // 10. Validate and enforce volume limits
        let validatedSession = enforceVolumeLimits(
            session: generatedSession,
            recentSessions: recentSessions,
            profile: profile
        )
        
        return .ready(session: validatedSession, recommendation: recommendation)
    }
    
    // MARK: - Generate Weekly Plan
    
    func generateWeeklyPlan(
        profile: UserProfile,
        weekStart: Date = Date(),
        phase: TrainingPhase = .base
    ) async -> WeeklyPlan {
        let plan = WeeklyPlan(weekStart: weekStart)
        plan.phase = phase
        plan.weekNumber = calculateWeekNumber(userId: profile.id, weekStart: weekStart)
        
        // Determine phase reason
        let activeInjuries = profile.injuries.filter { $0.isActive }
        if !activeInjuries.isEmpty {
            plan.phase = .deload
            plan.phaseReason = "Sérülés regeneráció: \(activeInjuries.first!.area.displayName)"
        }
        
        // Generate days based on target days per week
        let calendar = Calendar.current
        var days: [PlannedDay] = []
        
        let targetDays = profile.targetDaysPerWeek
        let pattern = generateWeekPattern(targetDays: targetDays, phase: plan.phase)
        
        for dayOffset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: weekStart) else { continue }
            
            let dayType = pattern[dayOffset]
            var plannedSession: PlannedSession?
            
            if dayType == .training {
                // Create basic session template (will be refined daily)
                let category = determineCategory(dayIndex: dayOffset, pattern: pattern)
                plannedSession = PlannedSession(
                    type: .strength,
                    category: category,
                    focus: categoryFocus(category),
                    durationMin: profile.timePerSessionMin,
                    intensity: .moderate,
                    volumeMultiplier: plan.phase.volumeMultiplier,
                    exercises: [],
                    notes: nil
                )
            }
            
            let day = PlannedDay(
                date: date,
                dayType: dayType,
                plannedSession: plannedSession
            )
            days.append(day)
        }
        
        plan.days = days
        plan.strengthDays = pattern.filter { $0 == .training }.count
        plan.targetSets = calculateTargetSets(strengthDays: plan.strengthDays, phase: plan.phase)
        
        return plan
    }
    
    // MARK: - Helper: Recent Sessions
    
    private func getRecentSessions(userId: UUID, days: Int) -> [SessionLog] {
        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: Date())!
        let predicate = #Predicate<SessionLog> { session in
            session.date > startDate
        }
        
        let descriptor = FetchDescriptor<SessionLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        
        return (try? modelContext.fetch(descriptor)) ?? []
    }
    
    // MARK: - Helper: Category Selection
    
    private func determineNextCategory(
        recentSessions: [SessionLog],
        profile: UserProfile
    ) -> SessionCategory {
        // Avoid same muscle group as last session
        guard let lastSession = recentSessions.first else {
            return .fullBody
        }
        
        switch lastSession.category {
        case .upperPush:
            return .upperPull
        case .upperPull:
            return .lower
        case .lower:
            return .upperPush
        case .fullBody:
            return .upperPull
        default:
            return .fullBody
        }
    }
    
    private func determineCategory(dayIndex: Int, pattern: [DayType]) -> SessionCategory {
        // Simple 3-day split: Push / Pull / Lower
        let trainingDayIndex = pattern.prefix(dayIndex + 1).filter { $0 == .training }.count - 1
        
        switch trainingDayIndex % 3 {
        case 0: return .upperPush
        case 1: return .upperPull
        case 2: return .lower
        default: return .fullBody
        }
    }
    
    private func categoryFocus(_ category: SessionCategory) -> [String] {
        switch category {
        case .upperPush: return ["Mellkas", "Vállak", "Tricepsz"]
        case .upperPull: return ["Hát", "Bicepsz"]
        case .lower: return ["Láb", "Fenék", "Core"]
        case .fullBody: return ["Teljes test"]
        default: return []
        }
    }
    
    // MARK: - Helper: Week Pattern
    
    private func generateWeekPattern(targetDays: Int, phase: TrainingPhase) -> [DayType] {
        // Monday = 0, Sunday = 6
        var pattern: [DayType] = Array(repeating: .rest, count: 7)
        
        switch targetDays {
        case 3:
            pattern[0] = .training  // Mon
            pattern[2] = .training  // Wed
            pattern[4] = .training  // Fri
            pattern[5] = .activeRecovery  // Sat
        case 4:
            pattern[0] = .training  // Mon
            pattern[2] = .training  // Wed
            pattern[4] = .training  // Fri
            pattern[5] = .training  // Sat
            pattern[6] = .activeRecovery  // Sun
        case 5...:
            pattern[0] = .training  // Mon
            pattern[1] = .training  // Tue
            pattern[3] = .training  // Thu
            pattern[4] = .training  // Fri
            pattern[5] = .training  // Sat
        default:
            pattern[0] = .training
            pattern[3] = .training
        }
        
        if phase == .deload {
            // Reduce frequency by 1
            if let lastTraining = pattern.lastIndex(of: .training) {
                pattern[lastTraining] = .activeRecovery
            }
        }
        
        return pattern
    }
    
    // MARK: - Helper: Volume Limits
    
    private func enforceVolumeLimits(
        session: PlannedSession,
        recentSessions: [SessionLog],
        profile: UserProfile
    ) -> PlannedSession {
        var validated = session
        
        // Calculate last week's volume
        let lastWeekSets = recentSessions.reduce(0) { $0 + $1.totalSets }
        
        // Max 10% increase per week
        let maxSetsThisWeek = Int(Double(lastWeekSets) * 1.1)
        let maxSetsToday = maxSetsThisWeek / profile.targetDaysPerWeek
        
        // Limit exercises if needed
        let currentSets = validated.exercises.reduce(0) { $0 + $1.targetSets }
        if currentSets > maxSetsToday {
            let ratio = Double(maxSetsToday) / Double(currentSets)
            validated.exercises = validated.exercises.map { exercise in
                var ex = exercise
                ex.targetSets = max(1, Int(Double(exercise.targetSets) * ratio))
                return ex
            }
        }
        
        return validated
    }
    
    private func filterExercisesForInjuries(
        exercises: [PlannedExercise],
        injuries: [Injury]
    ) -> [PlannedExercise] {
        // Simple filter: remove exercises with problem areas in name
        // TODO: More sophisticated mapping
        let problemKeywords = injuries.flatMap { injury -> [String] in
            switch injury.area {
            case .kneeRight, .kneeLeft: return ["squat", "lunge", "leg press", "guggolás"]
            case .shoulderRight, .shoulderLeft: return ["overhead", "fölé", "vállból"]
            case .lowerBack: return ["deadlift", "felhúzás"]
            default: return []
            }
        }
        
        return exercises.filter { exercise in
            !problemKeywords.contains { keyword in
                exercise.name.lowercased().contains(keyword.lowercased())
            }
        }
    }
    
    // MARK: - Helper: Recovery Session
    
    private func generateRecoverySession(profile: UserProfile, duration: Int) async -> TodayPlanResult {
        let session = PlannedSession(
            type: .mobility,
            category: .stretch,
            focus: ["Mobilitás", "Regeneráció"],
            durationMin: duration,
            intensity: .low,
            volumeMultiplier: 0.3,
            exercises: [
                PlannedExercise(name: "Hip 90/90", targetSets: 2, targetReps: "30s/oldal"),
                PlannedExercise(name: "Cat-Cow", targetSets: 2, targetReps: "10"),
                PlannedExercise(name: "Thoracic rotation", targetSets: 2, targetReps: "8/oldal"),
                PlannedExercise(name: "Couch stretch", targetSets: 1, targetReps: "60s/láb")
            ],
            notes: "Aktív pihenés: enyhe mozgás, regeneráció."
        )
        
        return .ready(session: session, recommendation: .activeRecovery)
    }
    
    // MARK: - Helper: Week Number
    
    private func calculateWeekNumber(userId: UUID, weekStart: Date) -> Int {
        // Get first ever session for this user
        let predicate = #Predicate<SessionLog> { $0.id == userId }  // Simplified, should check user relationship
        let descriptor = FetchDescriptor<SessionLog>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.date, order: .forward)]
        )
        
        guard let firstSession = try? modelContext.fetch(descriptor).first else {
            return 1
        }
        
        let weeks = Calendar.current.dateComponents([.weekOfYear], from: firstSession.date, to: weekStart).weekOfYear ?? 0
        return max(1, weeks + 1)
    }
    
    private func calculateTargetSets(strengthDays: Int, phase: TrainingPhase) -> Int {
        let baseSets = strengthDays * 10  // 10 sets per day baseline
        return Int(Double(baseSets) * phase.volumeMultiplier)
    }
}

// MARK: - Result Types

enum TodayPlanResult {
    case ready(session: PlannedSession, recommendation: SessionRecommendation)
    case rest(reason: String)
}
