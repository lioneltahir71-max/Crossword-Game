@echo off
REM Build the release APK on Windows (needs Flutter SDK + Android SDK installed).
cd /d %~dp0
call flutter create --platforms=android --org com.tahir --project-name who_asked_that .
call flutter pub get
call flutter test
call flutter build apk --release
copy build\app\outputs\flutter-apk\app-release.apk WHO_ASKED_THAT_Armaan_Birthday_Special.apk
echo APK ready: %cd%\WHO_ASKED_THAT_Armaan_Birthday_Special.apk
pause
