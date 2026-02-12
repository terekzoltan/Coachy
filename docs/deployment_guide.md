# Coachy Deployment Guide (Windows Users)

A **Coachy** app egy **natív iOS alkalmazás**, amely **Swift és SwiftUI** technológiákkal készült. Az Apple fejlesztői ökoszisztémája miatt egy Mac számítógép (vagy Mac szerver) elengedhetetlen a fordításhoz és telepítéshez.

## 🚀 1. Hogyan működik a telepítés?

Az iOS appok `.ipa` (application bundle) formátumúak, amit csak **Xcode**-ban (az Apple fejlesztői környezete) lehet lefordítani. Ez a szoftver **KIZÁRÓLAG macOS** rendszeren fut.

Íme a lehetőségeid, ha Windows-on vagy:

### A. Van saját/kölcsön Mac-ed 🖥️ (Ajánlott)
Ha van a közeledben egy MacBook, Mac mini vagy iMac:
1.  Telepítsd az [Xcode-ot](https://developer.apple.com/xcode/) (ingyenes).
2.  Másold át a `Coachy` mappát a Mac-re.
3.  Nyisd meg az Xcode-ot → `File` → `New` → `Project` → `iOS App`.
4.  Nevezd el: `Coachy`, Interface: `SwiftUI`, Language: `Swift`.
5.  Húzd be a fájlokat az Xcode projektbe a Finder-ből.
6.  Csatlakoztasd az iPhone-odat USB-vel.
7.  Válaszd ki az iPhone-t célként fönt.
8.  Nyomd meg a **Play (▶)** gombot vagy `Cmd+R`.
9.  Az app települ a telefonodra és fut!

### B. Mac bérlés a felhőben (Legolcsóbb) ☁️
Ha nincs Mac-ed, bérelhetsz egyet online pár órára (kb. $1-$3/óra).
-   **Szolgáltatók**: [MacInCloud](https://www.macincloud.com/), [MacStadium](https://www.macstadium.com/), [Scaleway](https://www.scaleway.com/).
-   **Folyamat**:
    1.  Regisztrálsz és kapsz távoli asztal hozzáférést egy Mac-hez.
    2.  Feltöltöd a kódodet (pl. GitHub-on vagy Google Drive-on keresztül).
    3.  Lefuttatod az Xcode-ot a felhős Mac-en.
    4.  Létrehozol egy `.ipa` fájlt (Archive).
    5.  Telepíted az `.ipa`-t a telefonodra (lásd lentebb: Sideloading).

### C. Virtuális Gép (VMware / VirtualBox) 💻 (Technikás)
Windows-on futtathatsz macOS-t virtuális gépben.
-   **Előny**: Ingyenes (ha van erős géped).
-   **Hátrány**: Lassú lehet, grafikus gyorsítás hiánya miatt az Xcode döcögős, és jogilag szürke zóna (Apple EULA).
-   **Kell**: Erős CPU (min. 4-6 mag), 16GB RAM, SSD.

---

## 📲 Hogyan tedd a telefonodra (Sideloading)?

Ha sikerült lefordítanod az appot (B vagy C opcióval) és van egy **.ipa** fájlod, akkor Windows-ról is telepítheted:

### 1. AltStore (Ingyenes, 7 naponta frissíteni kell)
A legnépszerűbb módszer saját appok telepítésére Windows-ról.
1.  Telepítsd az [AltServer-t Windows-ra](https://altstore.io/).
2.  Csatlakoztasd a telefonod USB-vel (iTunes + iCloud szükséges).
3.  Telepítsd az AltStore appot a telefonra a tálca ikonról.
4.  Másold az `.ipa` fájlt a telefonra (pl. iCloud Drive).
5.  Nyisd meg az AltStore-t a telefonon, és a `My Apps` fülön add hozzá (+ gomb).

### 2. Sideloadly (Ingyenes)
Egyszerű Windows program `.ipa` telepítéshez.
1.  Töltsd le a [Sideloadly-t](https://sideloadly.io/).
2.  Csatlakoztasd a telefont.
3.  Húzd rá az `.ipa` fájlt.
4.  Add meg az Apple ID-dat (aláíráshoz kell).
5.  Start!

---

## ⚠️ Mi a helyzet a fejlesztői fiókkal?

-   **Ingyenes Apple ID**:
    -   Az app 7 napig működik a telefonon.
    -   7 nap után újra kell telepíteni/frissíteni (az adatok megmaradnak).
    -   Saját célra, tesztelésre tökéletes.
-   **Apple Developer Program ($99/év)**:
    -   Az app 1 évig működik újratelepítés nélkül.
    -   Használhatod a **TestFlight**-ot (könnyű megosztás másokkal).
    -   Felteheted az App Store-ba.

## Összefoglalva

Mivel a kódod **Swift/iOS**, a következő lépés mindenképpen egy **Mac környezet** (fizikai, felhős vagy virtuális) bevonása a fordításhoz (Build). Windows-on közvetlenül nem tudsz `.exe`-hez hasonlóan futtatható fájlt generálni iPhone-ra.
