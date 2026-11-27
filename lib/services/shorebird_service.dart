import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Service managing Shorebird Code Push (Over-The-Air OTA Updates).
/// Allows testers and users to receive patches instantly without reinstalling the APK.
class ShorebirdService {
  static final ShorebirdService _instance = ShorebirdService._internal();
  factory ShorebirdService() => _instance;
  ShorebirdService._internal();

  ShorebirdUpdater? _updaterInstance;
  ShorebirdUpdater get _updater => _updaterInstance ??= ShorebirdUpdater();

  final ValueNotifier<bool> isUpdateAvailable = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isDownloading = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isRestartRequired = ValueNotifier<bool>(false);

  /// Whether current platform is supported by Shorebird (Android & iOS mobile only).
  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Whether Shorebird code push engine is active in the current build.
  /// (True when built with `shorebird release` or `shorebird preview` on Android/iOS).
  bool get isAvailable {
    if (!isPlatformSupported || kDebugMode) return false;
    try {
      return _updater.isAvailable;
    } catch (_) {
      return false;
    }
  }

  /// Returns current patch number if installed, e.g. 1, 2, or null for base release.
  Future<int?> getCurrentPatchNumber() async {
    if (!isAvailable) return null;
    try {
      final patch = await _updater.readCurrentPatch();
      return patch?.number;
    } catch (_) {
      return null;
    }
  }

  /// Silent background check on app launch.
  /// Downloads patches in the background so the next time the app opens,
  /// the new patch is applied automatically.
  void checkForUpdatesInBackground() {
    // Only check for OTA updates on supported mobile release builds
    if (!isPlatformSupported || kDebugMode) {
      return;
    }

    if (!isAvailable) {
      return;
    }

    _updater.checkForUpdate().then((status) async {
      debugPrint('[Shorebird] Update status: $status');
      if (status == UpdateStatus.outdated) {
        isUpdateAvailable.value = true;
        isDownloading.value = true;
        try {
          await _updater.update();
          isDownloading.value = false;
          isRestartRequired.value = true;
          debugPrint('[Shorebird] Patch downloaded successfully. Will activate on next restart.');
        } catch (e) {
          isDownloading.value = false;
          debugPrint('[Shorebird] Patch download failed: $e');
        }
      } else if (status == UpdateStatus.restartRequired) {
        isRestartRequired.value = true;
      }
    }).catchError((error) {
      debugPrint('[Shorebird] Error checking for update: $error');
    });
  }

  /// User-initiated check from Settings / Profile screen.
  Future<String> checkForUpdatesManually() async {
    if (kIsWeb) {
      return 'Code Push is only available on Android & iOS mobile apps.';
    }
    if (!isPlatformSupported) {
      return 'Updates are only supported on Android and iOS devices.';
    }
    if (kDebugMode) {
      return 'Code Push is disabled in local debug mode. Test on a Shorebird release APK.';
    }
    if (!isAvailable) {
      return 'Shorebird Engine is not embedded in this build. Install the official release APK.';
    }

    try {
      final status = await _updater.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        isDownloading.value = true;
        await _updater.update();
        isDownloading.value = false;
        isRestartRequired.value = true;
        return 'Update downloaded! Restart the app to apply changes.';
      } else if (status == UpdateStatus.restartRequired) {
        isRestartRequired.value = true;
        return 'Update already installed. Restart the app to apply.';
      } else if (status == UpdateStatus.upToDate) {
        final patch = await getCurrentPatchNumber();
        return patch != null
            ? 'App is up to date (Patch #$patch).'
            : 'App is up to date (Base Release).';
      } else {
        return 'Update check unavailable.';
      }
    } catch (e) {
      isDownloading.value = false;
      return 'Update check failed: $e';
    }
  }
}
