import 'dart:async';
import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_version_utils.dart';

/// Runtime Configuration service backed by Firebase Remote Config + live RTDB
/// overrides from the Admin Panel + SharedPreferences offline cache.
///
/// Separation of concerns:
/// - Remote Config = runtime parameters (limits, maintenance, min version, timeouts).
/// - Feature Flags = feature availability (`FeatureFlagService`).
/// - SDUI = dynamic layouts (`SduiService`).
/// - Remote Assets = images/icons/animations (`RemoteAssetService`).
/// - Shorebird = Dart code patches (`ShorebirdService`).
class RemoteConfigService {
  static final RemoteConfigService _instance = RemoteConfigService._internal();
  factory RemoteConfigService() => _instance;
  RemoteConfigService._internal();

  static const String _cacheKey = 'greyout_remote_config_cache_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  StreamSubscription<DatabaseEvent>? _rtdbSub;
  StreamSubscription<RemoteConfigUpdate>? _rcUpdateSub;
  bool _initialized = false;

  /// Safe built-in defaults (used offline or before first fetch).
  static const Map<String, dynamic> _defaults = {
    'maintenance_mode': false,
    'maintenance_message':
        'GreyOut is undergoing brief scheduled maintenance. Please check back shortly.',
    'min_supported_version': '1.0.0+1',
    'recommended_version': AppVersionUtils.currentAppVersion,
    'force_update_url': 'https://greyout.app',
    'atrium_queue_timeout_sec': 180,
    'max_post_length': 5000,
    'max_vent_active_users_limit': 50,
    'presence_stale_window_sec': 120,
    'shorebird_auto_check_enabled': true,
    'remote_config_schema_version': 1,
  };

  Map<String, dynamic> _rcValues = Map<String, dynamic>.from(_defaults);
  Map<String, dynamic> _rtdbOverrides = {};

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _loadCache();

    // 1. Initialize Firebase Remote Config SDK
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: kDebugMode
            ? const Duration(minutes: 1)
            : const Duration(minutes: 15),
      ));
      await rc.setDefaults(_defaults);
      await rc.fetchAndActivate();
      _syncFromRemoteConfig(rc);

      if (!kIsWeb) {
        _rcUpdateSub = rc.onConfigUpdated.listen((_) async {
          try {
            await rc.activate();
            _syncFromRemoteConfig(rc);
            await _saveCache();
            revision.value++;
          } catch (e) {
            debugPrint('[RemoteConfig] Real-time activate error: $e');
          }
        }, onError: (_) {});
      }
    } catch (e) {
      debugPrint('[RemoteConfig] Firebase Remote Config init fallback: $e');
    }

    // 2. Listen to Admin Panel runtime overrides in RTDB (`RemoteConfig/runtime`)
    try {
      _rtdbSub = FirebaseDatabase.instance
          .ref('RemoteConfig/runtime')
          .onValue
          .listen((event) async {
        final raw = event.snapshot.value;
        if (raw is Map) {
          _rtdbOverrides = Map<String, dynamic>.from(
            raw.map((k, v) => MapEntry(k.toString(), v)),
          );
        } else {
          _rtdbOverrides = {};
        }
        await _saveCache();
        revision.value++;
      }, onError: (e) {
        debugPrint('[RemoteConfig] RTDB listener error: $e');
      });
    } catch (e) {
      debugPrint('[RemoteConfig] RTDB init skipped: $e');
    }
  }

  void _syncFromRemoteConfig(FirebaseRemoteConfig rc) {
    _rcValues = {
      'maintenance_mode': rc.getBool('maintenance_mode'),
      'maintenance_message': rc.getString('maintenance_message'),
      'min_supported_version': rc.getString('min_supported_version'),
      'recommended_version': rc.getString('recommended_version'),
      'force_update_url': rc.getString('force_update_url'),
      'atrium_queue_timeout_sec': rc.getInt('atrium_queue_timeout_sec'),
      'max_post_length': rc.getInt('max_post_length'),
      'max_vent_active_users_limit': rc.getInt('max_vent_active_users_limit'),
      'presence_stale_window_sec': rc.getInt('presence_stale_window_sec'),
      'shorebird_auto_check_enabled': rc.getBool('shorebird_auto_check_enabled'),
      'remote_config_schema_version': rc.getInt('remote_config_schema_version'),
    };
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          _rtdbOverrides = Map<String, dynamic>.from(
            decoded.map((k, v) => MapEntry(k.toString(), v)),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(_mergedValues()));
    } catch (_) {}
  }

  Map<String, dynamic> _mergedValues() {
    return {
      ..._defaults,
      ..._rcValues,
      ..._rtdbOverrides,
    };
  }

  dynamic _get(String key) {
    if (_rtdbOverrides.containsKey(key) && _rtdbOverrides[key] != null) {
      return _rtdbOverrides[key];
    }
    if (_rcValues.containsKey(key) && _rcValues[key] != null) {
      return _rcValues[key];
    }
    return _defaults[key];
  }

  bool getBool(String key, {bool fallback = false}) {
    final val = _get(key);
    if (val is bool) return val;
    if (val is String) return val.toLowerCase() == 'true';
    if (val is num) return val != 0;
    return fallback;
  }

  int getInt(String key, {int fallback = 0}) {
    final val = _get(key);
    if (val is int) return val;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? fallback;
    return fallback;
  }

  String getString(String key, {String fallback = ''}) {
    final val = _get(key);
    if (val == null) return fallback;
    final str = val.toString();
    return str.isEmpty ? fallback : str;
  }

  // Typed runtime config getters
  bool get maintenanceMode => getBool('maintenance_mode');
  String get maintenanceMessage => getString(
        'maintenance_message',
        fallback: _defaults['maintenance_message'] as String,
      );
  String get minSupportedVersion => getString(
        'min_supported_version',
        fallback: _defaults['min_supported_version'] as String,
      );
  String get recommendedVersion => getString(
        'recommended_version',
        fallback: _defaults['recommended_version'] as String,
      );
  String get forceUpdateUrl => getString(
        'force_update_url',
        fallback: _defaults['force_update_url'] as String,
      );
  int get atriumQueueTimeoutSec =>
      getInt('atrium_queue_timeout_sec', fallback: 180).clamp(30, 900);
  int get maxPostLength =>
      getInt('max_post_length', fallback: 5000).clamp(200, 10000);
  int get maxVentActiveUsersLimit =>
      getInt('max_vent_active_users_limit', fallback: 50).clamp(10, 200);
  int get presenceStaleWindowSec =>
      getInt('presence_stale_window_sec', fallback: 120).clamp(30, 600);
  bool get shorebirdAutoCheckEnabled =>
      getBool('shorebird_auto_check_enabled', fallback: true);

  /// True when the running app binary is older than [minSupportedVersion].
  bool get isForceUpdateRequired =>
      AppVersionUtils.compareVersions(
        AppVersionUtils.currentAppVersion,
        minSupportedVersion,
      ) <
      0;

  /// True when a newer recommended version exists than the running binary.
  bool get isSoftUpdateRecommended =>
      AppVersionUtils.compareVersions(
        AppVersionUtils.currentAppVersion,
        recommendedVersion,
      ) <
      0;

  /// Testing helper to inject runtime config overrides in unit tests.
  @visibleForTesting
  void setTestOverrides(Map<String, dynamic> overrides) {
    _rtdbOverrides = Map<String, dynamic>.from(overrides);
    revision.value++;
  }

  void dispose() {
    _rtdbSub?.cancel();
    _rcUpdateSub?.cancel();
  }
}
