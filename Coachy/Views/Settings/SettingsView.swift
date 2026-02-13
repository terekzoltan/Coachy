import SwiftUI
import SwiftData

struct SettingsView: View {
    @Query private var profiles: [UserProfile]
    @EnvironmentObject var healthKitManager: HealthKitManager
    
    @AppStorage("llm_api_key") private var apiKey = ""
    @State private var showingApiKeyAlert = false
    @State private var tempApiKey = ""
    
    var profile: UserProfile? { profiles.first }
    
    var body: some View {
        NavigationStack {
            List {
                // API Key Section
                Section {
                    Button {
                        tempApiKey = apiKey
                        showingApiKeyAlert = true
                    } label: {
                        HStack {
                            Label("OpenRouter API Key", systemImage: "key.fill")
                            Spacer()
                            if apiKey.isEmpty {
                                Text("Nincs beállítva")
                                    .foregroundColor(.secondary)
                            } else {
                                Text("••••" + apiKey.suffix(4))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("LLM Integráció")
                } footer: {
                    Text("OpenRouter API key az edzéstervek generálásához. Szerezz egyet: openrouter.ai")
                }
                
                // Profile Settings
                if let profile {
                    Section("Profil beállítások") {
                        NavigationLink {
                            EditProfileView(profile: profile)
                        } label: {
                            Label("Profil szerkesztése", systemImage: "person.fill")
                        }
                        
                        NavigationLink {
                            EquipmentSettingsView(profile: profile)
                        } label: {
                            Label("Eszközök", systemImage: "dumbbell.fill")
                        }
                        
                        NavigationLink {
                            InjuryManagementView(profile: profile)
                        } label: {
                            Label("Sérülések kezelése", systemImage: "cross.case.fill")
                        }
                    }
                }
                
                // Coach Preferences
                if let profile {
                    Section("Coach beállítások") {
                        Picker("Stílus", selection: Binding(
                            get: { profile.coachTone },
                            set: { profile.coachTone = $0 }
                        )) {
                            ForEach(CoachTone.allCases, id: \.self) { tone in
                                Text(tone.displayName).tag(tone)
                            }
                        }
                        
                        Picker("Részletesség", selection: Binding(
                            get: { profile.detailLevel },
                            set: { profile.detailLevel = $0 }
                        )) {
                            ForEach(DetailLevel.allCases, id: \.self) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                    }
                }
                
                // Health Integration
                Section("Apple Health") {
                    Toggle("Összekötve", isOn: .constant(healthKitManager.isAuthorized))
                        .disabled(true)
                    
                    if !healthKitManager.isAuthorized {
                        Button {
                            Task {
                                await healthKitManager.requestAuthorization()
                            }
                        } label: {
                            Label("Engedély kérése", systemImage: "heart.circle")
                        }
                    }
                }
                
                // Data Management
                Section("Adatok") {
                    Button {
                        // Export data
                    } label: {
                        Label("Adatok exportálása", systemImage: "square.and.arrow.up")
                    }
                    
                    Button(role: .destructive) {
                        // Clear all data
                    } label: {
                        Label("Összes adat törlése", systemImage: "trash")
                    }
                }
                
                // App Info
                Section("Alkalmazás") {
                    HStack {
                        Text("Verzió")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    Link(destination: URL(string: "https://github.com/yourusername/coachy")!) {
                        Label("GitHub", systemImage: "link")
                    }
                }
            }
            .navigationTitle("Beállítások")
            .alert("API Key", isPresented: $showingApiKeyAlert) {
                TextField("Írd be az API key-t", text: $tempApiKey)
                Button("Mégse", role: .cancel) { }
                Button("Mentés") {
                    apiKey = tempApiKey
                }
            }
        }
    }
}

// MARK: - Edit Profile View

struct EditProfileView: View {
    @Bindable var profile: UserProfile
    
    var body: some View {
        Form {
            Section("Alapadatok") {
                TextField("Név", text: $profile.name)
                
                Stepper("Születési év: \(profile.birthYear)", value: $profile.birthYear, in: 1950...2010)
                
                HStack {
                    Text("Magasság")
                    Spacer()
                    TextField("", value: $profile.heightCm, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 60)
                    Text("cm")
                }
                
                HStack {
                    Text("Súly")
                    Spacer()
                    TextField("", value: $profile.weightKg, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 60)
                    Text("kg")
                }
            }
            
            Section("Célok") {
                Picker("Fő cél", selection: $profile.primaryGoal) {
                    ForEach(Goal.allCases, id: \.self) { goal in
                        Text(goal.displayName).tag(goal)
                    }
                }
                
                Stepper("Heti napok: \(profile.targetDaysPerWeek)", value: $profile.targetDaysPerWeek, in: 2...7)
                
                Stepper("Edzés hossza: \(profile.timePerSessionMin) perc", value: $profile.timePerSessionMin, in: 20...120, step: 5)
            }
        }
        .navigationTitle("Profil szerkesztése")
    }
}

// MARK: - Equipment Settings View

struct EquipmentSettingsView: View {
    @Bindable var profile: UserProfile
    
    var body: some View {
        Form {
            Section("Elérhető eszközök") {
                ForEach(Equipment.allCases, id: \.self) { equipment in
                    Toggle(equipment.displayName, isOn: Binding(
                        get: { profile.availableEquipment.contains(equipment) },
                        set: { isOn in
                            if isOn {
                                if !profile.availableEquipment.contains(equipment) {
                                    profile.availableEquipment.append(equipment)
                                }
                            } else {
                                profile.availableEquipment.removeAll { $0 == equipment }
                            }
                        }
                    ))
                }
            }
            
            Section("Hozzáférés") {
                Toggle("Uszoda", isOn: $profile.hasPoolAccess)
                Toggle("Kültéri edzési lehetőség", isOn: $profile.hasOutdoorAccess)
            }
        }
        .navigationTitle("Eszközök")
    }
}

// MARK: - Injury Management View

struct InjuryManagementView: View {
    @Bindable var profile: UserProfile
    @State private var showingAddSheet = false
    
    var activeInjuries: [Injury] {
        profile.injuries.filter { $0.isActive }
    }
    
    var inactiveInjuries: [Injury] {
        profile.injuries.filter { !$0.isActive }
    }
    
    var body: some View {
        List {
            Section("Aktív sérülések") {
                if activeInjuries.isEmpty {
                    Text("Nincs aktív sérülés")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(activeInjuries) { injury in
                        InjuryRow(injury: injury, onDelete: {
                            profile.injuries.removeAll { $0.id == injury.id }
                        })
                    }
                }
            }
            
            if !inactiveInjuries.isEmpty {
                Section("Korábbi sérülések") {
                    ForEach(inactiveInjuries) { injury in
                        InjuryRow(injury: injury, onDelete: {
                            profile.injuries.removeAll { $0.id == injury.id }
                        })
                    }
                }
            }
        }
        .navigationTitle("Sérülések")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingAddSheet = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddInjurySheet(injuries: Binding(
                get: { profile.injuries },
                set: { profile.injuries = $0 }
            ))
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(HealthKitManager())
        .modelContainer(for: UserProfile.self)
}
