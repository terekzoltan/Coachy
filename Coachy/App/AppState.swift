import SwiftUI

/// App-wide state management
@MainActor
class AppState: ObservableObject {
    @Published var isOnboardingComplete: Bool
    @Published var hasCompletedFirstSession: Bool = false
    @Published var lastSyncDate: Date?
    
    private let onboardingKey = "has_completed_onboarding"
    
    init() {
        self.isOnboardingComplete = UserDefaults.standard.bool(forKey: onboardingKey)
    }
    
    func completeOnboarding() {
        isOnboardingComplete = true
        UserDefaults.standard.set(true, forKey: onboardingKey)
    }
    
    func resetOnboarding() {
        isOnboardingComplete = false
        UserDefaults.standard.set(false, forKey: onboardingKey)
    }
    
    func markFirstSessionComplete() {
        hasCompletedFirstSession = true
    }
    
    func updateLastSync() {
        lastSyncDate = Date()
    }
}
