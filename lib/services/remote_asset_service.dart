import 'dart:async';
import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_version_utils.dart';
import 'feature_flag_service.dart';

enum RemoteAssetType { image, icon, lottie, sound }

class RemoteAssetEntry {
  final String key;
  final RemoteAssetType type;
  final String url;
  final String? storagePath;
  final int version;
  final String? minAppVersion;
  final bool enabled;

  const RemoteAssetEntry({
    required this.key,
    required this.type,
    required this.url,
    this.storagePath,
    this.version = 1,
    this.minAppVersion,
    this.enabled = true,
  });

  static RemoteAssetType _parseType(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'icon':
        return RemoteAssetType.icon;
      case 'lottie':
      case 'animation':
        return RemoteAssetType.lottie;
      case 'sound':
      case 'audio':
        return RemoteAssetType.sound;
      default:
        return RemoteAssetType.image;
    }
  }

  static RemoteAssetEntry? tryFromMap(String key, Map<dynamic, dynamic> map) {
    final rawUrl = (map['cdnUrl'] ?? map['url'] ?? '').toString().trim();
    if (rawUrl.isEmpty) return null;
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme.toLowerCase() != 'https') return null;

    return RemoteAssetEntry(
      key: key,
      type: _parseType(map['type']?.toString()),
      url: rawUrl,
      storagePath: map['storagePath']?.toString().trim(),
      version: (map['version'] is num) ? (map['version'] as num).toInt() : 1,
      minAppVersion: map['minAppVersion']?.toString(),
      enabled: map['enabled'] != false,
    );
  }

  /// Appends cache-busting `?v=<version>` when URL does not already carry it,
  /// ensuring CDN/CachedNetworkImage picks up updated asset versions cleanly.
  String get versionedUrl {
    if (url.contains('v=')) return url;
    final sep = url.contains('?') ? '&' : '?';
    return '$url${sep}v=$version';
  }
}

/// Manages remote images, icons, Lottie animations, and audio assets hosted
/// in Firebase Storage / CDN (`RemoteConfig/assets`).
class RemoteAssetService {
  static final RemoteAssetService _instance = RemoteAssetService._internal();
  factory RemoteAssetService() => _instance;
  RemoteAssetService._internal();

  static const String _cacheKey = 'greyout_remote_assets_cache_v1';

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  StreamSubscription<DatabaseEvent>? _sub;
  bool _initialized = false;

  Map<String, RemoteAssetEntry> _assets = {};

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _loadCache();

    try {
      _sub = FirebaseDatabase.instance
          .ref('RemoteConfig/assets')
          .onValue
          .listen((event) async {
        final raw = event.snapshot.value;
        _assets = _parseAssets(raw);
        await _saveCache(raw);
        revision.value++;
      }, onError: (e) {
        debugPrint('[RemoteAssets] RTDB listener error: $e');
      });
    } catch (e) {
      debugPrint('[RemoteAssets] RTDB init skipped: $e');
    }
  }

  Map<String, RemoteAssetEntry> _parseAssets(dynamic raw) {
    final Map<String, RemoteAssetEntry> next = {};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is Map) {
          final entry = RemoteAssetEntry.tryFromMap(key.toString(), value);
          if (entry != null) next[entry.key] = entry;
        }
      });
    }
    return next;
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        _assets = _parseAssets(jsonDecode(raw));
      }
    } catch (_) {}
  }

  Future<void> _saveCache(dynamic raw) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(raw ?? {}));
    } catch (_) {}
  }

  /// Resolves a versioned HTTPS asset URL by [assetKey], or returns [fallbackUrl].
  String? resolveImageUrl({
    String? assetKey,
    String? fallbackUrl,
  }) {
    if (!FeatureFlagService().isRemoteAssetsEnabled) {
      return fallbackUrl;
    }
    if (assetKey != null && assetKey.isNotEmpty) {
      final entry = _assets[assetKey];
      if (entry != null &&
          entry.enabled &&
          AppVersionUtils.isVersionCompatible(
            minVersion: entry.minAppVersion,
          )) {
        return entry.versionedUrl;
      }
    }
    return fallbackUrl;
  }

  RemoteAssetEntry? getAsset(String key) {
    if (!FeatureFlagService().isRemoteAssetsEnabled) return null;
    final entry = _assets[key];
    if (entry == null || !entry.enabled) return null;
    if (!AppVersionUtils.isVersionCompatible(
        minVersion: entry.minAppVersion)) {
      return null;
    }
    return entry;
  }

  Map<String, RemoteAssetEntry> get allAssets => Map.unmodifiable(_assets);

  @visibleForTesting
  void setTestAssets(Map<String, RemoteAssetEntry> assets) {
    _assets = Map.from(assets);
    revision.value++;
  }

  void dispose() {
    _sub?.cancel();
  }
}
