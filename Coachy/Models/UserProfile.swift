import Foundation
import SwiftData

@Model
final class UserProfile {
    var id: UUID
    var createdAt: Date
    var updatedAt: Date
    
    // MARK: - Basics
    var name: String
    var birthYear: Int
    var heightCm: Int
    var weightKg: Double
    
    // MARK: - Goals
    var primaryGoal: Goal
    var secondaryGoals: [Goal]
    var targetDaysPerWeek: Int
    
    // MARK: - Equipment
    var availableEquipment: [Equipment]
    var hasGymAccess: Bool
    var hasPoolAccess: Bool
    var hasOutdoorAccess: Bool
    
    // MARK: - Constraints
    var timePerSessionMin: Int
    var preferredTime: PreferredTime
    var injuries: [Injury]
    
    // MARK: - Preferences
    var language: String
    var coachTone: CoachTone
    var detailLevel: DetailLevel
    
    // MARK: - Health Integration
    var appleHealthEnabled: Bool
    var enabledHealthDataTypes: [HealthDataType]
    
    init(
        name: String = "",
        birthYear: Int = 2000,
        heightCm: Int = 175,
        weightKg: Double = 70.0
    ) {
        self.id = UUID()
        self.createdAt = Date()
        self.updatedAt = Date()
        self.name = name
        self.birthYear = birthYear
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.primaryGoal = .muscleBuilding
        self.secondaryGoals = []
        self.targetDaysPerWeek = 4
        self.availableEquipment = []
        self.hasGymAccess = false
        self.hasPoolAccess = false
        self.hasOutdoorAccess = true
        self.timePerSessionMin = 45
        self.preferredTime = .flexible
        self.injuries = []
        self.language = "hu"
        self.coachTone = .direct
        self.detailLevel = .concise
        self.appleHealthEnabled = false
        self.enabledHealthDataTypes = []
    }
}

// MARK: - Enums

enum Goal: String, Codable, CaseIterable {
    case muscleBuilding = "muscle_building"
    case endurance = "endurance"
    case health = "health"
    case weightLoss = "weight_loss"
    
    var displayName: String {
        switch self {
        case .muscleBuilding: return "Izomépítés"
        case .endurance: return "Állóképesség"
        case .health: return "Általános egészség"
        case .weightLoss: return "Fogyás"
        }
    }
    
    var icon: String {
        switch self {
        case .muscleBuilding: return "figure.strengthtraining.traditional"
        case .endurance: return "figure.run"
        case .health: return "heart.fill"
        case .weightLoss: return "scalemass"
        }
    }
}

enum Equipment: String, Codable, CaseIterable {
    case pullupBar = "pullup_bar"
    case dumbbellLight = "dumbbell_light"
    case dumbbellHeavy = "dumbbell_heavy"
    case kettlebell = "kettlebell"
    case resistanceBand = "resistance_band"
    case dipStation = "dip_station"
    case bench = "bench"
    
    var displayName: String {
        switch self {
        case .pullupBar: return "Húzódzkodó rúd"
        case .dumbbellLight: return "Könnyű súlyzó"
        case .dumbbellHeavy: return "Nehéz súlyzó"
        case .kettlebell: return "Kettlebell"
        case .resistanceBand: return "Gumiszalag"
        case .dipStation: return "Tolódzkodó állvány"
        case .bench: return "Pad"
        }
    }
    
    var icon: String {
        switch self {
        case .pullupBar: return "figure.climbing"
        case .dumbbellLight, .dumbbellHeavy: return "dumbbell.fill"
        case .kettlebell: return "figure.strengthtraining.functional"
        case .resistanceBand: return "circle.dotted"
        case .dipStation: return "figure.climbing"
        case .bench: return "rectangle.fill"
        }
    }
}

enum PreferredTime: String, Codable, CaseIterable {
    case morning = "morning"
    case afternoon = "afternoon"
    case evening = "evening"
    case flexible = "flexible"
    
    var displayName: String {
        switch self {
        case .morning: return "Reggel"
        case .afternoon: return "Délután"
        case .evening: return "Este"
        case .flexible: return "Rugalmas"
        }
    }
}

enum CoachTone: String, Codable, CaseIterable {
    case direct = "direct"
    case encouraging = "encouraging"
    case strict = "strict"
    
    var displayName: String {
        switch self {
        case .direct: return "Lényegretörő"
        case .encouraging: return "Motiváló"
        case .strict: return "Szigorú"
        }
    }
}

enum DetailLevel: String, Codable, CaseIterable {
    case concise = "concise"
    case detailed = "detailed"
    
    var displayName: String {
        switch self {
        case .concise: return "Rövid"
        case .detailed: return "Részletes"
        }
    }
}

enum HealthDataType: String, Codable, CaseIterable {
    case sleep = "sleep"
    case restingHeartRate = "rhr"
    case hrv = "hrv"
    case steps = "steps"
    case activeEnergy = "active_energy"
    
    var displayName: String {
        switch self {
        case .sleep: return "Alvás"
        case .restingHeartRate: return "Nyugalmi pulzus"
        case .hrv: return "HRV"
        case .steps: return "Lépésszám"
        case .activeEnergy: return "Aktív kalória"
        }
    }
}

// MARK: - Injury

struct Injury: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var area: InjuryArea
    var severity: InjurySeverity
    var notes: String
    var activeUntil: Date?
    
    var isActive: Bool {
        guard let until = activeUntil else { return true }
        return until > Date()
    }
}

enum InjuryArea: String, Codable, CaseIterable {
    case kneeRight = "knee_right"
    case kneeLeft = "knee_left"
    case shoulderRight = "shoulder_right"
    case shoulderLeft = "shoulder_left"
    case lowerBack = "lower_back"
    case wristRight = "wrist_right"
    case wristLeft = "wrist_left"
    case ankleRight = "ankle_right"
    case ankleLeft = "ankle_left"
    case other = "other"
    
    var displayName: String {
        switch self {
        case .kneeRight: return "Jobb térd"
        case .kneeLeft: return "Bal térd"
        case .shoulderRight: return "Jobb váll"
        case .shoulderLeft: return "Bal váll"
        case .lowerBack: return "Derék"
        case .wristRight: return "Jobb csukló"
        case .wristLeft: return "Bal csukló"
        case .ankleRight: return "Jobb boka"
        case .ankleLeft: return "Bal boka"
        case .other: return "Egyéb"
        }
    }
}

enum InjurySeverity: String, Codable, CaseIterable {
    case mild = "mild"
    case moderate = "moderate"
    case severe = "severe"
    
    var displayName: String {
        switch self {
        case .mild: return "Enyhe"
        case .moderate: return "Közepes"
        case .severe: return "Súlyos"
        }
    }
    
    var color: String {
        switch self {
        case .mild: return "yellow"
        case .moderate: return "orange"
        case .severe: return "red"
        }
    }
}
