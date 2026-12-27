# AURA Vlaams — Belgian Dutch (`nl-BE`) Live Voice & Comprehension Coach

Built specifically for learners in **Flanders (Belgium)** who can already speak a little Dutch, yet struggle to understand fast, colloquial **Vlaams / Tussentaal** in real-life places like the **market (*de markt*)**, **hospital (*het ziekenhuis*)**, **pharmacy (*de apotheek*)**, **bakery (*de bakker*)**, **municipality (*de gemeente*)**, and **trains/buses (*NMBS / De Lijn*)**.

---

## Download Verified Signed Android APK
Anyone can download and install the release-signed Android APK directly from the **[Releases](https://github.com/aliaqib56/aura-vlaams/releases)** page:

1. Download **`AURA-Vlaams-release.apk`** and **`SHA256SUMS.txt`** from the latest Release.
2. *(Optional integrity check in PowerShell / Linux)*:
   ```powershell
   Get-FileHash .\AURA-Vlaams-release.apk -Algorithm SHA256
   ```
   Confirm the hash matches `SHA256SUMS.txt`.
3. Install on Android (enable *Install unknown apps* for your file manager during installation, then turn it back off).
4. Inside **AURA Vlaams → Aura**, tap **Android nl-BE Stem Instellen** if your phone does not already have the free *Nederlands (België)* voice pack downloaded.

---

## Why Existing Apps Fail in Flanders
- **Duolingo, Babbel, Busuu, Memrise, Pimsleur:** Default to **Northern (Netherlands) Dutch** audio — faster cadence, hard throat *G*, and NL words (*aardappelen, pinnen, tasje, recept, zorgverzekering*) that leave learners lost in Antwerp, Ghent, or Leuven.
- **Drops:** Isolated noun flashcards with no listening comprehension or dialogue flow.
- **NedBox (KU Leuven):** Excellent authentic VRT clips, but passive — no live speaking agent, no instant *Tussentaal* X-Ray decoder, and no spaced-repetition listening loop.
- **Talkpal / Langua:** General AI chat without a Belgian *Tussentaal ↔ Standaardnederlands* decoder or visual situational scene boards.

## Key Features & Algorithms
1. **Dual-Mode Belgian Voice Agent (`nl-BE` + Optional Gemini Live):**
   - **Offline-Ready Immediately:** Native Android `TextToSpeech` (`nl-BE` preference + live word-by-word `onRangeStart` highlighting), `SpeechRecognizer` (`nl-BE`), and an intelligent built-in Flemish Q&A and roleplay coach (`OfflineVlaamsAgent`).
   - **Optional Gemini AI & Live Audio Studio:** Enter your own Gemini API key locally on-device to unlock unlimited free discussions (`gemini-2.5-flash`) and real-time bidirectional PCM audio streaming (**Gemini Live API `BidiGenerateContent` WebSocket** with hardware `AcousticEchoCanceler` and barge-in interruption).
2. **4 Comprehension Algorithms (`lib/core/algorithms/`):**
   - **FSRS-5 Listening Memory Scheduler (`FsrsEngine`):** Schedules acoustic listening chunks at 90% target retrievability using stability, difficulty, and forgetting-curve modeling.
   - **Tussentaal Acoustic X-Ray Decoder (`TussentaalDecoder`):** Detects and expands spoken Belgian contractions (*wa doedegij → wat doe jij*, *'t is → het is*, *hebde → heb jij*, *ne/nen*, *sebiet*) and segments sentences into prosodic breath groups.
   - **Vandergrift Adaptive Scaffolding (`ScaffoldingEngine`):** Dynamically calibrates speed (`0.68x`–`1.10x`) and *Tussentaal* register (`Klaar / Licht Vlaams / Echt Vlaams`), plus **3-Step Acoustic Zoom**.
   - **Phonetically Forgiving Intent Matcher (`IntentMatcher`):** Recognizes beginner/broken Dutch and Belgian equivalents (*patatten ↔ aardappelen*).
3. **Visual Scene Boards & Sound Lab (`lib/ui/widgets/`):**
   - Interactive custom vector boards for Market produce/scales/Bancontact, Hospital anatomical symptom map & mutualiteit sticker, Pharmacy eID/fridge, Bakery, Municipality, and NMBS/De Lijn.
   - Soft Flemish *G* vs. Harsh Northern *G* airflow diagram and 6-axis Belgian comprehension mastery radar.

---

## Privacy & Security
- Zero ads, zero analytics, zero trackers, and `usesCleartextTraffic="false"` (`network_security_config.xml`).
- Any optional Gemini API key is stored locally on your device only via `SharedPreferences` (`allowBackup="false"`) and sent only to Google's official HTTPS/WSS Gemini endpoints.
- All APKs built by [GitHub Actions](.github/workflows/build-android.yml) are compiled from clean source, tested, zipaligned, and verified with `apksigner` using a permanent private release keystore kept off-repo.
