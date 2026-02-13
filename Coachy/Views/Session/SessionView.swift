import SwiftUI
import SwiftData

struct SessionView: View {
    let plannedSession: PlannedSession
    let onComplete: (SessionLog) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var healthKitManager: HealthKitManager
    
    @State private var sessionLog: SessionLog
    @State private var currentExerciseIndex = 0
    @State private var currentSetIndex = 0
    @State private var isWarmupComplete = false
    @State private var sessionStartTime = Date()
    @State private var showingCompleteSheet = false
    
    init(plannedSession: PlannedSession, onComplete: @escaping (SessionLog) -> Void) {
        self.plannedSession = plannedSession
        self.onComplete = onComplete
        
        // Initialize session log
        let log = SessionLog(sessionType: plannedSession.type, category: plannedSession.category)
        log.exercises = plannedSession.exercises.map { planned in
            ExerciseLog(
                name: planned.name,
                sets: (0..<planned.targetSets).map { _ in
                    SetLog(reps: 0, weight: nil, rpe: nil, isCompleted: false)
                }
            )
        }
        _sessionLog = State(initialValue: log)
    }
    
    var currentExercise: ExerciseLog? {
        guard currentExerciseIndex < sessionLog.exercises.count else { return nil }
        return sessionLog.exercises[currentExerciseIndex]
    }
    
    var progress: Double {
        let totalSets = sessionLog.exercises.reduce(0) { $0 + $1.sets.count }
        let completedSets = sessionLog.exercises.reduce(0) { $0 + $1.sets.filter { $0.isCompleted }.count }
        return totalSets > 0 ? Double(completedSets) / Double(totalSets) : 0
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Progress bar
                ProgressView(value: progress)
                    .tint(.orange)
                    .padding()
                
                if !isWarmupComplete {
                    warmupView
                } else if let exercise = currentExercise {
                    exerciseView(exercise: exercise)
                } else {
                    finishedView
                }
                
                Spacer()
            }
            .navigationTitle(plannedSession.category.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Kivét") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Befejezés") { showingCompleteSheet = true }
                }
            }
            .sheet(isPresented: $showingCompleteSheet) {
                CompleteSessionSheet(sessionLog: $sessionLog) { log in
                    onComplete(log)
                    dismiss()
                }
            }
        }
    }
    
    // MARK: - Warmup View
    
    private var warmupView: some View {
        VStack(spacing: 24) {
            Image(systemName: "figure.run.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.orange)
            
            Text("Bemelegítés")
                .font(.title.bold())
            
            VStack(alignment: .leading, spacing: 12) {
                Text("• 5 perc enyhe kardió")
                Text("• Ízületek bemozgatása")
                Text("• Dinamikus nyújtás")
            }
            .font(.body)
            
            Button {
                withAnimation {
                    isWarmupComplete = true
                }
            } label: {
                Text("Kész, kezdhetjük")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }
        .padding()
    }
    
    // MARK: - Exercise View
    
    private func exerciseView(exercise: ExerciseLog) -> some View {
        VStack(spacing: 24) {
            // Exercise name
            VStack(spacing: 8) {
                Text("Gyakorlat \(currentExerciseIndex + 1)/\(sessionLog.exercises.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(exercise.name)
                    .font(.title.bold())
            }
            
            // Set tracker
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Array(exercise.sets.enumerated()), id: \.offset) { index, set in
                        SetRow(
                            setNumber: index + 1,
                            set: set,
                            isActive: index == currentSetIndex,
                            onComplete: { reps, weight, rpe in
                                completeSet(exerciseIndex: currentExerciseIndex, setIndex: index, reps: reps, weight: weight, rpe: rpe)
                            }
                        )
                    }
                }
                .padding()
            }
            
            // Navigation buttons
            HStack(spacing: 16) {
                if currentExerciseIndex > 0 {
                    Button {
                        withAnimation { currentExerciseIndex -= 1 }
                    } label: {
                        Label("Előző", systemImage: "chevron.left")
                    }
                    .buttonStyle(.bordered)
                }
                
                Spacer()
                
                if currentExerciseIndex < sessionLog.exercises.count - 1 {
                    Button {
                        withAnimation {
                            currentExerciseIndex += 1
                            currentSetIndex = 0
                        }
                    } label: {
                        Label("Következő", systemImage: "chevron.right")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                }
            }
            .padding()
        }
    }
    
    // MARK: - Finished View
    
    private var finishedView: some View {
        VStack(spacing: 24) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.green)
            
            Text("Kész vagy!")
                .font(.title.bold())
            
            Text("Jó munka! Fejezd be az edzést.")
                .foregroundColor(.secondary)
            
            Button {
                showingCompleteSheet = true
            } label: {
                Text("Edzés befejezése")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        }
        .padding()
    }
    
    // MARK: - Complete Set
    
    private func completeSet(exerciseIndex: Int, setIndex: Int, reps: Int, weight: Double?, rpe: Int?) {
        sessionLog.exercises[exerciseIndex].sets[setIndex].reps = reps
        sessionLog.exercises[exerciseIndex].sets[setIndex].weight = weight
        sessionLog.exercises[exerciseIndex].sets[setIndex].rpe = rpe
        sessionLog.exercises[exerciseIndex].sets[setIndex].isCompleted = true
        
        // Move to next set
        if setIndex < sessionLog.exercises[exerciseIndex].sets.count - 1 {
            currentSetIndex = setIndex + 1
        } else if exerciseIndex < sessionLog.exercises.count - 1 {
            // Move to next exercise
            withAnimation {
                currentExerciseIndex += 1
                currentSetIndex = 0
            }
        }
    }
}

// MARK: - Set Row

struct SetRow: View {
    let setNumber: Int
    let set: SetLog
    let isActive: Bool
    let onComplete: (Int, Double?, Int?) -> Void
    
    @State private var reps: String = ""
    @State private var weight: String = ""
    @State private var rpe: Int = 7
    @State private var showingInput = false
    
    var body: some View {
        HStack {
            Text("\(setNumber).")
                .font(.headline)
                .frame(width: 30)
            
            if set.isCompleted {
                HStack {
                    Text("\(set.reps) reps")
                    if let w = set.weight, w > 0 {
                        Text("× \(String(format: "%.1f", w))kg")
                    }
                    Spacer()
                    if let r = set.rpe {
                        Text("RPE \(r)")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.2))
                            .cornerRadius(8)
                    }
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            } else {
                Button {
                    showingInput = true
                } label: {
                    HStack {
                        Text(isActive ? "Nyomj rá az adatok megadásához" : "Következő szett")
                        Spacer()
                        Image(systemName: "plus.circle")
                    }
                }
                .foregroundColor(isActive ? .orange : .secondary)
            }
        }
        .padding()
        .background(isActive ? Color.orange.opacity(0.1) : Color(.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .sheet(isPresented: $showingInput) {
            SetInputSheet(
                setNumber: setNumber,
                onSave: { r, w, rp in
                    onComplete(r, w, rp)
                    showingInput = false
                }
            )
        }
    }
}

// MARK: - Set Input Sheet

struct SetInputSheet: View {
    let setNumber: Int
    let onSave: (Int, Double?, Int) -> Void
    
    @State private var reps = ""
    @State private var weight = ""
    @State private var rpe = 7
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Szett #\(setNumber)") {
                    TextField("Ismétlések", text: $reps)
                        .keyboardType(.numberPad)
                    
                    TextField("Súly (kg, opcionális)", text: $weight)
                        .keyboardType(.decimalPad)
                }
                
                Section("Mennyire volt nehéz?") {
                    VStack(alignment: .leading) {
                        Text("RPE: \(rpe)/10")
                            .font(.headline)
                        Slider(value: .init(get: { Double(rpe) }, set: { rpe = Int($0) }), in: 1...10, step: 1)
                    }
                }
            }
            .navigationTitle("Szett rögzítése")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Mégse") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mentés") {
                        guard let r = Int(reps), r > 0 else { return }
                        let w = Double(weight)
                        onSave(r, w, rpe)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Complete Session Sheet

struct CompleteSessionSheet: View {
    @Binding var sessionLog: SessionLog
    let onComplete: (SessionLog) -> Void
    
    @State private var overallRpe = 7
    @State private var painLevel = 0
    @State private var mood: Mood = .neutral
    @State private var notes = ""
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Összességében") {
                    VStack(alignment: .leading) {
                        Text("RPE: \(overallRpe)/10")
                        Slider(value: .init(get: { Double(overallRpe) }, set: { overallRpe = Int($0) }), in: 1...10, step: 1)
                    }
                }
                
                Section("Fájdalom") {
                    VStack(alignment: .leading) {
                        Text("Szint: \(painLevel)/10")
                        Slider(value: .init(get: { Double(painLevel) }, set: { painLevel = Int($0) }), in: 0...10, step: 1)
                    }
                }
                
                Section("Hangulat") {
                    Picker("", selection: $mood) {
                        ForEach(Mood.allCases, id: \.self) { m in
                            Text("\(m.emoji) \(m.displayName)").tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                
                Section("Megjegyzés") {
                    TextField("Opcionális", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Edzés befejezése")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Mégse") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kész") {
                        sessionLog.endTime = Date()
                        sessionLog.overallRpe = overallRpe
                        sessionLog.painLevel = painLevel
                        sessionLog.mood = mood
                        sessionLog.notes = notes
                        onComplete(sessionLog)
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    SessionView(
        plannedSession: PlannedSession(
            type: .strength,
            category: .upperPull,
            focus: ["Hát"],
            durationMin: 30,
            intensity: .moderate,
            volumeMultiplier: 1.0,
            exercises: [
                PlannedExercise(name: "Húzódzkodás", targetSets: 3, targetReps: "8"),
                PlannedExercise(name: "Evezés", targetSets: 3, targetReps: "10")
            ]
        )
    ) { _ in }
    .environmentObject(HealthKitManager())
}
