import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_version_utils.dart';

/// Remote Feature Flag model supporting staged rollouts, version gating,
/// platform targeting, and instant rollback.
class RemoteFeatureFlag {
  final String key;
  final bool enabled;
  final int rolloutPercentage;
  final String? minAppVersion;
  final String? maxAppVersion;
  final List<String> platforms;
  final int rollbackRevision;
  final String description;

  const RemoteFeatureFlag({
    required this.key,
    required this.enabled,
    this.rolloutPercentage = 100,
    this.minAppVersion,
    this.maxAppVersion,
    this.platforms = const [],
    this.rollbackRevision = 1,
    this.description = '',
  });

  factory RemoteFeatureFlag.fromMap(String key, Map<dynamic, dynamic> map) {
    final rawPlatforms = map['platforms'];
    final List<String> platformList = rawPlatforms is List
        ? rawPlatforms.map((e) => e.toString().toLowerCase()).toList()
        : const [];

    return RemoteFeatureFlag(
      key: key,
      enabled: map['enabled'] == true,
      rolloutPercentage: (map['rolloutPercentage'] is num)
          ? (map['rolloutPercentage'] as num).toInt().clamp(0, 100)
          : 100,
      minAppVersion: map['minAppVersion']?.toString(),
      maxAppVersion: map['maxAppVersion']?.toString(),
      platforms: platformList,
      rollbackRevision: (map['rollbackRevision'] is num)
          ? (map['rollbackRevision'] as num).toInt()
          : 1,
      description: map['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'rolloutPercentage': rolloutPercentage,
        if (minAppVersion != null) 'minAppVersion': minAppVersion,
        if (maxAppVersion != null) 'maxAppVersion': maxAppVersion,
        if (platforms.isNotEmpty) 'platforms': platforms,
        'rollbackRevision': rollbackRevision,
        'description': description,
      };
}

/// Feature Flag engine controlling remote feature availability without
/// triggering Shorebird code patches.
class FeatureFlagService {
  static final FeatureFlagService _instance = FeatureFlagService._internal();
  factory FeatureFlagService() => _instance;
  FeatureFlagService._internal();

  static const String _cacheKey = 'greyout_feature_flags_cache_v1';
  static const String _deviceSeedKey = 'greyout_rollout_device_seed_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  StreamSubscription<DatabaseEvent>? _sub;
  bool _initialized = false;
  String _deviceSeed = 'default-device';

  static final Map<String, RemoteFeatureFlag> _defaults = {
    'feature_atrium_enabled': const RemoteFeatureFlag(
      key: 'feature_atrium_enabled',
      enabled: true,
      description: 'Atrium 1-on-1 matching and chat history',
    ),
    'feature_vent_out_enabled': const RemoteFeatureFlag(
      key: 'feature_vent_out_enabled',
      enabled: true,
      description: 'Vent Out anonymous peer chat',
    ),
    'feature_home_feed_enabled': const RemoteFeatureFlag(
      key: 'feature_home_feed_enabled',
      enabled: true,
      description: 'Home feed posts and comments',
    ),
    'feature_voice_notes_enabled': const RemoteFeatureFlag(
      key: 'feature_voice_notes_enabled',
      enabled: true,
      description: 'Voice notes recording & playback in chats',
    ),
    'feature_meme_sounds_enabled': const RemoteFeatureFlag(
      key: 'feature_meme_sounds_enabled',
      enabled: true,
      description: 'Dynamic meme soundboard in chats',
    ),
    'feature_giphy_enabled': const RemoteFeatureFlag(
      key: 'feature_giphy_enabled',
      enabled: true,
      description: 'GIPHY GIF picker in chats',
    ),
    'feature_kyc_verification_enabled': const RemoteFeatureFlag(
      key: 'feature_kyc_verification_enabled',
      enabled: true,
      description: 'Student ID verification upload flow',
    ),
    'feature_sdui_banners_enabled': const RemoteFeatureFlag(
      key: 'feature_sdui_banners_enabled',
      enabled: true,
      description: 'Server-Driven UI dynamic banners & cards',
    ),
    'feature_remote_assets_enabled': const RemoteFeatureFlag(
      key: 'feature_remote_assets_enabled',
      enabled: true,
      description: 'Firebase Storage / CDN remote assets',
    ),
  };

  Map<String, RemoteFeatureFlag> _flags = Map.from(_defaults);

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _ensureDeviceSeed();
    await _loadCache();

    try {
      _sub = FirebaseDatabase.instance
          .ref('RemoteConfig/featureFlags')
          .onValue
          .listen((event) async {
        final raw = event.snapshot.value;
        final next = Map<String, RemoteFeatureFlag>.from(_defaults);
        if (raw is Map) {
          raw.forEach((key, value) {
            if (value is Map) {
              next[key.toString()] =
                  RemoteFeatureFlag.fromMap(key.toString(), value);
            } else if (value is bool) {
              next[key.toString()] = RemoteFeatureFlag(
                key: key.toString(),
                enabled: value,
              );
            }
          });
        }
        _flags = next;
        await _saveCache();
        revision.value++;
      }, onError: (e) {
        debugPrint('[FeatureFlags] RTDB listener error: $e');
      });
    } catch (e) {
      debugPrint('[FeatureFlags] RTDB init skipped: $e');
    }
  }

  Future<void> _ensureDeviceSeed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getString(_deviceSeedKey);
      if (existing != null && existing.isNotEmpty) {
        _deviceSeed = existing;
      } else {
        _deviceSeed =
            'dev_${DateTime.now().microsecondsSinceEpoch}_${AppVersionUtils.currentPlatform}';
        await prefs.setString(_deviceSeedKey, _deviceSeed);
      }
    } catch (_) {}
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final next = Map<String, RemoteFeatureFlag>.from(_defaults);
          decoded.forEach((k, v) {
            if (v is Map) {
              next[k.toString()] = RemoteFeatureFlag.fromMap(k.toString(), v);
            }
          });
          _flags = next;
        }
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _flags.map((k, v) => MapEntry(k, v.toMap())),
      );
      await prefs.setString(_cacheKey, encoded);
    } catch (_) {}
  }

  /// Evaluates whether [key] is enabled for the current user, app version,
  /// platform, and staged rollout percentage.
  bool isEnabled(
    String key, {
    String? userId,
    bool defaultValue = true,
  }) {
    final flag = _flags[key];
    if (flag == null) return defaultValue;
    if (!flag.enabled) return false;
    if (!AppVersionUtils.isPlatformAllowed(flag.platforms)) return false;
    if (!AppVersionUtils.isVersionCompatible(
      minVersion: flag.minAppVersion,
      maxVersion: flag.maxAppVersion,
    )) {
      return false;
    }
    if (flag.rolloutPercentage < 100) {
      final uid = userId ??
          (() {
            try {
              return FirebaseAuth.instance.currentUser?.uid;
            } catch (_) {
              return null;
            }
          })() ??
          _deviceSeed;
      return AppVersionUtils.isInRollout('$key:$uid', flag.rolloutPercentage);
    }
    return true;
  }

  Map<String, RemoteFeatureFlag> get allFlags => Map.unmodifiable(_flags);

  // Convenience getters
  bool get isAtriumEnabled => isEnabled('feature_atrium_enabled');
  bool get isVentOutEnabled => isEnabled('feature_vent_out_enabled');
  bool get isHomeFeedEnabled => isEnabled('feature_home_feed_enabled');
  bool get isVoiceNotesEnabled => isEnabled('feature_voice_notes_enabled');
  bool get isMemeSoundsEnabled => isEnabled('feature_meme_sounds_enabled');
  bool get isGiphyEnabled => isEnabled('feature_giphy_enabled');
  bool get isKycEnabled => isEnabled('feature_kyc_verification_enabled');
  bool get isSduiBannersEnabled => isEnabled('feature_sdui_banners_enabled');
  bool get isRemoteAssetsEnabled => isEnabled('feature_remote_assets_enabled');

  @visibleForTesting
  void setTestFlags(Map<String, RemoteFeatureFlag> flags) {
    _flags = {
      ..._defaults,
      ...flags,
    };
    revision.value++;
  }

  void dispose() {
    _sub?.cancel();
  }
}
