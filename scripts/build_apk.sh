#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "=> Building final release APK for العثمانيون..."
flutter pub get
flutter build apk --release

mkdir -p dist
cp build/app/outputs/flutter-apk/app-release.apk dist/AlOthmaniyoun-release.apk

echo ""
echo "=> APK ready:"
ls -lh dist/AlOthmaniyoun-release.apk
sha256sum dist/AlOthmaniyoun-release.apk
