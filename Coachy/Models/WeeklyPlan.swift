import Foundation
import SwiftData

@Model
final class WeeklyPlan {
    var id: UUID
    var weekStart: Date
    var generatedAt: Date
    
    // MARK: - Plan Info
    var weekNumber: Int      // Weeks since training start
    var phase: TrainingPhase
    var phaseReason: String?
    
    // MARK: - Days
    var days: [PlannedDay]
    
    // MARK: - Weekly Targets
    var targetSets: Int
    var strengthDays: Int
    var cardioDays: Int
    var restDays: Int
    
    // MARK: - Adaptations Log
    var adaptations: [Adaptation]
    
    init(weekStart: Date = Date()) {
        self.id = UUID()
        self.weekStart = Calendar.current.startOfWeek(for: weekStart)
        self.generatedAt = Date()
        self.weekNumber = 1
        self.phase = .base
        self.days = []
        self.targetSets = 30
        self.strengthDays = 3
        self.cardioDays = 1
        self.restDays = 3
        self.adaptations = []
    }
    
    // MARK: - Helpers
    func getDay(for date: Date) -> PlannedDay? {
        days.first { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }
    
    var completedDays: Int {
        days.filter { $0.isCompleted }.count
    }
    
    var completionRate: Double {
        let activeDays = days.filter { $0.dayType != .rest }
        guard !activeDays.isEmpty else { return 1.0 }
        return Double(activeDays.filter { $0.isCompleted }.count) / Double(activeDays.count)
    }
}

// MARK: - Training Phase

enum TrainingPhase: String, Codable, CaseIterable {
    case base = "base"
    case build = "build"
    case peak = "peak"
    case deload = "deload"
    
    var displayName: String {
        switch self {
        case .base: return "Alap"
        case .build: return "Építő"
        case .peak: return "Csúcs"
        case .deload: return "Deload"
        }
    }
    
    var volumeMultiplier: Double {
        switch self {
        case .base: return 0.8
        case .build: return 1.0
        case .peak: return 1.1
        case .deload: return 0.5
        }
    }
    
    var color: String {
        switch self {
        case .base: return "blue"
        case .build: return "green"
        case .peak: return "orange"
        case .deload: return "purple"
        }
    }
}

// MARK: - Planned Day

struct PlannedDay: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var dayType: DayType
    var plannedSession: PlannedSession?
    var isCompleted: Bool = false
    var actualSessionId: UUID?  // Link to SessionLog if completed
    
    var dayOfWeek: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "hu_HU")
        formatter.dateFormat = "EEEE"
        return formatter.string(from: date).capitalized
    }
    
    var shortDayOfWeek: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "hu_HU")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date).capitalized
    }
}

enum DayType: String, Codable, CaseIterable {
    case training = "training"
    case activeRecovery = "active_recovery"
    case rest = "rest"
    case easyCardio = "easy_cardio"
    
    var displayName: String {
        switch self {
        case .training: return "Edzés"
        case .activeRecovery: return "Aktív pihenés"
        case .rest: return "Pihenő"
        case .easyCardio: return "Könnyű kardió"
        }
    }
    
    var icon: String {
        switch self {
        case .training: return "figure.strengthtraining.traditional"
        case .activeRecovery: return "figure.flexibility"
        case .rest: return "bed.double.fill"
        case .easyCardio: return "figure.walk"
        }
    }
}

// MARK: - Planned Session

struct PlannedSession: Codable {
    var type: SessionType
    var category: SessionCategory
    var focus: [String]
    var durationMin: Int
    var intensity: Intensity
    var volumeMultiplier: Double
    var exercises: [PlannedExercise]
    var notes: String?
}

enum Intensity: String, Codable, CaseIterable {
    case low = "low"
    case moderate = "moderate"
    case high = "high"
    
    var displayName: String {
        switch self {
        case .low: return "Alacsony"
        case .moderate: return "Közepes"
        case .high: return "Magas"
        }
    }
    
    var color: String {
        switch self {
        case .low: return "green"
        case .moderate: return "yellow"
        case .high: return "red"
        }
    }
}

// MARK: - Planned Exercise

struct PlannedExercise: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var targetSets: Int
    var targetReps: String  // e.g., "8-10" or "30s"
    var notes: String?
}

// MARK: - Adaptation

struct Adaptation: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var type: AdaptationType
    var description: String
    var originalPlan: String
    var newPlan: String
}

enum AdaptationType: String, Codable {
    case reschedule = "reschedule"
    case intensityReduction = "intensity_reduction"
    case volumeReduction = "volume_reduction"
    case exerciseSwap = "exercise_swap"
    case skip = "skip"
    
    var displayName: String {
        switch self {
        case .reschedule: return "Átütemezés"
        case .intensityReduction: return "Intenzitás csökkentés"
        case .volumeReduction: return "Volumen csökkentés"
        case .exerciseSwap: return "Gyakorlat csere"
        case .skip: return "Kihagyás"
        }
    }
}

// MARK: - Calendar Extension

extension Calendar {
    func startOfWeek(for date: Date) -> Date {
        var calendar = self
        calendar.firstWeekday = 2  // Monday
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return calendar.date(from: components) ?? date
    }
}
