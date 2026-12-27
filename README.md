# AURA Vlaams — Belgian Dutch (nl-BE) Live Voice & Comprehension Coach

Built specifically for learners in **Flanders (Belgium)** who can already speak a little Dutch, yet struggle to understand fast, colloquial **Vlaams / Tussentaal** in real-life places like the **market (*de markt*)**, **hospital (*het ziekenhuis*)**, **pharmacy (*de apotheek*)**, **bakery (*de bakker*)**, **municipality (*de gemeente*)**, and **trains/buses (*NMBS / De Lijn*)**.

---

## Why Existing Apps Fail in Flanders (Market Research Summary)
- **Duolingo, Babbel, Busuu, Memrise, Pimsleur:** Teach almost exclusively **Northern (Netherlands) Dutch** — faster staccato cadence, harsh guttural *G*, and NL words (*aardappelen, pinnen, tasje, recept, zorgverzekering*) that leave learners lost in Antwerp, Ghent, or Leuven.
- **Drops:** Flashcard nouns only; zero listening context or grammar.
- **NedBox (KU Leuven):** Excellent authentic VRT clips, but passive — no live speaking partner, no instant X-Ray contraction breakdown, and no spaced-repetition listening loop.
- **Talkpal / Langua:** AI chat defaults to Northern Dutch without a *Tussentaal ↔ Standaardnederlands* decoder or visual situational boards.

## How AURA Vlaams Solves It
1. **Dual-Mode Live Voice Agent (`nl-BE`):**
   - **Works 100% Out of the Box (Offline-Capable):** Native Android `TextToSpeech` (`nl-BE` voice preference + live word-by-word `onRangeStart` highlighting), `SpeechRecognizer` (`nl-BE`), and an intelligent built-in Flemish Q&A & roleplay coach (`OfflineVlaamsAgent`).
   - **Optional Gemini Live Audio & AI Studio:** Paste your own Gemini API key locally to unlock unlimited free discussions via **Gemini 2.5 Flash** (`generateContent`) and real-time bidirectional PCM audio streaming (**Gemini Live API `BidiGenerateContent` WebSocket** with `AcousticEchoCanceler` & barge-in interruption).
2. **4 Comprehension Algorithms (`lib/core/algorithms/`):**
   - **FSRS-5 Listening Memory Scheduler (`FsrsEngine`):** Schedules acoustic chunks at 90% target retrievability using stability, difficulty, and forgetting-curve math.
   - **Tussentaal Acoustic X-Ray Decoder (`TussentaalDecoder`):** Automatically detects & expands spoken Belgian reductions (*wa doedegij → wat doe jij*, *das → dat is*, *hebde → heb jij*, *ne/nen*, *ge zijt*, *sebiet*) and splits sentences into prosodic breath groups.
   - **Vandergrift Adaptive Scaffolding (`ScaffoldingEngine`):** Dynamically adjusts speed (`0.68x–1.10x`) and *Tussentaal* level (`Klaar / Licht Vlaams / Echt Vlaams`), plus **3-Step Acoustic Zoom** (*1. Slow breath chunks → 2. Clear Standard Dutch → 3. Authentic Flemish*).
   - **Phonetically Forgiving Intent Matcher (`IntentMatcher`):** Understands beginner/broken Dutch or English mix (*patatten ↔ aardappelen*).
3. **Interactive Visual Scene Boards & Sound Lab (`lib/ui/widgets/`):**
   - Custom vector scenes for Market produce/scales/Bancontact, Hospital anatomical symptom map + mutualiteit sticker, Pharmacy eID/fridge, Bakery, Municipality, and NMBS/De Lijn.
   - Soft Flemish *G* vs. Harsh Northern *G* airflow visualization and a 6-axis Belgian comprehension mastery radar.

---

## Verification & Building the Android APK
All pure-Dart core algorithms, corpus graphs, FSRS math, Tussentaal decoding, and offline agent behaviors run directly on Dart SDK (`dart analyze` + `dart run tool/verify_core.dart`), and the full Flutter test + release APK pipeline is defined in `.github/workflows/build-android.yml` (`ubuntu-latest`, Java 17, Flutter stable).
