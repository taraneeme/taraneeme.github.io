#!/bin/bash
# Puts the APK and the offline PC folder in out/
set -e
mkdir -p out
python3 tools/single.py site "/tmp/pc/Taraneem-PC"
(cd /tmp/pc && zip -qr "$GITHUB_WORKSPACE/out/Taraneem-PC-${VERSION}.zip" Taraneem-PC)
cp /tmp/app/app/build/outputs/apk/release/app-release.apk "out/Taraneem-${VERSION}.apk"
ls -la out
