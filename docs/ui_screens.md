# Coachy iOS App - Képernyők áttekintése

> **Fontos**: Ez egy **natív iOS alkalmazás** (Swift/SwiftUI), nem weblap!  
> Futtatáshoz szükséges: Mac + Xcode + iOS szimulátor vagy fizikai iPhone

---

## 🖼️ Főbb képernyők

### 1. Onboarding (Első indítás)

**5 lépéses beállítási folyamat:**

#### Lépés 1: Cél kiválasztása
- 4 nagy kártya grid elrendezésben:
  - 💪 Izomépítés
  - 🔥 Fogyás
  - 🏃 Állóképesség
  - 🤸 Általános fitnesz
- Alul: Heti napok választás (2-3 / 4 / 5+)
- Narancssárga accent szín a kiválasztott kártyánál

#### Lépés 2: Eszközök
- Checklist minden eszközhöz (súlyzó, húzódzkodó rúd, gumiszalag stb.)
- Toggle-ök: "Van uszoda hozzáférésem", "Van kültéri edzési lehetőségem"

#### Lépés 3: Időbeosztás
- Edzés hossza: 20' / 30' / 45' / 60' / 90'
- Preferált időpont: Reggel / Délután / Este

#### Lépés 4: Sérülések
- Lista az aktív sérülésekről
- "Sérülés hozzáadása" gomb → modal sheet
- Ha nincs: zöld pajzs "Nincs bejelentett sérülés"

#### Lépés 5: Apple Health
- Piros szív ikon
- "Apple Health összekötése" gomb
- Privacy note: "🔒 Az adataid a telefonodon maradnak"

---

### 2. Home (Főoldal) - "Ma" tab

**Fejléc:**
```
Jó estét,
Zoltán
                        Vasárnap
                        Feb 9
```

**Readiness Check-in kártya** (ha még nincs ma):
```
☀️ Hogy érzed magad ma?

Gyors check-in a személyre szabott tervhez

[Check-in indítása] (narancssárga gomb)
```

**Mai edzés kártya** (ha van terv):
```
┌─────────────────────────────────────┐
│ Mai edzés                           │
│ Húzó izmok                      ⏱ 45'│
│                            Mérsékelt  │
├─────────────────────────────────────┤
│ • Húzódzkodás            3x6-8      │
│ • Evezés súlyzóval       3x10-12    │
│ • Face pull gumival      2x15       │
├─────────────────────────────────────┤
│ [▶ Indítás]    [Módosítás]          │
└─────────────────────────────────────┘
```

**Health Stats** (3 kis kártya egymás mellett):
```
❤️      👣        🌙
58      8k        7.5h
bpm     Lépés     Alvás
RHR
```

---

### 3. Heti terv - "Calendar" tab

**Fázis jelző:**
```
🔵 Építés fázis • Izomépítés fókusz        Volume: 100%
```

**Hét áttekintés** (7 kör egymás mellett):
```
H   K   Sz  Cs  P   Sz  V
🟢  🟢  ⚪  🟠  🟠  🟣  ⚪
✓   ✓   —   💪  💪  🧘  —
```
Színek: Zöld = kész, Narancs = edzés, Lila = aktív pihenő, Szürke = pihenő

**Napi kártyák** (scrollozható lista):
```
┌─────────────────────────────────────┐
│ Hétfő [MA] 🟠                   ✅  │
│ Edzés                               │
│ ─────────────────────────────────── │
│ 💪 Húzó izmok kategória    45 perc  │
│ • Húzódzkodás         3x6-8         │
│ • Evezés             3x10-12        │
│ • Face pull          2x15           │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Kedd                                │
│ Edzés                          💪   │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Szerda                              │
│ Pihenőnap                      🛏️   │
└─────────────────────────────────────┘
```

---

### 4. Coach - "Chat" tab

**Empty state:**
```
        💬

    Beszélj a Coach-al

Kérdezz bármit az edzésről,
regenerációról vagy táplálkozásról

┌─────────────────────────────────────┐
│ 💡 Hogyan javítsam a húzódzkodásom? →│
└─────────────────────────────────────┘
┌─────────────────────────────────────┐
│ 💡 Mikor növeljem a súlyt?          →│
└─────────────────────────────────────┘
┌─────────────────────────────────────┐
│ 💡 Miért fáj a térdem?              →│
└─────────────────────────────────────┘
```

**Chat view** (üzenetekkel):
```
                    ┌────────────────┐
                    │ Hogyan javítsam│
                    │ a húzódzkodásom?│
                    └────────────────┘
                           15:30

┌────────────────────────────────────┐
│ A húzódzkodás javításához próbálj ..│
│ 1. Negatív húzódzkodás: lassan ereszk│
│ 2. Segített változat gumival        │
│ 3. ...                              │
└────────────────────────────────────┘
15:31

[Kérdezz bármit...        ] [🔼]
```

---

### 5. Session (Aktív edzés) - Full screen modal

**Bemelegítés:**
```
        🏃

      Bemelegítés

    • 5 perc enyhe kardió
    • Ízületek bemozgatása
    • Dinamikus nyújtás

    [Kész, kezdhetjük]
```

**Gyakorlat tracking:**
```
━━━━━━━━━━━━━━━━━━ 4/12 szett (33%)

        Gyakorlat 1/3
        Húzódzkodás

┌─────────────────────────────────────┐
│ 1. ✅   8 reps × bodyweight    RPE 7│
│ 2. ✅   7 reps × bodyweight    RPE 8│
│ 3. 🟠   [Nyomj rá az adatok megadás] │
└─────────────────────────────────────┘

            [Következő ▶]
```

**Set input modal:**
```
        Szett #3

        Ismétlések: [____]
        Súly (kg):  [____]

        RPE: 7/10
        ▁▂▃▄▅▆▇████

        [Mentés]
```

---

### 6. Profil - "Person" tab

```
Alapadatok
  Név              Zoltán
  Születési év     2004
  Magasság         173 cm
  Súly             61.0 kg

Célok
  Fő cél           Izomépítés
  Heti napok       4
  Edzés hossza     45 perc

Eszközök
  ✓ Súlyzók
  ✓ Húzódzkodó rúd
  ✓ Gumiszalag
  ✓ Kültéri edzés

Sérülések
  ✅ Nincs aktív sérülés

Apple Health
  ✅ Összekötve
```

---

### 7. Beállítások - "Gear" tab

```
LLM Integráció
  OpenRouter API Key     ••••x7a2  →

Profil beállítások
  Profil szerkesztése              →
  Eszközök                         →
  Sérülések kezelése              →

Coach beállítások
  Stílus                Motiváló   →
  Részletesség          Kiegyensúlyozott →

Apple Health
  Összekötve                       ✓

Adatok
  Adatok exportálása               →
  Összes adat törlése (piros)      →

Alkalmazás
  Verzió                1.0.0
  GitHub                           →
```

---

## 🎨 Design rendszer

**Színek:**
- **Accent**: Orange (#FF9500) - gombok, highlight
- **Background**: White
- **Cards**: Light gray (#F2F2F7)
- **Text**: Dark gray (#1C1C1E)
- **Success**: Green (#34C759)
- **Error**: Red (#FF3B30)

**Typography:**
- **Title**: SF Pro Display Bold, 28pt
- **Headline**: SF Pro Text Semibold, 17pt
- **Body**: SF Pro Text Regular, 15pt
- **Caption**: SF Pro Text Regular, 13pt

**Spacing:**
- Card padding: 16pt
- Section spacing: 20pt
- Element spacing: 12pt

**Components:**
- Rounded corners: 12pt
- Shadows: subtle (0 2 8 rgba(0,0,0,0.1))
- Buttons: 44pt min height (iOS touch target)

---

## 📱 Hogyan nézd meg?

### Option 1: Xcode szimulátor (Mac szükséges)
1. Másold át a projektet Mac-re
2. Xcode → Open Project
3. Select iPhone simulator (pl. iPhone 15)
4. Cmd+R (Run)

### Option 2: Fizikai iPhone
1. Xcode-ban válaszd ki az eszközt
2. Signing & Capabilities → Team beállítása
3. Build → telepítés az eszközre

### Option 3: SwiftUI Preview (gyors)
- Xcode-ban nyisd meg bármelyik View fájlt
- Canvas panelben: "Resume" gomb
- Interaktív preview Windows nélkül is

---

**Jelenleg**: A kódok mind megvannak, de `.xcodeproj` fájl hiányzik (Windows-on nem lehet létrehozni).
