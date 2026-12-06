#!/usr/bin/env bash
# Build the release APK on your own computer (needs Flutter SDK + Android SDK installed).
set -e
cd "$(dirname "$0")"
flutter create --platforms=android --org com.tahir --project-name who_asked_that .
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build apk --release
cp build/app/outputs/flutter-apk/app-release.apk WHO_ASKED_THAT_Armaan_Birthday_Special.apk
echo "APK ready: $(pwd)/WHO_ASKED_THAT_Armaan_Birthday_Special.apk"
