# AstroHavan app (step 5)

## APK without installing Flutter
1. Make a private GitHub repository and upload everything from the zip,
   including the hidden `.github` folder.
2. Settings > Secrets and variables > Actions > Variables:
   add API_URL = https://api.yourdomain.com
3. Actions > Build APK > Run workflow. Download "astrohavan-apk" when it is green.

This APK is for testing. A Play Store release needs your own signing key.

## Run on your computer
```
flutter create . --org com.astrohavan --platforms=android,ios
flutter pub get
flutter run --dart-define=API_URL=https://api.yourdomain.com
```
Before a release build add to android/app/src/main/AndroidManifest.xml:
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
For iPhone add NSMicrophoneUsageDescription to ios/Runner/Info.plist.

## After updating the backend
Run `npm run db:init` once (adds the bookings table) and restart the Node project.

## Not included yet
Ringing when the app is closed, wallet and payment, PDF report, document upload.
