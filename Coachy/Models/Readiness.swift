import Foundation
import SwiftData

@Model
final class ReadinessEntry {
    var id: UUID
    var date: Date
    
    // MARK: - Subjective Input
    var sleepQuality: Int    // 1-5
    var sleepHours: Double
    var energyLevel: Int     // 1-5
    var muscleSoreness: Int  // 1-5 (5 = very sore)
    var stressLevel: Int     // 1-5
    var motivation: Int      // 1-5
    
    // MARK: - Calculated
    var readinessScore: Int  // 0-100
    var recommendation: SessionRecommendation
    var reasoning: String
    
    // MARK: - Context Factors
    var contextFactors: [ContextFactor]
    
    // MARK: - Health Metrics (optional, from HealthKit)
    var healthMetrics: HealthMetricsSnapshot?
    
    init() {
        self.id = UUID()
        self.date = Date()
        self.sleepQuality = 3
        self.sleepHours = 7.0
        self.energyLevel = 3
        self.muscleSoreness = 2
        self.stressLevel = 2
        self.motivation = 3
        self.readinessScore = 70
        self.recommendation = .fullSession
        self.reasoning = ""
        self.contextFactors = []
    }
    
    // MARK: - Compute Readiness
    func calculateReadiness() -> Int {
        // Base score from subjective metrics (weighted average)
        let sleepScore = Double(sleepQuality) * 20  // 20-100
        let energyScore = Double(energyLevel) * 20
        let sorenessScore = Double(6 - muscleSoreness) * 20  // Inverted: less sore = higher
        let stressScore = Double(6 - stressLevel) * 20       // Inverted: less stress = higher
        let motivationScore = Double(motivation) * 20
        
        var baseScore = (sleepScore * 0.25 + energyScore * 0.25 + 
                         sorenessScore * 0.20 + stressScore * 0.15 + 
                         motivationScore * 0.15)
        
        // Apply context factors
        for factor in contextFactors {
            baseScore += Double(factor.impact)
        }
        
        // Apply health metrics modifiers if available
        if let metrics = healthMetrics {
            baseScore += Double(metrics.readinessModifier)
        }
        
        return max(0, min(100, Int(baseScore)))
    }
}

// MARK: - Session Recommendation

enum SessionRecommendation: String, Codable {
    case fullSession = "full_session"
    case lightSession = "light_session"
    case activeRecovery = "active_recovery"
    case rest = "rest"
    
    var displayName: String {
        switch self {
        case .fullSession: return "Teljes edzés"
        case .lightSession: return "Könnyű edzés"
        case .activeRecovery: return "Aktív pihenés"
        case .rest: return "Pihenőnap"
        }
    }
    
    var icon: String {
        switch self {
        case .fullSession: return "flame.fill"
        case .lightSession: return "flame"
        case .activeRecovery: return "leaf.fill"
        case .rest: return "bed.double.fill"
        }
    }
    
    var color: String {
        switch self {
        case .fullSession: return "green"
        case .lightSession: return "yellow"
        case .activeRecovery: return "blue"
        case .rest: return "gray"
        }
    }
    
    static func from(score: Int) -> SessionRecommendation {
        switch score {
        case 0..<40: return .rest
        case 40..<55: return .activeRecovery
        case 55..<70: return .lightSession
        default: return .fullSession
        }
    }
}

// MARK: - Context Factor

struct ContextFactor: Codable, Identifiable {
    var id: UUID = UUID()
    var factor: String      // e.g., "post_ski_week_1"
    var impact: Int         // -20 to +10
    var description: String
}

// MARK: - Health Metrics Snapshot

struct HealthMetricsSnapshot: Codable {
    var date: Date
    
    // Sleep
    var sleepMinutes: Int?
    var sleepScore: Int?  // 0-100
    
    // Heart
    var restingHr: Double?
    var restingHrTrend: Trend?
    var hrvSdnn: Double?
    var hrvTrend: Trend?
    
    // Activity
    var steps: Int?
    var activeCalories: Int?
    
    // 7-day aggregates
    var sleepAvg7d: Int?
    var rhrAvg7d: Double?
    var stepsAvg7d: Int?
    
    // Computed modifier for readiness
    var readinessModifier: Int {
        var modifier = 0
        
        // RHR check
        if let rhr = restingHr, let avg = rhrAvg7d {
            let diff = rhr - avg
            if diff > 5 {
                modifier -= 15  // Elevated RHR = stress/fatigue
            } else if diff < -3 {
                modifier += 5   // Below baseline = good recovery
            }
        }
        
        // Sleep check
        if let sleep = sleepMinutes {
            if sleep < 360 {      // < 6 hours
                modifier -= 15
            } else if sleep > 480, let score = sleepScore, score > 80 {
                modifier += 10
            }
        }
        
        // HRV check
        if let hrv = hrvSdnn, let trend = hrvTrend {
            if trend == .falling {
                modifier -= 10
            }
        }
        
        return modifier
    }
}

enum Trend: String, Codable {
    case rising = "rising"
    case stable = "stable"
    case falling = "falling"
    
    var icon: String {
        switch self {
        case .rising: return "arrow.up.right"
        case .stable: return "arrow.right"
        case .falling: return "arrow.down.right"
        }
    }
}
