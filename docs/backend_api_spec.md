# Coachy Backend API Specification

## Overview

A Coachy backend API felelős a felhasználói adatok szinkronizálásáért, az LLM kérések kezeléséért (proxy), valamint a hosszú távú statisztikák tárolásáért.

**Tech Stack javaslat**: FastAPI (Python) vagy Node.js + Express  
**Database**: PostgreSQL (Supabase/Vercel Postgres)  
**Hosting**: Vercel vagy Railway  
**Auth**: Firebase Auth vagy Supabase Auth

---

## API Endpoints

### Authentication

**POST** `/api/auth/register`
```json
Request:
{
  "email": "user@example.com",
  "password": "securepassword",
  "name": "Zoltán"
}

Response:
{
  "userId": "uuid",
  "token": "jwt_token",
  "refreshToken": "refresh_token"
}
```

**POST** `/api/auth/login`
```json
Request:
{
  "email": "user@example.com",
  "password": "securepassword"
}

Response:
{
  "userId": "uuid",
  "token": "jwt_token",
  "refreshToken": "refresh_token"
}
```

---

### User Profile

**GET** `/api/profile`
```json
Headers: Authorization: Bearer <token>

Response:
{
  "userId": "uuid",
  "name": "Zoltán",
  "birthYear": 2004,
  "heightCm": 173,
  "weightKg": 61.0,
  "goals": {
    "primary": "muscle_building",
    "targetDaysPerWeek": 4
  },
  "equipment": ["dumbbells", "pull_up_bar"],
  "injuries": [],
  "preferences": {
    "coachTone": "motivating",
    "detailLevel": "balanced"
  }
}
```

**PUT** `/api/profile`
```json
Request:
{
  "name": "Zoltán",
  "weightKg": 62.0,
  "goals": { ... }
}

Response:
{
  "success": true,
  "profile": { ... }
}
```

---

### Session Logs

**POST** `/api/sessions`
```json
Request:
{
  "date": "2026-02-09T15:30:00Z",
  "sessionType": "strength",
  "category": "upper_pull",
  "exercises": [
    {
      "name": "Húzódzkodás",
      "sets": [
        { "reps": 8, "weight": null, "rpe": 7 }
      ]
    }
  ],
  "overallRpe": 7,
  "painLevel": 1,
  "mood": "good",
  "notes": "Jó edzés"
}

Response:
{
  "sessionId": "uuid",
  "success": true
}
```

**GET** `/api/sessions?startDate=2026-02-01&endDate=2026-02-09`
```json
Response:
{
  "sessions": [
    {
      "sessionId": "uuid",
      "date": "2026-02-09T15:30:00Z",
      "category": "upper_pull",
      ...
    }
  ],
  "total": 15
}
```

---

### Weekly Plans

**POST** `/api/plans/generate`
```json
Request:
{
  "weekStart": "2026-02-10",
  "phase": "build",
  "readinessScore": 75,
  "recentSessions": [ ... ]
}

Response:
{
  "plan": {
    "weekStart": "2026-02-10",
    "phase": "build",
    "days": [
      {
        "date": "2026-02-10",
        "dayType": "training",
        "plannedSession": { ... }
      }
    ]
  }
}
```

**GET** `/api/plans/current`
```json
Response:
{
  "plan": { ... },
  "weekNumber": 4,
  "completionRate": 0.75
}
```

---

### LLM Proxy (Server-side)

**POST** `/api/llm/chat`
```json
Request:
{
  "message": "Hogyan javítsam a húzódzkodásom?",
  "context": {
    "userGoals": ["muscle_building"],
    "injuries": [],
    "equipment": ["pull_up_bar"]
  }
}

Response:
{
  "reply": "A húzódzkodás javításához...",
  "tokensUsed": 150
}
```

**POST** `/api/llm/workout`
```json
Request:
{
  "profile": { ... },
  "readiness": { ... },
  "recentSessions": [ ... ]
}

Response:
{
  "session": {
    "type": "strength",
    "category": "upper_pull",
    "exercises": [ ... ]
  }
}
```

---

### Analytics

**GET** `/api/analytics/summary?period=month`
```json
Response:
{
  "period": "2026-02",
  "totalSessions": 16,
  "totalSets": 192,
  "avgRpe": 7.2,
  "categoriesBreakdown": {
    "upper_pull": 5,
    "upper_push": 5,
    "lower": 6
  },
  "volumeTrend": "increasing",
  "strengthProgress": {
    "Húzódzkodás": {
      "startReps": 6,
      "currentReps": 8,
      "improvement": "+33%"
    }
  }
}
```

---

## Database Schema (PostgreSQL)

### users
```sql
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) UNIQUE NOT NULL,
  name VARCHAR(100),
  created_at TIMESTAMP DEFAULT NOW(),
  last_login TIMESTAMP
);
```

### profiles
```sql
CREATE TABLE profiles (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  birth_year INT,
  height_cm INT,
  weight_kg DECIMAL(5,2),
  primary_goal VARCHAR(50),
  target_days_per_week INT,
  equipment JSONB,
  injuries JSONB,
  preferences JSONB,
  updated_at TIMESTAMP DEFAULT NOW()
);
```

### session_logs
```sql
CREATE TABLE session_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  date TIMESTAMP NOT NULL,
  session_type VARCHAR(50),
  category VARCHAR(50),
  exercises JSONB,
  overall_rpe INT,
  pain_level INT,
  mood VARCHAR(20),
  notes TEXT,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_session_user_date ON session_logs(user_id, date DESC);
```

### weekly_plans
```sql
CREATE TABLE weekly_plans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  week_start DATE NOT NULL,
  phase VARCHAR(20),
  phase_reason TEXT,
  days JSONB,
  completion_rate DECIMAL(3,2),
  created_at TIMESTAMP DEFAULT NOW()
);
```

### readiness_entries
```sql
CREATE TABLE readiness_entries (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  date TIMESTAMP NOT NULL,
  sleep_quality INT,
  sleep_hours DECIMAL(3,1),
  energy_level INT,
  muscle_soreness INT,
  motivation INT,
  readiness_score INT,
  recommendation VARCHAR(20),
  health_snapshot JSONB,
  created_at TIMESTAMP DEFAULT NOW()
);
```

---

## Security

- **JWT tokens** with 1h expiry, refresh tokens 30 days
- **Rate limiting**: 100 req/min per user
- **HTTPS only**
- **API key rotation** for LLM proxy
- **HealthKit data**: Never store raw data, only aggregated metrics
- **GDPR compliance**: User data export & deletion endpoints

---

## Sync Strategy

iOS app uses **local-first** architecture:
1. All data stored in SwiftData (offline-first)
2. Background sync every 15 minutes when connected
3. Conflict resolution: last-write-wins for profile, merge for sessions
4. Sync status indicator in app

---

## Future: Real-time Features (V2)

- WebSocket connection for live coach chat
- Push notifications for workout reminders
- Multi-device sync with instant updates
