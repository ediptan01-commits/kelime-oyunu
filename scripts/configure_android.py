#!/usr/bin/env python3
"""Adjust the Android project that `flutter create` generates.

* Shows "Kelime Bul" as the app name everywhere on the phone.
* Keeps the Google Play application ID of the published app. The ID is never
  shown to players, but changing it would make Play treat the game as a new app
  and existing players would stop receiving updates.
* Sets up the daily reminder notifications (flutter_local_notifications):
  compile SDK 37, core library desugaring, the receivers that show scheduled
  notifications and bring them back after a restart, and the boot permission.
* Registers the AdMob app id and the internet permission for ads.
"""
import re
import sys
from pathlib import Path

APP_NAME = "Kelime Bul"
PLAY_APPLICATION_ID = "com.teknolojix.kelime_rotalari"
# AdMob app id (ca-app-pub-...~...). This is Google's public test app id;
# replace it with the real one together with the ad units in lib/src/ads.dart.
ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"

manifest = Path("android/app/src/main/AndroidManifest.xml")
gradle = Path("android/app/build.gradle.kts")

text = manifest.read_text(encoding="utf8")
text, labels = re.subn(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', text, count=1)
if labels != 1:
    sys.exit("android:label not found in AndroidManifest.xml")
RECEIVERS = """        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    </application>"""
if "ScheduledNotificationReceiver" not in text:
    if text.count("</application>") != 1:
        sys.exit("</application> not found in AndroidManifest.xml")
    text = text.replace("    </application>", RECEIVERS, 1)
    text = re.sub(r"(<manifest[^>]*>)", r'\1\n    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
                  text, count=1)
if "com.google.android.gms.ads.APPLICATION_ID" not in text:
    text = text.replace("    </application>", f'''        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="{ADMOB_APP_ID}"/>
    </application>''', 1)
if "android.permission.INTERNET" not in text:
    text = re.sub(r"(<manifest[^>]*>)", r'\1\n    <uses-permission android:name="android.permission.INTERNET"/>',
                  text, count=1)
manifest.write_text(text, encoding="utf8")

text = gradle.read_text(encoding="utf8")
text, ids = re.subn(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{PLAY_APPLICATION_ID}"', text, count=1)
if ids != 1:
    sys.exit("applicationId not found in build.gradle.kts")
text, sdks = re.subn(r"compileSdk\s*=\s*[^\n]+", "compileSdk = 37", text, count=1)
if sdks != 1:
    sys.exit("compileSdk not found in build.gradle.kts")
if "isCoreLibraryDesugaringEnabled" not in text:
    text, opts = re.subn(r"compileOptions \{\n", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true\n", text, count=1)
    if opts != 1:
        sys.exit("compileOptions not found in build.gradle.kts")
    text += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
gradle.write_text(text, encoding="utf8")

print(f"Android label: {APP_NAME}; application ID: {PLAY_APPLICATION_ID}")
