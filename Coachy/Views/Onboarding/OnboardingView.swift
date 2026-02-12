import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.modelContext) private var modelContext
    
    @State private var currentStep = 0
    @State private var profile = OnboardingProfile()
    
    private let totalSteps = 5
    
    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            ProgressView(value: Double(currentStep + 1), total: Double(totalSteps))
                .tint(.orange)
                .padding(.horizontal)
                .padding(.top)
            
            // Content
            TabView(selection: $currentStep) {
                GoalStepView(profile: $profile)
                    .tag(0)
                
                EquipmentStepView(profile: $profile)
                    .tag(1)
                
                ScheduleStepView(profile: $profile)
                    .tag(2)
                
                InjuryStepView(profile: $profile)
                    .tag(3)
                
                HealthKitStepView(profile: $profile)
                    .tag(4)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentStep)
            
            // Navigation buttons
            HStack {
                if currentStep > 0 {
                    Button("Vissza") {
                        withAnimation {
                            currentStep -= 1
                        }
                    }
                    .buttonStyle(.bordered)
                }
                
                Spacer()
                
                Button(currentStep == totalSteps - 1 ? "Kezdés" : "Tovább") {
                    if currentStep == totalSteps - 1 {
                        completeOnboarding()
                    } else {
                        withAnimation {
                            currentStep += 1
                        }
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }
    
    private func completeOnboarding() {
        // Create UserProfile from onboarding data
        let userProfile = UserProfile(
            name: profile.name,
            birthYear: profile.birthYear,
            heightCm: profile.heightCm,
            weightKg: profile.weightKg
        )
        userProfile.primaryGoal = profile.primaryGoal
        userProfile.targetDaysPerWeek = profile.targetDaysPerWeek
        userProfile.availableEquipment = profile.equipment
        userProfile.hasPoolAccess = profile.hasPoolAccess
        userProfile.hasOutdoorAccess = profile.hasOutdoorAccess
        userProfile.timePerSessionMin = profile.sessionDuration
        userProfile.preferredTime = profile.preferredTime
        userProfile.injuries = profile.injuries
        userProfile.appleHealthEnabled = profile.healthKitEnabled
        
        modelContext.insert(userProfile)
        appState.completeOnboarding()
    }
}

// MARK: - Onboarding Profile (transient)

struct OnboardingProfile {
    var name: String = ""
    var birthYear: Int = 2000
    var heightCm: Int = 175
    var weightKg: Double = 70.0
    var primaryGoal: Goal = .muscleBuilding
    var targetDaysPerWeek: Int = 4
    var equipment: [Equipment] = []
    var hasPoolAccess: Bool = false
    var hasOutdoorAccess: Bool = true
    var sessionDuration: Int = 45
    var preferredTime: PreferredTime = .evening
    var injuries: [Injury] = []
    var healthKitEnabled: Bool = false
}

// MARK: - Step 1: Goal

struct GoalStepView: View {
    @Binding var profile: OnboardingProfile
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Mi a fő célod?")
                .font(.title.bold())
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(Goal.allCases, id: \.self) { goal in
                    GoalCard(
                        goal: goal,
                        isSelected: profile.primaryGoal == goal
                    ) {
                        profile.primaryGoal = goal
                    }
                }
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Text("Heti edzésnapok")
                    .font(.headline)
                
                Picker("Napok", selection: $profile.targetDaysPerWeek) {
                    Text("2-3").tag(3)
                    Text("4").tag(4)
                    Text("5+").tag(5)
                }
                .pickerStyle(.segmented)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
        .padding()
    }
}

struct GoalCard: View {
    let goal: Goal
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                Image(systemName: goal.icon)
                    .font(.system(size: 32))
                Text(goal.displayName)
                    .font(.headline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(isSelected ? Color.orange.opacity(0.2) : Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.orange : Color.clear, lineWidth: 2)
            )
        }
        .foregroundColor(isSelected ? .orange : .primary)
    }
}

// MARK: - Step 2: Equipment

struct EquipmentStepView: View {
    @Binding var profile: OnboardingProfile
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Milyen eszközeid vannak?")
                .font(.title.bold())
            
            Text("Válaszd ki amik elérhetőek")
                .foregroundColor(.secondary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(Equipment.allCases, id: \.self) { equipment in
                    EquipmentToggle(
                        equipment: equipment,
                        isSelected: profile.equipment.contains(equipment)
                    ) {
                        if profile.equipment.contains(equipment) {
                            profile.equipment.removeAll { $0 == equipment }
                        } else {
                            profile.equipment.append(equipment)
                        }
                    }
                }
            }
            
            Spacer()
            
            VStack(spacing: 12) {
                Toggle("Van uszoda hozzáférésem", isOn: $profile.hasPoolAccess)
                Toggle("Van kültéri edzési lehetőségem", isOn: $profile.hasOutdoorAccess)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
        .padding()
    }
}

struct EquipmentToggle: View {
    let equipment: Equipment
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .orange : .gray)
                Text(equipment.displayName)
                    .font(.subheadline)
                Spacer()
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(8)
        }
        .foregroundColor(.primary)
    }
}

// MARK: - Step 3: Schedule

struct ScheduleStepView: View {
    @Binding var profile: OnboardingProfile
    
    let durations = [20, 30, 45, 60, 90]
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Mikor és mennyit tudsz edzeni?")
                .font(.title.bold())
            
            VStack(alignment: .leading, spacing: 16) {
                Text("Edzés hossza")
                    .font(.headline)
                
                HStack(spacing: 8) {
                    ForEach(durations, id: \.self) { duration in
                        Button("\(duration)'") {
                            profile.sessionDuration = duration
                        }
                        .buttonStyle(.bordered)
                        .tint(profile.sessionDuration == duration ? .orange : .gray)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 16) {
                Text("Preferált időpont")
                    .font(.headline)
                
                Picker("Időpont", selection: $profile.preferredTime) {
                    ForEach(PreferredTime.allCases, id: \.self) { time in
                        Text(time.displayName).tag(time)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Step 4: Injury

struct InjuryStepView: View {
    @Binding var profile: OnboardingProfile
    @State private var showingInjurySheet = false
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Van sérülésed?")
                .font(.title.bold())
            
            Text("Fájdalom vagy korlátozás valahol?")
                .foregroundColor(.secondary)
            
            if profile.injuries.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 48))
                        .foregroundColor(.green)
                    Text("Nincs bejelentett sérülés")
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 32)
            } else {
                ForEach(profile.injuries) { injury in
                    InjuryRow(injury: injury) {
                        profile.injuries.removeAll { $0.id == injury.id }
                    }
                }
            }
            
            Button {
                showingInjurySheet = true
            } label: {
                Label("Sérülés hozzáadása", systemImage: "plus.circle.fill")
            }
            .buttonStyle(.bordered)
            
            Spacer()
        }
        .padding()
        .sheet(isPresented: $showingInjurySheet) {
            AddInjurySheet(injuries: $profile.injuries)
        }
    }
}

struct InjuryRow: View {
    let injury: Injury
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            Circle()
                .fill(severityColor)
                .frame(width: 12, height: 12)
            
            VStack(alignment: .leading) {
                Text(injury.area.displayName)
                    .font(.headline)
                Text(injury.severity.displayName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: onDelete) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
    
    var severityColor: Color {
        switch injury.severity {
        case .mild: return .yellow
        case .moderate: return .orange
        case .severe: return .red
        }
    }
}

struct AddInjurySheet: View {
    @Binding var injuries: [Injury]
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedArea: InjuryArea = .kneeRight
    @State private var selectedSeverity: InjurySeverity = .mild
    @State private var notes = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Picker("Terület", selection: $selectedArea) {
                    ForEach(InjuryArea.allCases, id: \.self) { area in
                        Text(area.displayName).tag(area)
                    }
                }
                
                Picker("Súlyosság", selection: $selectedSeverity) {
                    ForEach(InjurySeverity.allCases, id: \.self) { severity in
                        Text(severity.displayName).tag(severity)
                    }
                }
                
                TextField("Megjegyzés (opcionális)", text: $notes)
            }
            .navigationTitle("Sérülés hozzáadása")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Mégse") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hozzáadás") {
                        let injury = Injury(
                            area: selectedArea,
                            severity: selectedSeverity,
                            notes: notes,
                            activeUntil: Calendar.current.date(byAdding: .weekOfYear, value: 2, to: Date())
                        )
                        injuries.append(injury)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Step 5: HealthKit

struct HealthKitStepView: View {
    @Binding var profile: OnboardingProfile
    @EnvironmentObject var healthKitManager: HealthKitManager
    @State private var isRequesting = false
    
    var body: some View {
        VStack(spacing: 24) {
            Text("Apple Health összekötés")
                .font(.title.bold())
            
            VStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 48))
                    .foregroundColor(.red)
                
                Text("Pontosabb javaslatok")
                    .font(.headline)
                
                Text("Az alvás és pulzus adatokkal jobban tudom tervezni az edzéseidet.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }
            .padding()
            
            if profile.healthKitEnabled {
                Label("Összekötve", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.headline)
            } else {
                Button {
                    Task {
                        isRequesting = true
                        let success = await healthKitManager.requestAuthorization()
                        profile.healthKitEnabled = success
                        isRequesting = false
                    }
                } label: {
                    HStack {
                        Image(systemName: "heart.circle.fill")
                        Text("Apple Health összekötése")
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(isRequesting || !healthKitManager.isHealthDataAvailable)
            }
            
            Spacer()
            
            Text("🔒 Az adataid a telefonodon maradnak.\nCsak számolt értékeket használunk.")
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
        }
        .padding()
    }
}

#Preview {
    OnboardingView()
        .environmentObject(AppState())
        .environmentObject(HealthKitManager())
}
