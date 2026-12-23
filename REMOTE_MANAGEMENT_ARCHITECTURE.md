# GreyOut Remote Management & Shorebird OTA Architecture

## 1. Shorebird OTA Audit Summary (Preserved Intact)
- **Config:** `shorebird.yaml` (`app_id: 61bbc1b0-7bae-4ee8-acfd-0e112621d32c`), `pubspec.yaml` (`shorebird_code_push: ^2.0.7`, `version: 1.0.0+4`).
- **Service:** `lib/services/shorebird_service.dart` (`ShorebirdService`) wraps `ShorebirdUpdater` for Android & iOS release builds.
- **Lifecycle Hooks:** `lib/main.dart` (launch check) & `lib/screens/main_shell.dart` (resume check + restart SnackBar), plus manual check in `lib/screens/profile/settings_screen.dart`.
- **Android Status:** Active release `1.0.0+4` (`1021214`) on Shorebird `1.6.149` (Stable track, Patches 1–11 published).
- **iOS Compatibility:** Supported in `ShorebirdService`; `.github/workflows/ios-build.yml` builds unsigned IPA (`flutter build ios --release --no-codesign`). iOS Shorebird releases/patches require `shorebird release ios` / `shorebird patch ios` on macOS.
- **Note on `firebase_remote_config`:** Adding `firebase_remote_config` introduces a native plugin, so one new base release (`shorebird release android` / `shorebird release ios`) is required to embed the native SDK before subsequent Dart patches can be pushed via `shorebird patch`.

---

## 2. Clear 5-Layer Separation

| Layer | Responsibility | Source of Truth | Requires Shorebird Patch? |
| :--- | :--- | :--- | :--- |
| **1. Firebase Remote Config** | Runtime parameters (`maintenance_mode`, `min_supported_version`, timeouts, limits, `shorebird_auto_check_enabled`) | `FirebaseRemoteConfig` + RTDB `RemoteConfig/runtime` | **No** |
| **2. Feature Flags** | Feature availability, kill switches, % staged rollouts, version/platform gating | RTDB `RemoteConfig/featureFlags` + `FeatureFlagService` | **No** |
| **3. Server-Driven UI (SDUI)** | Declarative, schema-validated layouts (`announcement_banner`, `promo_card`, `quick_action_row`, `spacer`) | RTDB `RemoteConfig/sdui/blocks` + `SduiSlot` | **No** |
| **4. Remote Assets (Storage/CDN)** | Remote images, icons, Lottie JSON, and sounds with `?v=<version>` cache-busting | Firebase Storage `remote_assets/` + RTDB `RemoteConfig/assets` | **No** |
| **5. Shorebird OTA** | Compatible Flutter/Dart code bug fixes and logic patches | `ShorebirdService` (`shorebird patch`) | **Yes (manual CLI only)** |

---

## 3. Version Compatibility, Staged Rollouts, Rollbacks & App Store Compliance
- **Version Compatibility (`AppVersionUtils`):** Every Remote Config gate, Feature Flag, SDUI block, and Remote Asset supports `minAppVersion` / `maxAppVersion` (`major.minor.patch+build`) and `platforms` (`android`, `ios`, `web`).
- **Staged Deployments:** Deterministic FNV-1a hash bucketing (`0–100%`) ensures users stay consistently in or out of a rollout across restarts.
- **Rollback Procedures:** Every Admin Panel save to `runtime` or `featureFlags` pushes a snapshot to `RemoteConfig/history`. Admins can 1-click **Rollback to Previous** from **Remote Control → Rollback & Shorebird**.
- **App Store Compliance:** SDUI renders only strictly typed, schema-validated Flutter widgets (`SduiComponentType`) with an allowlisted GoRouter route set (`kAllowedSduiRoutes`) and HTTPS-only URLs — never executable or dynamically interpreted code.
