import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'services/logs_service.dart';
import 'services/in_app_banner_service.dart';
import 'services/notification_service.dart';
import 'services/shorebird_service.dart';
import 'services/remote_config_service.dart';
import 'services/feature_flag_service.dart';
import 'services/sdui_service.dart';
import 'services/remote_asset_service.dart';
import 'utils/sound_utils.dart';

import 'package:workmanager/workmanager.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == 'syncLogsTask') {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        await LogsService.syncLogsToServer();
        return true;
      } catch (e) {
        return false;
      }
    }
    return true;
  });
}

void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // 1. Initialize Firebase for the current platform (Android, iOS, Web, Windows, macOS)
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        // Use in-memory caching; disable SQLite disk persistence on mobile to prevent
        // Android CursorWindow 2MB NO_MEMORY crashes when querying chat sessions.
        if (!kIsWeb) {
          try {
            FirebaseDatabase.instance.setPersistenceEnabled(false);
          } catch (e) {
            debugPrint('Firebase persistence configuration: $e');
          }
        }
        LogsService().init();
        SoundUtils.initDynamicSounds();
        InAppBannerService().startListening();
        // Remote management layers (Remote Config, Feature Flags, SDUI, Remote Assets)
        unawaited(RemoteConfigService().init());
        unawaited(FeatureFlagService().init());
        unawaited(SduiService().init());
        unawaited(RemoteAssetService().init());
      } catch (e) {
        debugPrint('Firebase initialization error: $e');
      }

      // 2. Initialize push & local notifications (mobile platforms)
      if (!kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)) {
        try {
          FirebaseMessaging.onBackgroundMessage(
              firebaseMessagingBackgroundHandler);
          await NotificationService().init();
        } catch (e) {
          debugPrint('NotificationService init error: $e');
        }

        try {
          Workmanager().initialize(
            callbackDispatcher,
          );
          Workmanager().registerPeriodicTask(
            "1",
            "syncLogsTask",
            frequency: const Duration(hours: 24),
            constraints: Constraints(
              networkType: NetworkType.connected,
            ),
          );
        } catch (e) {
          debugPrint('Workmanager init error: $e');
        }
      }

      // 3. Shorebird Code Push OTA check (non-blocking background check on mobile release builds)
      if (!kIsWeb && !kDebugMode && RemoteConfigService().shorebirdAutoCheckEnabled) {
        try {
          ShorebirdService().checkForUpdatesInBackground();
        } catch (e) {
          debugPrint('Shorebird check error: $e');
        }
      }

      // Catch Flutter framework errors
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        debugPrint('Flutter error: ${details.exceptionAsString()}');
      };

      // Graceful production UI error fallback
      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Material(
          color: const Color(0xFF0A0A0E),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt, color: Color(0xFFE8FF00), size: 40),
                  const SizedBox(height: 12),
                  const Text(
                    'Something unexpected happened',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    kDebugMode ? details.exceptionAsString() : 'Please reload or restart the app.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      };

      runApp(AmygzApp());
    },
    (error, stackTrace) {
      debugPrint('Unhandled async error: $error');
    },
  );
}
