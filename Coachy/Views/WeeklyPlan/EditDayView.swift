import SwiftUI
import SwiftData

struct EditDayView: View {
    @Bindable var plan: WeeklyPlan
    var dayId: UUID
    
    @Environment(\.dismiss) var dismiss
    @State private var exercises: [PlannedExercise] = []
    
    var dayIndex: Int? {
        plan.days.firstIndex { $0.id == dayId }
    }
    
    var day: PlannedDay? {
        guard let index = dayIndex else { return nil }
        return plan.days[index]
    }
    
    var body: some View {
        NavigationStack {
            Form {
                if let index = dayIndex, let day = plan.days[index].plannedSession {
                    Section("Gyakorlatok") {
                        List {
                            ForEach($exercises) { $exercise in
                                VStack(alignment: .leading, spacing: 8) {
                                    TextField("Gyakorlat neve", text: $exercise.name)
                                        .font(.headline)
                                    
                                    HStack {
                                        HStack {
                                            Text("Sorozat:")
                                            TextField("3", value: $exercise.targetSets, format: .number)
                                                .keyboardType(.numberPad)
                                                .frame(width: 40)
                                                .multilineTextAlignment(.center)
                                                .textFieldStyle(.roundedBorder)
                                        }
                                        
                                        Spacer()
                                        
                                        HStack {
                                            Text("Ismétlés:")
                                            TextField("8-10", text: $exercise.targetReps)
                                                .frame(width: 80)
                                                .multilineTextAlignment(.center)
                                                .textFieldStyle(.roundedBorder)
                                        }
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .onDelete { indices in
                                exercises.remove(atOffsets: indices)
                            }
                            .onMove { indices, newOffset in
                                exercises.move(fromOffsets: indices, toOffset: newOffset)
                            }
                        }
                        
                        Button {
                            exercises.append(PlannedExercise(name: "Új gyakorlat", targetSets: 3, targetReps: "10"))
                        } label: {
                            Label("Gyakorlat hozzáadása", systemImage: "plus")
                        }
                    }
                } else {
                    ContentUnavailableView("Nincs szerkeszthető edzés", systemImage: "dumbbell.fill")
                }
            }
            .navigationTitle("Edzés szerkesztése")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Mégse") { dismiss() }
                }
                
                ToolbarItem(placement: .confirmationAction) {
                    Button("Mentés") {
                        saveChanges()
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
            }
            .onAppear {
                if let index = dayIndex, let session = plan.days[index].plannedSession {
                    exercises = session.exercises
                }
            }
        }
    }
    
    private func saveChanges() {
        guard let index = dayIndex else { return }
        plan.days[index].plannedSession?.exercises = exercises
    }
}
