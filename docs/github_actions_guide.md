# Coachy - Telepítés GitHub Actions segítségével (Mac nélkül)

Ez a módszer lehetővé teszi, hogy Windows-ról is telepítsd a saját iOS appodat anélkül, hogy lenne Mac-ed. A GitHub ingyenes "felhő Mac"-jét használjuk a fordításra.

## 🚀 1. Előkészületek (Egyszer kell megcsinálni)

### a) GitHub Repository létrehozása
1.  [Regisztrálj/Jelentkezz be GitHub-ra](https://github.com/).
2.  Hozz létre egy **új Repository-t** (lehet Private is).
3.  Töltsd fel a `Coachy` mappa teljes tartalmát a repo-ba.
    -   Ha nem használsz `git` parancssort: Használd a [GitHub Desktop-ot](https://desktop.github.com/).
    -   Húzd be a `Coachy` mappát.
    -   "Commit to main" & "Push origin".

### b) Sideloadly telepítése
Ez fogja aláírni és telepíteni az appot a telefonodra.
1.  Töltsd le és telepítsd: [Sideloadly (Windows 64-bit)](https://sideloadly.io/).
2.  Lehet, hogy kéri az iTunes/iCloud telepítését (nem a Microsoft Store verziót!). Linkek a Sideloadly oldalán vannak.

---

## 🛠️ 2. A Fordítás (Build) Folyamata

Amint feltöltöd (Push) a kódot a GitHub-ra, elindul a folyamat:

1.  Nyisd meg a GitHub-on a repo-dat.
2.  Kattints az **Actions** fülre fönt.
3.  Látni fogsz egy futó folyamatot: `Build iOS App`.
4.  Kattints rá, és nézd, ahogy dolgozik (kb. 3-5 perc).
5.  Ha végzett (zöld pipa ✅):
    -   Görgess le az oldal aljára az **Artifacts** szekcióhoz.
    -   Kattints a `Coachy-Unsigned-IPA` linkre.
    -   Letölt egy `.zip` fájlt. Csomagold ki, benne lesz a `Coachy.ipa`.

_(Megjegyzés: Ez az `.ipa` fájl még "unsigned", azaz nem lehet csak úgy telepíteni. Alá kell írni a saját Apple ID-ddal.)_

---

## 📲 3. Telepítés a telefonra (Sideloadly)

1.  Csatlakoztasd az iPhone-odat USB-vel a géphez.
2.  Nyisd meg a **Sideloadly**-t.
3.  Húzd be a letöltött **Coachy.ipa** fájlt a Sideloadly ablakába.
4.  Add meg az **Apple ID-dat** (email cím) az "Apple account" mezőben.
5.  Kattints a **Start** gombra.
6.  Ha kéri a jelszót, add meg (az Apple szervereivel kommunikál, biztonságos).
    -   *Tipp: Ha félsz megadni a fő jelszavadat, csinálhatsz egy "App-Specific Password"-öt az appleid.apple.com oldalon, vagy egy külön "fejlesztői" Apple ID-t.*
7.  Várd meg a "Done" üzenetet.

**Kész! Az app ott van a telefonodon!** 🎉

---

## ⚠️ Fontos tudnivalók

-   **"Untrusted Developer" hiba:** Amikor először elindítod az appot a telefonon, hibaüzenetet kapsz.
    -   Megoldás: `Beállítások` → `Általános` → `VPN és eszközfelügyelet` (vagy `Profilok`).
    -   Kattints a saját email címedre, és nyomj a "Megbízás" (Trust) gombra.
-   **7 napos limit:** Az ingyenes Apple ID-val aláírt appok 7 napig működnek. Utána újra le kell futtatnod a Sideloadly-t (az adataid megmaradnak, csak "frissíteni" kell az aláírást).
-   **Push Notification / iCloud**: Ezek a funkciók ingyenes fiókkal korlátozottan működnek.

---

### Hibaelhárítás

Ha a GitHub Actions "piros" (fail):
-   Nézd meg a logokat (`Build App` lépés).
-   Lehet, hogy hiányzik egy fájl vagy rossz a generált `project.yml`.
-   Szólj nekem, és javítom a scriptet!
