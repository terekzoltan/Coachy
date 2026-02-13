import SwiftUI
import SwiftData

struct ChatView: View {
    @EnvironmentObject var healthKitManager: HealthKitManager
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]
    
    @StateObject private var llmService = LLMService()
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            if messages.isEmpty {
                                emptyState
                            } else {
                                ForEach(messages) { message in
                                    MessageBubble(message: message)
                                        .id(message.id)
                                }
                            }
                            
                            if isLoading {
                                HStack {
                                    ProgressView()
                                    Text("Coach gondolkodik...")
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                            }
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .onChange(of: messages.count) { _, _ in
                        withAnimation {
                            proxy.scrollTo(messages.last?.id, anchor: .bottom)
                        }
                    }
                }
                
                Divider()
                
                // Input
                HStack(spacing: 12) {
                    TextField("Kérdezz bármit...", text: $inputText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(1...4)
                    
                    Button {
                        sendMessage()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(inputText.isEmpty ? .gray : .orange)
                    }
                    .disabled(inputText.isEmpty || isLoading)
                }
                .padding()
            }
            .navigationTitle("Coach")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            askAboutRecovery()
                        } label: {
                            Label("Regeneráció tippek", systemImage: "bed.double.fill")
                        }
                        
                        Button {
                            askAboutNutrition()
                        } label: {
                            Label("Táplálkozás tanácsok", systemImage: "fork.knife")
                        }
                        
                        Button {
                            explainLastWorkout()
                        } label: {
                            Label("Utolsó edzés magyarázata", systemImage: "dumbbell.fill")
                        }
                        
                        Divider()
                        
                        Button(role: .destructive) {
                            messages.removeAll()
                        } label: {
                            Label("Beszélgetés törlése", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        VStack(spacing: 24) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 64))
                .foregroundColor(.orange)
            
            Text("Beszélj a Coach-al")
                .font(.title2.bold())
            
            Text("Kérdezz bármit az edzésről, regenerációról vagy táplálkozásról")
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            VStack(alignment: .leading, spacing: 12) {
                QuickQuestionButton(text: "Hogyan javítsam a húzódzkodásom?") {
                    inputText = "Hogyan javítsam a húzódzkodásom?"
                }
                
                QuickQuestionButton(text: "Mikor növeljem a súlyt?") {
                    inputText = "Mikor növeljem a súlyt?"
                }
                
                QuickQuestionButton(text: "Miért fáj a térdem?") {
                    inputText = "Miért fáj a térdem?"
                }
            }
        }
        .padding()
    }
    
    // MARK: - Send Message
    
    private func sendMessage() {
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        let userMessage = ChatMessage(role: .user, content: inputText)
        messages.append(userMessage)
        
        let question = inputText
        inputText = ""
        isLoading = true
        
        Task {
            // Build context from profile
            var context: [String] = []
            
            if let profile = profiles.first {
                context.append("Cél: \(profile.primaryGoal.displayName)")
                context.append("Eszközök: \(profile.availableEquipment.map { $0.displayName }.joined(separator: ", "))")
                
                let activeInjuries = profile.injuries.filter { $0.isActive }
                if !activeInjuries.isEmpty {
                    context.append("Sérülések: \(activeInjuries.map { $0.area.displayName }.joined(separator: ", "))")
                }
            }
            
            let response = await llmService.chat(message: question, context: context)
            
            let assistantMessage = ChatMessage(role: .assistant, content: response)
            messages.append(assistantMessage)
            isLoading = false
        }
    }
    
    // MARK: - Quick Actions
    
    private func askAboutRecovery() {
        inputText = "Milyen tippeket adhatsz a jobb regenerációhoz?"
        sendMessage()
    }
    
    private func askAboutNutrition() {
        inputText = "Mit egyek izomépítéshez?"
        sendMessage()
    }
    
    private func explainLastWorkout() {
        inputText = "Magyarázd el az utolsó edzésemet, miért volt jó vagy rossz?"
        sendMessage()
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.role == .user {
                Spacer()
            }
            
            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .padding(12)
                    .background(message.role == .user ? Color.orange : Color(.secondarySystemGroupedBackground))
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .cornerRadius(16)
                
                Text(message.timestamp, format: .dateTime.hour().minute())
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: 280, alignment: message.role == .user ? .trailing : .leading)
            
            if message.role == .assistant {
                Spacer()
            }
        }
    }
}

// MARK: - Quick Question Button

struct QuickQuestionButton: View {
    let text: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: "lightbulb.fill")
                    .foregroundColor(.orange)
                Text(text)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "arrow.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
    }
}

// MARK: - Chat Message Model

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: Role
    let content: String
    let timestamp = Date()
    
    enum Role {
        case user
        case assistant
    }
}

#Preview {
    ChatView()
        .environmentObject(HealthKitManager())
        .modelContainer(for: UserProfile.self)
}
