#!/bin/bash
set -e

NOTES="${1:-Nová verzia Home Tasks (nový dizajn, profilové farby, widgety a odmeny)}"
BUILD_NUM=$(git rev-list --count HEAD 2>/dev/null || echo 1)

if [ -f "testers.txt" ]; then
  TESTERS=$(tr -d '\r\n' < testers.txt)
else
  TESTERS="sdurcek@gmail.com,mirka.hurbanova@gmail.com,durcekovajulka@gmail.com,durcekovalili@gmail.com"
fi

echo "🔨 Kompilujem release APK (build #$BUILD_NUM)..."
flutter build apk --release --build-number="$BUILD_NUM"

echo "🚀 Odosielam APK cez Firebase App Distribution..."
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app 1:610139372215:android:da066812a4ba0f13c02b32 \
  --testers "$TESTERS" \
  --release-notes "$NOTES"

echo "✅ Hotovo! Nová verzia bola odoslaná na e-maily celej rodine."