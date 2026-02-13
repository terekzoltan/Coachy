import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject var healthKitManager: HealthKitManager
    @Environment(\.modelContext) private var modelContext
    
    @Query private var profiles: [UserProfile]
    @Query(sort: \ReadinessEntry.date, order: .reverse)
    private var allReadiness: [ReadinessEntry]
    
    private var todayReadiness: [ReadinessEntry] {
        let cutoff = Date().addingTimeInterval(-86400)
        return allReadiness.filter { $0.date > cutoff }
    }
    
    @StateObject private var llmService = LLMService()
    @State private var workoutEngine: WorkoutEngine?
    
    @State private var showingReadinessSheet = false
    @State private var todayPlan: TodayPlanState = .loading
    
    enum TodayPlanState {
        case loading
        case needsReadiness
        case ready(PlannedSession, SessionRecommendation)
        case rest(String)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    // Greeting
                    greetingSection
                    
                    // Readiness / Today's plan
                    switch todayPlan {
                    case .loading:
                        ProgressView()
                            .padding(.vertical, 40)
                    case .needsReadiness:
                        readinessPrompt
                    case .ready(let session, let recommendation):
                        TodaySessionCard(session: session, recommendation: recommendation)
                    case .rest(let reason):
                        RestDayCard(reason: reason)
                    }
                    
                    // Quick stats
                    if healthKitManager.isAuthorized {
                        HealthQuickStats()
                    }
                }
                .padding()
            }
            .navigationTitle("Ma")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        // Settings
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .sheet(isPresented: $showingReadinessSheet) {
                ReadinessCheckSheet { readiness in
                    modelContext.insert(readiness)
                    Task { await updateTodayPlan() }
                }
            }
            .task {
                // Initialize WorkoutEngine
                if workoutEngine == nil {
                    workoutEngine = WorkoutEngine(llmService: llmService, modelContext: modelContext)
                }
                await updateTodayPlan()
            }
        }
    }
    
    // MARK: - Greeting Section
    private var greetingSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(.title2.bold())
                if let profile = profiles.first {
                    Text(profile.name)
                        .font(.title.bold())
                        .foregroundColor(.orange)
                }
            }
            Spacer()
            
            // Date
            VStack(alignment: .trailing) {
                Text(Date(), format: .dateTime.weekday(.wide))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text(Date(), format: .dateTime.day().month())
                    .font(.headline)
            }
        }
    }
    
    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Jó reggelt,"
        case 12..<18: return "Jó napot,"
        default: return "Jó estét,"
        }
    }
    
    // MARK: - Readiness Prompt
    private var readinessPrompt: some View {
        VStack(spacing: 16) {
            Image(systemName: "sun.max.fill")
                .font(.system(size: 40))
                .foregroundColor(.orange)
            
            Text("Hogy érzed magad ma?")
                .font(.headline)
            
            Text("Gyors check-in a személyre szabott tervhez")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button {
                showingReadinessSheet = true
            } label: {
                Text("Check-in indítása")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .padding(24)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Update Plan
    private func updateTodayPlan() async {
        guard let profile = profiles.first else { return }
        guard let engine = workoutEngine else { return }
        
        if todayReadiness.isEmpty {
            todayPlan = .needsReadiness
            return
        }
        
        guard let readiness = todayReadiness.first else { return }
        
        // Get health metrics if available
        var healthMetrics: HealthMetricsSnapshot?
        if healthKitManager.isAuthorized {
            healthMetrics = await healthKitManager.getHealthSnapshot()
        }
        
        // Generate plan via WorkoutEngine
        let result = await engine.generateTodayPlan(
            profile: profile,
            readiness: readiness,
            healthMetrics: healthMetrics
        )
        
        switch result {
        case .ready(let session, let recommendation):
            todayPlan = .ready(session, recommendation)
        case .rest(let reason):
            todayPlan = .rest(reason)
        }
    }
}

// MARK: - Today Session Card

struct TodaySessionCard: View {
    let session: PlannedSession
    let recommendation: SessionRecommendation
    
    @Environment(\.modelContext) private var modelContext
    @State private var showingSession = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Mai edzés")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text(session.category.displayName)
                        .font(.title2.bold())
                }
                
                Spacer()
                
                VStack(alignment: .trailing) {
                    Label("\(session.durationMin)'", systemImage: "clock")
                        .font(.subheadline)
                    Text(session.intensity.displayName)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(intensityColor.opacity(0.2))
                        .foregroundColor(intensityColor)
                        .cornerRadius(8)
                }
            }
            
            Divider()
            
            // Exercises preview
            VStack(alignment: .leading, spacing: 8) {
                ForEach(session.exercises) { exercise in
                    HStack {
                        Circle()
                            .fill(Color.orange.opacity(0.3))
                            .frame(width: 8, height: 8)
                        Text(exercise.name)
                            .font(.subheadline)
                        Spacer()
                        Text("\(exercise.targetSets)x\(exercise.targetReps)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            // Action buttons
            HStack(spacing: 12) {
                Button {
                    showingSession = true
                } label: {
                    Label("Indítás", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                
                Button {
                    // Modify
                } label: {
                    Text("Módosítás")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .fullScreenCover(isPresented: $showingSession) {
            SessionView(plannedSession: session) { log in
                modelContext.insert(log)
            }
        }
    }
    
    var intensityColor: Color {
        switch session.intensity {
        case .low: return .green
        case .moderate: return .yellow
        case .high: return .red
        }
    }
}

// MARK: - Rest Day Card

struct RestDayCard: View {
    let reason: String
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "bed.double.fill")
                .font(.system(size: 40))
                .foregroundColor(.purple)
            
            Text("Ma pihenőnap")
                .font(.title2.bold())
            
            if !reason.isEmpty {
                Text(reason)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Text("Aktív pihenés: 30' séta vagy stretching OK")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.purple.opacity(0.1))
        .cornerRadius(16)
    }
}

// MARK: - Health Quick Stats

struct HealthQuickStats: View {
    @EnvironmentObject var healthKitManager: HealthKitManager
    
    @State private var rhr: Double?
    @State private var steps: Int?
    @State private var sleep: SleepData?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Egészség adatok")
                .font(.headline)
            
            HStack(spacing: 16) {
                StatCard(
                    icon: "heart.fill",
                    color: .red,
                    value: rhr.map { String(format: "%.0f", $0) } ?? "--",
                    unit: "bpm",
                    label: "RHR"
                )
                
                StatCard(
                    icon: "figure.walk",
                    color: .green,
                    value: steps.map { "\($0 / 1000)k" } ?? "--",
                    unit: "",
                    label: "Lépés"
                )
                
                StatCard(
                    icon: "moon.zzz.fill",
                    color: .purple,
                    value: sleep.map { String(format: "%.1f", $0.totalHours) } ?? "--",
                    unit: "h",
                    label: "Alvás"
                )
            }
        }
        .task {
            rhr = await healthKitManager.getRestingHeartRate()
            steps = await healthKitManager.getSteps()
            sleep = await healthKitManager.getSleepAnalysis()
        }
    }
}

struct StatCard: View {
    let icon: String
    let color: Color
    let value: String
    let unit: String
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .foregroundColor(color)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.bold())
                Text(unit)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

// MARK: - Readiness Sheet

struct ReadinessCheckSheet: View {
    let onComplete: (ReadinessEntry) -> Void
    @Environment(\.dismiss) var dismiss
    
    @State private var sleepQuality = 3
    @State private var sleepHours = 7.0
    @State private var energyLevel = 3
    @State private var muscleSoreness = 2
    @State private var motivation = 3
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Alvás") {
                    VStack(alignment: .leading) {
                        Text("Minőség: \(sleepQuality)/5")
                        Slider(value: .init(get: { Double(sleepQuality) }, 
                                           set: { sleepQuality = Int($0) }),
                               in: 1...5, step: 1)
                    }
                    
                    Stepper("Órák: \(String(format: "%.1f", sleepHours))", 
                           value: $sleepHours, in: 3...12, step: 0.5)
                }
                
                Section("Hogy érzed magad?") {
                    VStack(alignment: .leading) {
                        Text("Energia: \(energyLevel)/5")
                        Slider(value: .init(get: { Double(energyLevel) }, 
                                           set: { energyLevel = Int($0) }),
                               in: 1...5, step: 1)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Izomláz (DOMS): \(muscleSoreness)/5")
                        Slider(value: .init(get: { Double(muscleSoreness) }, 
                                           set: { muscleSoreness = Int($0) }),
                               in: 1...5, step: 1)
                    }
                    
                    VStack(alignment: .leading) {
                        Text("Motiváció: \(motivation)/5")
                        Slider(value: .init(get: { Double(motivation) }, 
                                           set: { motivation = Int($0) }),
                               in: 1...5, step: 1)
                    }
                }
            }
            .navigationTitle("Check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Mégse") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kész") {
                        let entry = ReadinessEntry()
                        entry.sleepQuality = sleepQuality
                        entry.sleepHours = sleepHours
                        entry.energyLevel = energyLevel
                        entry.muscleSoreness = muscleSoreness
                        entry.motivation = motivation
                        entry.readinessScore = entry.calculateReadiness()
                        entry.recommendation = SessionRecommendation.from(score: entry.readinessScore)
                        
                        onComplete(entry)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    HomeView()
        .environmentObject(HealthKitManager())
        .modelContainer(for: [UserProfile.self, ReadinessEntry.self])
}
