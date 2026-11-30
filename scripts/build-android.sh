#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm run build
mkdir -p guest
cp -R dist/. guest/
flutter pub get
flutter analyze lib
dart tool/check_games.dart
flutter test test/flutter_lounge_test.dart
flutter build apk --release
out=build/android
mkdir -p "$out"
apk=build/app/outputs/flutter-apk/app-release.apk
bt="${ANDROID_HOME:?}/build-tools/${BUILD_TOOLS_VERSION:-35.0.0}"
if [[ -f "$out/debug.keystore" ]]; then
  "$bt/apksigner" sign --ks "$out/debug.keystore" --ks-pass pass:android --out "$out/majlis.apk" "$apk"
else
  cp "$apk" "$out/majlis.apk"
fi
"$bt/apksigner" verify "$out/majlis.apk"
