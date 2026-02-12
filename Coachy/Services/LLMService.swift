import Foundation
import SwiftUI

/// LLM integration via OpenRouter
@MainActor
class LLMService: ObservableObject {
    @AppStorage("llm_api_key") private var storedApiKey = ""
    
    private let baseURL = "https://openrouter.ai/api/v1/chat/completions"
    private let model = "google/gemini-flash-1.5"
    
    @Published var isLoading = false
    @Published var lastError: String?
    
    var apiKey: String {
        storedApiKey
    }
    
    // MARK: - Generate Workout Plan
    
    func generateWorkoutPlan(
        profile: UserProfile,
        readiness: ReadinessEntry,
        recentSessions: [SessionLog],
        healthMetrics: HealthMetricsSnapshot?
    ) async -> PlannedSession? {
        let prompt = buildWorkoutPrompt(
            profile: profile,
            readiness: readiness,
            recentSessions: recentSessions,
            healthMetrics: healthMetrics
        )
        
        let response = await sendMessage(prompt: prompt, systemPrompt: coachSystemPrompt)
        
        // Parse JSON response to PlannedSession
        guard let jsonData = response.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(PlannedSession.self, from: jsonData)
    }
    
    // MARK: - Chat
    
    func chat(message: String, context: [String] = []) async -> String {
        var fullPrompt = message
        if !context.isEmpty {
            fullPrompt = context.joined(separator: "\n\n") + "\n\nUser: " + message
        }
        
        return await sendMessage(prompt: fullPrompt, systemPrompt: coachSystemPrompt)
    }
    
    // MARK: - Exercise Suggestions
    
    func suggestExercises(
        category: SessionCategory,
        equipment: [Equipment],
        restrictions: [InjuryArea],
        count: Int = 5
    ) async -> [PlannedExercise] {
        let prompt = """
        Javasolj \(count) gyakorlatot a következő paraméterek alapján:
        Kategória: \(category.displayName)
        Elérhető eszközök: \(equipment.map { $0.displayName }.joined(separator: ", "))
        Korlátozások: \(restrictions.map { $0.displayName }.joined(separator: ", "))
        
        Formátum (JSON array):
        [{"name": "Gyakorlat neve", "targetSets": 3, "targetReps": "8-10", "notes": "opcionális"}]
        """
        
        let response = await sendMessage(prompt: prompt, systemPrompt: coachSystemPrompt)
        
        guard let jsonData = response.data(using: .utf8),
              let exercises = try? JSONDecoder().decode([PlannedExercise].self, from: jsonData) else {
            return []
        }
        
        return exercises
    }
    
    // MARK: - Core API Call
    
    private func sendMessage(prompt: String, systemPrompt: String) async -> String {
        guard !apiKey.isEmpty else {
            lastError = "API key hiányzik"
            return "Hiba: API key nincs beállítva"
        }
        
        isLoading = true
        defer { isLoading = false }
        
        let requestBody: [String: Any] = [
            "model": model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": prompt]
            ],
            "temperature": 0.7,
            "max_tokens": 1000
        ]
        
        guard let url = URL(string: baseURL),
              let jsonData = try? JSONSerialization.data(withJSONObject: requestBody) else {
            lastError = "Invalid request"
            return "Hiba: Invalid request"
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = jsonData
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                lastError = "API error: \((response as? HTTPURLResponse)?.statusCode ?? 0)"
                return "Hiba: API hívás sikertelen"
            }
            
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            let choices = json?["choices"] as? [[String: Any]]
            let message = choices?.first?["message"] as? [String: Any]
            let content = message?["content"] as? String ?? "Hiba: üres válasz"
            
            return content
            
        } catch {
            lastError = error.localizedDescription
            return "Hiba: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Prompts
    
    private var coachSystemPrompt: String {
        """
        Te egy személyre szabott edzéstervező coach vagy (Coachy app).
        Stílus: lényegretörő, példákkal, nem túl érzelgős.
        Nyelv: magyar.
        Alapelvek:
        - Biztonság: sérülés/fájdalom esetén konzervatív
        - Progresszió: max 10% volumen növelés/hét
        - Regeneráció: readiness figyelembevétele
        - Gyakorlatias: rövid, konkrét válaszok
        
        Ha JSON-t kérsz, CSAK a JSON-t add vissza, extra szöveg nélkül.
        """
    }
    
    private func buildWorkoutPrompt(
        profile: UserProfile,
        readiness: ReadinessEntry,
        recentSessions: [SessionLog],
        healthMetrics: HealthMetricsSnapshot?
    ) -> String {
        var prompt = """
        Generálj egy edzéstervet a következő paraméterek alapján:
        
        FELHASZNÁLÓ:
        Cél: \(profile.primaryGoal.displayName)
        Eszközök: \(profile.availableEquipment.map { $0.displayName }.joined(separator: ", "))
        Időkeret: \(profile.timePerSessionMin) perc
        
        """
        
        // Active injuries
        let activeInjuries = profile.injuries.filter { $0.isActive }
        if !activeInjuries.isEmpty {
            prompt += """
            SÉRÜLÉSEK/KORLÁTOZÁSOK:
            \(activeInjuries.map { "- \($0.area.displayName): \($0.severity.displayName)" }.joined(separator: "\n"))
            
            """
        }
        
        // Readiness
        prompt += """
        READINESS (ma):
        Score: \(readiness.readinessScore)/100
        Ajánlás: \(readiness.recommendation.displayName)
        Alvás: \(Int(readiness.sleepHours))h, minőség \(readiness.sleepQuality)/5
        Energia: \(readiness.energyLevel)/5
        Izomláz: \(readiness.muscleSoreness)/5
        
        """
        
        // Health metrics if available
        if let health = healthMetrics {
            prompt += """
            HEALTH ADATOK:
            Pulzus: \(health.restingHr.map { String(format: "%.0f bpm", $0) } ?? "N/A")
            Alvás: \(health.sleepMinutes.map { "\($0 / 60)h \($0 % 60)m" } ?? "N/A")
            
            """
        }
        
        // Recent sessions (last 3)
        if !recentSessions.isEmpty {
            prompt += """
            UTOLSÓ EDZÉSEK:
            \(recentSessions.prefix(3).map { session in
                "\(session.date.formatted(date: .abbreviated, time: .omitted)): \(session.category.displayName), RPE: \(session.overallRpe)/10"
            }.joined(separator: "\n"))
            
            """
        }
        
        prompt += """
        
        Generálj egy edzéstervet PlannedSession JSON formátumban:
        {
          "type": "strength|cardio|mixed|mobility",
          "category": "upper_pull|upper_push|lower|full_body|...",
          "focus": ["Fókusz terület 1", "Fókusz terület 2"],
          "durationMin": 30,
          "intensity": "low|moderate|high",
          "volumeMultiplier": 0.8,
          "exercises": [
            {"name": "Gyakorlat neve", "targetSets": 3, "targetReps": "8-10", "notes": null}
          ],
          "notes": "Coach megjegyzés a felhasználónak"
        }
        """
        
        return prompt
    }
}
