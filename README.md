# Coachy - Workout Agent App

Személyre szabott LLM-alapú edzéstervező iOS app.

## Tech Stack
- **iOS:** Swift 5.9+ / SwiftUI
- **Storage:** SwiftData
- **Health:** HealthKit
- **LLM:** Gemini 3 Flash via OpenRouter
- **Backend:** TBD (FastAPI/Node)

## Project Structure
```
Coachy/
├── App/
│   └── CoachyApp.swift
├── Models/
│   ├── UserProfile.swift
│   ├── SessionLog.swift
│   ├── WeeklyPlan.swift
│   ├── Readiness.swift
│   └── HealthMetrics.swift
├── Views/
│   ├── Onboarding/
│   ├── Home/
│   ├── Session/
│   ├── WeeklyPlan/
│   └── Settings/
├── Services/
│   ├── HealthKitManager.swift
│   ├── LLMService.swift
│   └── WorkoutEngine.swift
└── Resources/
    └── Info.plist
```

## Requirements
- iOS 17.0+
- Xcode 15.0+
- Apple Developer account (for HealthKit)

## Setup
1. Open `Coachy.xcodeproj` in Xcode
2. Enable HealthKit capability
3. Configure signing & capabilities
4. Build & run
