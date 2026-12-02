#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
npm run build
rm -rf guest
cp -R dist guest
flutter pub get
flutter analyze lib
dart tool/check_games.dart
flutter test test/flutter_lounge_test.dart
out=build/android
mkdir -p "$out"
bt="${ANDROID_HOME:?}/build-tools/${BUILD_TOOLS_VERSION:-35.0.0}"

build_release() {
  local name=$1
  shift
  flutter build apk --release "$@"
  local apk=build/app/outputs/flutter-apk/app-release.apk
  if [[ -f "$out/debug.keystore" ]]; then
    "$bt/apksigner" sign --ks "$out/debug.keystore" --ks-pass pass:android --out "$out/$name.apk" "$apk"
  else
    cp "$apk" "$out/$name.apk"
  fi
  "$bt/apksigner" verify "$out/$name.apk"
}

build_release majlis-arm64-v8a --target-platform=android-arm64
build_release majlis-armeabi-v7a --target-platform=android-arm
build_release majlis
