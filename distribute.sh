#!/bin/bash
set -e

NOTES="${1:-Nová verzia Home Tasks (nový dizajn, profilové farby, widgety a odmeny)}"

echo "🔨 Kompilujem release APK..."
flutter build apk --release

echo "🚀 Odosielam APK cez Firebase App Distribution..."
firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
  --app 1:610139372215:android:da066812a4ba0f13c02b32 \
  --testers "sdurcek@gmail.com,mirka.hurbanova@gmail.com,durcekovajulka@gmail.com,durcekovalili@gmail.com" \
  --release-notes "$NOTES"

echo "✅ Hotovo! Nová verzia bola odoslaná na e-maily celej rodine."
