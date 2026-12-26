#!/usr/bin/env bash
# Installs the release APK on the running emulator, opens the game twice and
# saves the crash log and screenshots to diagnostics/.
set -x
OUT=diagnostics
mkdir -p "$OUT"
PKG=com.teknolojix.kelime_rotalari
adb logcat -c
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 45
adb exec-out screencap -p > "$OUT/launch1.png"
adb shell pidof $PKG > "$OUT/pid1.txt" || echo "NOT RUNNING" > "$OUT/pid1.txt"
adb shell am force-stop $PKG
adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
sleep 30
adb exec-out screencap -p > "$OUT/launch2.png"
adb shell pidof $PKG > "$OUT/pid2.txt" || echo "NOT RUNNING" > "$OUT/pid2.txt"
adb logcat -d > "$OUT/logcat_full.txt"
grep -E "FATAL|AndroidRuntime|flutter|Ads|ads:|UserMessaging|Process: $PKG|Exception|beginning of crash" "$OUT/logcat_full.txt" > "$OUT/logcat_filtered.txt" || true
adb shell dumpsys package $PKG | grep -iE "versionName|versionCode" > "$OUT/version.txt" || true
exit 0
