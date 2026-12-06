# WHO ASKED THAT ARMAAN? — Armaan's Birthday Special

Guess-the-friend crossword game for Android (Flutter). Fully offline.
**Designed & Developed by Tahir.**

## Get the APK (easiest — no install needed, free)

1. Create a new **private** repository on GitHub and upload everything in this folder
   (including the hidden `.github` folder).
2. Open the repo → **Actions** tab → "Build Android APK" runs automatically
   (or click **Run workflow**).
3. When it turns green (~8–12 min), open the run → **Artifacts** →
   download `WHO_ASKED_THAT_Armaan_Birthday_Special` → unzip → install the `.apk`.

The workflow runs `flutter analyze`, `flutter test` and `flutter build apk --release`.
If a step fails, the log shows the exact file and line.

## Build on your own computer

Requirements: Flutter SDK (stable), Android SDK / Android Studio, Java 17.

```bash
./build_apk.sh            # macOS / Linux
build_apk.bat             # Windows
```

This runs `flutter create` (only adds the missing Gradle files — never overwrites
`lib/`, `MainActivity.kt`, the manifest or icons), then tests and builds:
`WHO_ASKED_THAT_Armaan_Birthday_Special.apk`.

The release APK is signed with Flutter's default debug key, which is fine for
sharing directly with Armaan (sideload install). For Play Store you'd add your own keystore.

## Configure

`lib/data/game_data.dart` is the **single question database** — questions, friend names,
crossword positions, `@HBDARMAAN`, and `originalPostUrl`
(paste the birthday post link there to show the "Open Birthday Post" button).

## Project structure

| Path | What |
| --- | --- |
| `lib/data/game_data.dart` | 11 questions, answers, layout, config |
| `lib/engine/crossword.dart` | Builds + validates the crossword (conflicts, accidental words, connectivity) |
| `lib/state/app_state.dart` | Game rules, scoring, hints, persistence (shared_preferences) |
| `lib/screens/` | Splash, menu, intro, tutorial, gameplay, post-game journey, celebration |
| `lib/ui/` | Board/tiles, custom keyboard, buttons, popups, confetti/fireworks |
| `lib/export/posters.dart` | Real PNG posters drawn with `dart:ui` Canvas |
| `lib/services/` | Audio, gallery saving channel, share sheet, X intent |
| `android/.../MainActivity.kt` | Kotlin MediaStore saver → `Pictures/Who Asked That/` |
| `assets/` | Original art (webp), 12 PFPs, original audio, bundled fonts (OFL) |

## Rules

* +100 per correct friend, max 1100. Score can't be earned twice.
* Wrong attempt counted only when a full wrong name is entered.
* Hint: answer the friend's question → one letter revealed (answer saved privately; never put on public posters).
* Stars: ★★★ no hints and ≤2 wrong · ★★ ≤3 hints and ≤6 wrong · ★ otherwise.

## Credits

Fonts: Lilita One, Nunito (SIL Open Font License). All artwork, music and sound effects
were created for this project. Profile pictures supplied by the organiser.
