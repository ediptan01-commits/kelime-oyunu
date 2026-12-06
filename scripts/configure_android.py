#!/usr/bin/env python3
"""Adjust the Android project that `flutter create` generates.

* Shows "Kelime Bul" as the app name everywhere on the phone.
* Keeps the Google Play application ID of the published app. The ID is never
  shown to players, but changing it would make Play treat the game as a new app
  and existing players would stop receiving updates.
"""
import re
import sys
from pathlib import Path

APP_NAME = "Kelime Bul"
PLAY_APPLICATION_ID = "com.teknolojix.kelime_rotalari"

manifest = Path("android/app/src/main/AndroidManifest.xml")
gradle = Path("android/app/build.gradle.kts")

text = manifest.read_text(encoding="utf8")
text, labels = re.subn(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text, count=1)
if labels != 1:
    sys.exit("android:label not found in AndroidManifest.xml")
manifest.write_text(text, encoding="utf8")

text = gradle.read_text(encoding="utf8")
text, ids = re.subn(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{PLAY_APPLICATION_ID}"', text, count=1)
if ids != 1:
    sys.exit("applicationId not found in build.gradle.kts")
gradle.write_text(text, encoding="utf8")

print(f"Android label: {APP_NAME}; application ID: {PLAY_APPLICATION_ID}")
