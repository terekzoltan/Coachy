import Foundation
import SwiftData

@Model
final class SessionLog {
    var id: UUID
    var date: Date
    var startTime: Date
    var endTime: Date?
    
    // MARK: - Session Info
    var sessionType: SessionType
    var category: SessionCategory
    
    // MARK: - Exercises
    var exercises: [ExerciseLog]
    var cardioLog: CardioLog?
    
    // MARK: - Metrics
    var overallRpe: Int  // 1-10
    var painLevel: Int   // 0-10
    var painLocation: InjuryArea?
    var mood: Mood
    var notes: String
    
    // MARK: - Computed
    var totalSets: Int {
        exercises.reduce(0) { $0 + $1.sets.count }
    }
    
    var totalReps: Int {
        exercises.reduce(0) { $0 + $1.sets.reduce(0) { $0 + $1.reps } }
    }
    
    var durationMinutes: Int {
        guard let end = endTime else { return 0 }
        return Int(end.timeIntervalSince(startTime) / 60)
    }
    
    init(sessionType: SessionType = .strength, category: SessionCategory = .fullBody) {
        self.id = UUID()
        self.date = Date()
        self.startTime = Date()
        self.sessionType = sessionType
        self.category = category
        self.exercises = []
        self.overallRpe = 5
        self.painLevel = 0
        self.mood = .neutral
        self.notes = ""
    }
}

// MARK: - Enums

enum SessionType: String, Codable, CaseIterable {
    case strength = "strength"
    case cardio = "cardio"
    case mixed = "mixed"
    case mobility = "mobility"
    case activeRecovery = "active_recovery"
    
    var displayName: String {
        switch self {
        case .strength: return "Erő"
        case .cardio: return "Kardió"
        case .mixed: return "Vegyes"
        case .mobility: return "Mobilitás"
        case .activeRecovery: return "Aktív pihenés"
        }
    }
    
    var icon: String {
        switch self {
        case .strength: return "dumbbell.fill"
        case .cardio: return "heart.fill"
        case .mixed: return "figure.mixed.cardio"
        case .mobility: return "figure.flexibility"
        case .activeRecovery: return "leaf.fill"
        }
    }
}

enum SessionCategory: String, Codable, CaseIterable {
    case upperPush = "upper_push"
    case upperPull = "upper_pull"
    case lower = "lower"
    case fullBody = "full_body"
    case core = "core"
    case run = "run"
    case swim = "swim"
    case bike = "bike"
    case stretch = "stretch"
    
    var displayName: String {
        switch self {
        case .upperPush: return "Felső (nyomó)"
        case .upperPull: return "Felső (húzó)"
        case .lower: return "Alsó test"
        case .fullBody: return "Teljes test"
        case .core: return "Core"
        case .run: return "Futás"
        case .swim: return "Úszás"
        case .bike: return "Kerékpár"
        case .stretch: return "Nyújtás"
        }
    }
}

enum Mood: String, Codable, CaseIterable {
    case great = "great"
    case good = "good"
    case neutral = "neutral"
    case tired = "tired"
    case bad = "bad"
    
    var displayName: String {
        switch self {
        case .great: return "Kiváló"
        case .good: return "Jó"
        case .neutral: return "Semleges"
        case .tired: return "Fáradt"
        case .bad: return "Rossz"
        }
    }
    
    var emoji: String {
        switch self {
        case .great: return "😄"
        case .good: return "🙂"
        case .neutral: return "😐"
        case .tired: return "😴"
        case .bad: return "😞"
        }
    }
}

// MARK: - Exercise Log

struct ExerciseLog: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var sets: [SetLog]
    
    var totalVolume: Double {
        sets.reduce(0) { $0 + (Double($1.reps) * ($1.weight ?? 0)) }
    }
}

struct SetLog: Codable, Identifiable {
    var id: UUID = UUID()
    var reps: Int
    var weight: Double?        // kg, nil for bodyweight
    var rpe: Int?              // 1-10
    var resistance: String?    // For bands: "light", "medium", "heavy"
    var isCompleted: Bool = false
}

// MARK: - Cardio Log

struct CardioLog: Codable {
    var type: CardioType
    var durationMinutes: Int
    var distanceKm: Double?
    var avgHeartRate: Int?
    var notes: String?
}

enum CardioType: String, Codable, CaseIterable {
    case run = "run"
    case swim = "swim"
    case bike = "bike"
    case walk = "walk"
    case hiit = "hiit"
    case rowing = "rowing"
    
    var displayName: String {
        switch self {
        case .run: return "Futás"
        case .swim: return "Úszás"
        case .bike: return "Kerékpár"
        case .walk: return "Séta"
        case .hiit: return "HIIT"
        case .rowing: return "Evezés"
        }
    }
}
