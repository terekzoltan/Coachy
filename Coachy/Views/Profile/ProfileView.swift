import SwiftUI
import SwiftData

struct ProfileView: View {
    @Query private var profiles: [UserProfile]
    @EnvironmentObject var healthKitManager: HealthKitManager
    
    var profile: UserProfile? { profiles.first }
    
    var body: some View {
        NavigationStack {
            List {
                if let profile {
                    // Basic Info
                    Section("Alapadatok") {
                        LabeledContent("Név", value: profile.name)
                        LabeledContent("Születési év", value: "\(profile.birthYear)")
                        LabeledContent("Magasság", value: "\(profile.heightCm) cm")
                        LabeledContent("Súly", value: String(format: "%.1f kg", profile.weightKg))
                    }
                    
                    // Goals
                    Section("Célok") {
                        LabeledContent("Fő cél", value: profile.primaryGoal.displayName)
                        LabeledContent("Heti napok", value: "\(profile.targetDaysPerWeek)")
                        LabeledContent("Edzés hossza", value: "\(profile.timePerSessionMin) perc")
                    }
                    
                    // Equipment
                    Section("Eszközök") {
                        if profile.availableEquipment.isEmpty {
                            Text("Csak saját testsúly").foregroundColor(.secondary)
                        } else {
                            ForEach(profile.availableEquipment, id: \.self) { eq in
                                Label(eq.displayName, systemImage: eq.icon)
                            }
                        }
                        if profile.hasPoolAccess {
                            Label("Uszoda", systemImage: "figure.pool.swim")
                        }
                        if profile.hasOutdoorAccess {
                            Label("Kültéri edzés", systemImage: "tree.fill")
                        }
                    }
                    
                    // Injuries
                    Section("Sérülések") {
                        if profile.injuries.filter({ $0.isActive }).isEmpty {
                            Label("Nincs aktív sérülés", systemImage: "checkmark.shield.fill")
                                .foregroundColor(.green)
                        } else {
                            ForEach(profile.injuries.filter { $0.isActive }) { injury in
                                HStack {
                                    Circle().fill(severityColor(injury.severity)).frame(width: 8)
                                    Text(injury.area.displayName)
                                    Spacer()
                                    Text(injury.severity.displayName).foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                    
                    // Health
                    Section("Apple Health") {
                        if profile.appleHealthEnabled {
                            Label("Összekötve", systemImage: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Button {
                                Task { await healthKitManager.requestAuthorization() }
                            } label: {
                                Label("Összekötés", systemImage: "heart.circle")
                            }
                        }
                    }
                    
                    // Preferences
                    Section("Beállítások") {
                        LabeledContent("Coach stílus", value: profile.coachTone.displayName)
                        LabeledContent("Részletesség", value: profile.detailLevel.displayName)
                    }
                }
            }
            .navigationTitle("Profil")
        }
    }
    
    func severityColor(_ severity: InjurySeverity) -> Color {
        switch severity { case .mild: .yellow; case .moderate: .orange; case .severe: .red }
    }
}

#Preview {
    ProfileView()
        .environmentObject(HealthKitManager())
        .modelContainer(for: UserProfile.self)
}
