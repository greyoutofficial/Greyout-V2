# Shorebird Code Push (Over-The-Air Updates) Guide

Shorebird allows you to push instant bug fixes and feature updates directly to your testers' phones over-the-air (OTA). Testers will **never** need to download and install a new APK for Dart/Flutter changes.

---

## 1. Quick Install (One-Time Setup)

In Windows PowerShell (run as Administrator or current user):
```powershell
Set-ExecutionPolicy RemoteSigned -scope CurrentUser
iwr -useb https://raw.githubusercontent.com/shorebirdtech/install/main/install.ps1 | iex
```

Verify installation:
```powershell
shorebird --version
```

---

## 2. Initialize Shorebird in this Project

1. Log in to Shorebird (uses Google account):
   ```bash
   shorebird login
   ```
2. Link this app to Shorebird:
   ```bash
   shorebird init
   ```
   *This automatically generates `shorebird.yaml` containing your unique `app_id`.*

---

## 3. Build the Initial Base APK (Give this once to testers)

Build your release APK containing the Shorebird engine:
```bash
shorebird release android
```
- The APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.
- **Send this APK to your testers just once.**

---

## 4. Push Over-The-Air Patches (No new APK needed!)

Whenever you fix a bug, change UI, or add a feature, just run:
```bash
shorebird patch android
```

### What happens:
1. Shorebird builds the diff patch and uploads it to the Shorebird cloud.
2. The next time testers open the app:
   - [ShorebirdService](file:///C:/Users/ASUS/Downloads/Amygz_flutter-master%20(1)/Amygz_flutter-master/lib/services/shorebird_service.dart) silently downloads the patch in the background.
   - On the next app launch, the update is live!
   - Testers can also go to **Profile → Settings → Check for Updates** to manually trigger the update check anytime.

---

## 5. Summary of Architecture

- **Dependency**: `shorebird_code_push: ^2.0.7` in `pubspec.yaml`
- **Background Engine**: [ShorebirdService](file:///C:/Users/ASUS/Downloads/Amygz_flutter-master%20(1)/Amygz_flutter-master/lib/services/shorebird_service.dart) runs automatically on startup in [main.dart](file:///C:/Users/ASUS/Downloads/Amygz_flutter-master%20(1)/Amygz_flutter-master/lib/main.dart).
- **Manual Control**: [settings_screen.dart](file:///C:/Users/ASUS/Downloads/Amygz_flutter-master%20(1)/Amygz_flutter-master/lib/screens/profile/settings_screen.dart) allows testers to check for updates and view current patch status.
