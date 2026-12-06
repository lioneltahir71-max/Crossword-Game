# Build & QA Report — WHO ASKED THAT ARMAAN?

## Build status (honest)

| Item | Status |
| --- | --- |
| Android APK | **Not compiled here.** The build sandbox blocks the Flutter SDK, Android SDK, Gradle and pub.dev downloads. No APK was produced or claimed. |
| Flutter source | Complete, build-ready. Includes a GitHub Actions workflow that runs `flutter analyze`, `flutter test`, and `flutter build apk --release` and uploads `WHO_ASKED_THAT_Armaan_Birthday_Special.apk`. |
| `flutter analyze` / `flutter test` | **Not run here** (no SDK). The code was reviewed by hand. The first CI run is the real compile check. If anything fails, the Actions log names the file and line. |
| Interactive preview (web) | Built and tested end-to-end in headless Chrome. It uses the same questions, crossword layout, rules and poster layouts as the Flutter app. |

## Implemented

* Splash → menu (PLAY/CONTINUE, NEW GAME with confirmation, MY JOURNEY, best score, sound/music/help) → intro → tutorial (saved once) → gameplay → reveal → victory → results → puzzle journey → hint journey (only if hints were used) → experience → experience poster → share hub → birthday surprise.
* 11 questions in one database (`lib/data/game_data.dart`). Tahir's updated question is used everywhere.
* Deterministic 11×11 crossword with 51 cells and 11 intersections. It is validated at startup for letter conflicts, accidental words and connectivity.
* Custom keyboard. Tapping a crossing twice switches between Across and Down. Locked letters are skipped. Backspace and previous/next navigation work. Pinch-to-zoom keeps the selected word centered.
* Scoring: +100 per name with no duplicates. A wrong attempt counts only when a full wrong name is entered. Streak, best streak, active time (pauses when the app goes to the background or a popup opens) and best score are tracked.
* Hint wand: Armaan answers the friend's question to reveal one letter. The answer, question ID, friend, letter, position and order are saved. Hint answers stay private and never appear on public posters.
* Persistence (shared_preferences): game state, settings, tutorial, hint history, experience draft and submission, tweet text, and the latest completed journey.
* Three real PNG posters drawn with `dart:ui` Canvas: result 1080×1350, puzzle 1440×(dynamic) with an optional 2-part split, and experience 1080×(≥1350, dynamic, exact text).
* Gallery saving uses a Kotlin MediaStore channel to `Pictures/Who Asked That/`. Android 9 and below fall back to a runtime permission. Success shows only after the file is written. Errors offer Retry or Share.
* Share sheet (share_plus), Copy Tweet, Share on X (intent, manually posted), and an Open Birthday Post button that stays hidden until `originalPostUrl` is set.
* Original art, music and SFX, all bundled offline. Fonts: Lilita One and Nunito (OFL).
* "Designed & Developed by TAHIR" appears on the splash, menu and birthday surprise screens.
* Debug-only preview shortcuts use `kDebugMode`, so they are compiled out of release.

## Tested (web preview, headless Chrome)

* Full automated playthrough covering a wrong answer, a hint, all 11 reveals, victory, results, posters (downloaded as real PNG files), review list, hint journey, a long Hinglish+emoji experience, the share hub, the celebration, and a page reload. Score, wrong, hint and best values persisted correctly.
* Layout audit on 360×640, 360×800, 393×852 and 412×915 across 20 screen and popup states. It checks for text outside the screen, clipped text, overlapping controls, text over text, and text hidden under images. **0 issues after fixes.** Fixed along the way: buttons off-screen on 360×640 (intro, results, celebration), victory text over the question banner, popup heading clipping, an empty reveal question (duplicate id), and the intro star overlapping the heading.

## Known limitations / manual steps

1. Build the APK through the GitHub Actions workflow or `build_apk.sh`/`.bat`, then install it on a phone and test it once.
2. X can't auto-attach images to a prefilled post. The flow is: Download → Copy tweet → Open X → attach the images.
3. `originalPostUrl` is empty because no link was supplied. No friend X handles were supplied, so none are included.
4. The release APK uses Flutter's default signing. That's fine for sideloading but not for the Play Store.
5. Profile pictures were cropped from the supplied screen recording. The 512px in-app versions and the 3840px "4K" versions were AI-upscaled (Real-ESRGAN x4plus). Detail comes from a ~400px source, so very fine texture is reconstructed rather than original.
