import SwiftUI
import SwiftData

struct WeeklyPlanView: View {
    @Query(sort: \WeeklyPlan.weekStart, order: .reverse) private var plans: [WeeklyPlan]
    @Query private var profiles: [UserProfile]
    @Environment(\.modelContext) private var modelContext
    
    @StateObject private var llmService = LLMService()
    @State private var workoutEngine: WorkoutEngine?
    @State private var editingDay: PlannedDay?
    @State private var isGenerating = false
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let plan = plans.first {
                        PhaseIndicator(phase: plan.phase, reason: plan.phaseReason)
                        WeekOverview(plan: plan)
                        ForEach(plan.days) { day in 
                            DayCard(day: day) {
                                editingDay = day
                            }
                        }
                    } else {
                        EmptyPlanView(onGenerate: {
                            Task { await generateWeeklyPlan() }
                        })
                    }
                }
                .padding()
            }
            .navigationTitle("Heti terv")
            .sheet(item: $editingDay) { day in
                if let plan = plans.first {
                    EditDayView(plan: plan, dayId: day.id)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            Task { await generateWeeklyPlan() }
                        } label: {
                            Label("Terv újragenerálása", systemImage: "arrow.clockwise")
                        }
                        .disabled(isGenerating)
                        
                        Button {
                            // History
                        } label: {
                            Label("Előző hetek", systemImage: "calendar.badge.clock")
                        }
                    } label: {
                        if isGenerating {
                            ProgressView()
                        } else {
                            Image(systemName: "ellipsis.circle")
                        }
                    }
                }
            }
            .task {
                if workoutEngine == nil {
                    workoutEngine = WorkoutEngine(llmService: llmService, modelContext: modelContext)
                }
            }
        }
    }
    
    private func generateWeeklyPlan() async {
        guard let profile = profiles.first else { return }
        guard let engine = workoutEngine else { return }
        
        isGenerating = true
        
        let weekStart = Calendar.current.startOfWeek(for: Date())
        let plan = await engine.generateWeeklyPlan(profile: profile, weekStart: weekStart)
        
        modelContext.insert(plan)
        
        isGenerating = false
    }
}

struct PhaseIndicator: View {
    let phase: TrainingPhase
    let reason: String?
    
    var body: some View {
        HStack {
            Circle().fill(phaseColor).frame(width: 12, height: 12)
            Text(phase.displayName).font(.headline)
            if let reason { Text("• \(reason)").font(.subheadline).foregroundColor(.secondary) }
            Spacer()
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
    
    var phaseColor: Color {
        switch phase {
        case .base: .blue; case .build: .green; case .peak: .orange; case .deload: .purple
        }
    }
}

struct WeekOverview: View {
    let plan: WeeklyPlan
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(plan.days) { day in
                VStack(spacing: 4) {
                    Text(day.shortDayOfWeek).font(.caption2).foregroundColor(.secondary)
                    Circle()
                        .fill(day.isCompleted ? .green : (day.dayType == .rest ? .gray.opacity(0.5) : .orange))
                        .frame(width: 32, height: 32)
                        .overlay {
                            Image(systemName: day.isCompleted ? "checkmark" : day.dayType.icon)
                                .font(.caption2).foregroundColor(.white)
                        }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

struct DayCard: View {
    let day: PlannedDay
    var onEdit: () -> Void
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button { withAnimation { isExpanded.toggle() } } label: {
                HStack {
                    VStack(alignment: .leading) {
                        HStack {
                            Text(day.dayOfWeek).font(.headline)
                            if Calendar.current.isDateInToday(day.date) {
                                Text("MA").font(.caption.bold()).padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(Color.orange).foregroundColor(.white).cornerRadius(4)
                            }
                        }
                        Text(day.dayType.displayName).font(.subheadline).foregroundColor(.secondary)
                    }
                    Spacer()
                    if day.isCompleted { Image(systemName: "checkmark.circle.fill").foregroundColor(.green) }
                }
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                if let session = day.plannedSession {
                    Divider()
                    ForEach(session.exercises) { ex in
                        HStack {
                            Text("•").foregroundColor(.orange)
                            Text(ex.name).font(.subheadline)
                            Spacer()
                            Text("\(ex.targetSets)x\(ex.targetReps)").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    
                    Divider()
                    
                    Button(action: onEdit) {
                        Label("Szerkesztés", systemImage: "pencil")
                            .font(.subheadline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                } else if day.dayType == .rest {
                     Text("Pihenőnap")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .italic()
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
    }
}

struct EmptyPlanView: View {
    let onGenerate: () -> Void
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.plus").font(.system(size: 48)).foregroundColor(.gray)
            Text("Nincs aktív heti terv").font(.headline)
            Button(action: onGenerate) { 
                Label("Terv készítése", systemImage: "plus.circle.fill") 
            }
            .buttonStyle(.borderedProminent).tint(.orange)
        }
        .padding(40)
    }
}
