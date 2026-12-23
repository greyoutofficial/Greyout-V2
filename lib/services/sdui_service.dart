import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_version_utils.dart';
import 'feature_flag_service.dart';

/// Strict allowlist of SDUI component types (App-Store-safe declarative UI).
enum SduiComponentType {
  announcementBanner,
  promoCard,
  quickActionRow,
  spacer,
}

/// Safe internal GoRouter routes that SDUI CTAs are permitted to open.
const Set<String> kAllowedSduiRoutes = {
  '/home',
  '/vent',
  '/heart',
  '/profile',
  '/settings',
  '/kyc',
  '/notifications',
  '/about',
};

class SduiQuickAction {
  final String label;
  final String iconName;
  final String? route;
  final String? colorHex;

  const SduiQuickAction({
    required this.label,
    required this.iconName,
    this.route,
    this.colorHex,
  });

  factory SduiQuickAction.fromMap(Map<dynamic, dynamic> map) {
    final rawRoute = map['route']?.toString().trim();
    return SduiQuickAction(
      label: (map['label']?.toString() ?? '').trim(),
      iconName: (map['icon']?.toString() ?? 'bolt').trim(),
      route: (rawRoute != null && kAllowedSduiRoutes.contains(rawRoute))
          ? rawRoute
          : null,
      colorHex: map['color']?.toString().trim(),
    );
  }

  Map<String, dynamic> toMap() => {
        'label': label,
        'icon': iconName,
        if (route != null) 'route': route,
        if (colorHex != null) 'color': colorHex,
      };
}

class SduiBlock {
  final String id;
  final String placement;
  final SduiComponentType type;
  final bool enabled;
  final int priority;
  final int schemaVersion;
  final String? minAppVersion;
  final String? maxAppVersion;
  final List<String> platforms;
  final int rolloutPercentage;
  final int? startAtMs;
  final int? endAtMs;
  final String title;
  final String subtitle;
  final String? badge;
  final String? ctaText;
  final String? ctaRoute;
  final String? ctaUrl;
  final String? imageAssetKey;
  final String? imageUrl;
  final String? accentColorHex;
  final String? iconName;
  final bool dismissible;
  final List<SduiQuickAction> actions;
  final double spacingHeight;

  const SduiBlock({
    required this.id,
    required this.placement,
    required this.type,
    this.enabled = true,
    this.priority = 100,
    this.schemaVersion = 1,
    this.minAppVersion,
    this.maxAppVersion,
    this.platforms = const [],
    this.rolloutPercentage = 100,
    this.startAtMs,
    this.endAtMs,
    this.title = '',
    this.subtitle = '',
    this.badge,
    this.ctaText,
    this.ctaRoute,
    this.ctaUrl,
    this.imageAssetKey,
    this.imageUrl,
    this.accentColorHex,
    this.iconName,
    this.dismissible = true,
    this.actions = const [],
    this.spacingHeight = 12,
  });

  static SduiComponentType? parseType(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'announcement_banner':
      case 'banner':
        return SduiComponentType.announcementBanner;
      case 'promo_card':
      case 'card':
        return SduiComponentType.promoCard;
      case 'quick_action_row':
      case 'actions':
        return SduiComponentType.quickActionRow;
      case 'spacer':
        return SduiComponentType.spacer;
      default:
        return null;
    }
  }

  static String? _sanitizeUrl(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'https') return null;
    return trimmed;
  }

  static SduiBlock? tryFromMap(String id, Map<dynamic, dynamic> map) {
    final parsedType = parseType(map['type']?.toString());
    if (parsedType == null) return null;

    final rawRoute = map['ctaRoute']?.toString().trim();
    final safeRoute = (rawRoute != null && kAllowedSduiRoutes.contains(rawRoute))
        ? rawRoute
        : null;

    final rawPlatforms = map['platforms'];
    final List<String> platformList = rawPlatforms is List
        ? rawPlatforms.map((e) => e.toString().toLowerCase()).toList()
        : const [];

    final rawActions = map['actions'];
    final List<SduiQuickAction> actionList = rawActions is List
        ? rawActions
            .whereType<Map>()
            .map((e) => SduiQuickAction.fromMap(e))
            .where((a) => a.label.isNotEmpty)
            .toList()
        : const [];

    return SduiBlock(
      id: id,
      placement: (map['placement']?.toString() ?? 'home_top').trim(),
      type: parsedType,
      enabled: map['enabled'] != false,
      priority:
          (map['priority'] is num) ? (map['priority'] as num).toInt() : 100,
      schemaVersion: (map['schemaVersion'] is num)
          ? (map['schemaVersion'] as num).toInt()
          : 1,
      minAppVersion: map['minAppVersion']?.toString(),
      maxAppVersion: map['maxAppVersion']?.toString(),
      platforms: platformList,
      rolloutPercentage: (map['rolloutPercentage'] is num)
          ? (map['rolloutPercentage'] as num).toInt().clamp(0, 100)
          : 100,
      startAtMs:
          (map['startAtMs'] is num) ? (map['startAtMs'] as num).toInt() : null,
      endAtMs:
          (map['endAtMs'] is num) ? (map['endAtMs'] as num).toInt() : null,
      title: (map['title']?.toString() ?? '').trim(),
      subtitle: (map['subtitle']?.toString() ?? '').trim(),
      badge: map['badge']?.toString().trim(),
      ctaText: map['ctaText']?.toString().trim(),
      ctaRoute: safeRoute,
      ctaUrl: _sanitizeUrl(map['ctaUrl']?.toString()),
      imageAssetKey: map['imageAssetKey']?.toString().trim(),
      imageUrl: _sanitizeUrl(map['imageUrl']?.toString()),
      accentColorHex: map['accentColor']?.toString().trim(),
      iconName: map['icon']?.toString().trim(),
      dismissible: map['dismissible'] != false,
      actions: actionList,
      spacingHeight: (map['spacingHeight'] is num)
          ? (map['spacingHeight'] as num).toDouble().clamp(4.0, 48.0)
          : 12.0,
    );
  }
}

/// Server-Driven UI (SDUI) service backed by `RemoteConfig/sdui/blocks`.
/// Renders only schema-validated, version-compatible, App-Store-safe layouts.
class SduiService {
  static final SduiService _instance = SduiService._internal();
  factory SduiService() => _instance;
  SduiService._internal();

  static const String _cacheKey = 'greyout_sdui_blocks_cache_v1';
  static const String _dismissedKey = 'greyout_sdui_dismissed_v1';
  static const int maxSupportedSchemaVersion = 1;

  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  StreamSubscription<DatabaseEvent>? _sub;
  bool _initialized = false;

  List<SduiBlock> _blocks = [];
  Set<String> _dismissedIds = {};

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _loadCache();

    try {
      _sub = FirebaseDatabase.instance
          .ref('RemoteConfig/sdui/blocks')
          .onValue
          .listen((event) async {
        final raw = event.snapshot.value;
        _blocks = _parseBlocks(raw);
        await _saveBlocksCache(raw);
        revision.value++;
      }, onError: (e) {
        debugPrint('[SDUI] RTDB listener error: $e');
      });
    } catch (e) {
      debugPrint('[SDUI] RTDB init skipped: $e');
    }
  }

  List<SduiBlock> _parseBlocks(dynamic raw) {
    final List<SduiBlock> parsed = [];
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is Map) {
          final block = SduiBlock.tryFromMap(key.toString(), value);
          if (block != null) parsed.add(block);
        }
      });
    }
    parsed.sort((a, b) => a.priority.compareTo(b.priority));
    return parsed;
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null && raw.isNotEmpty) {
        _blocks = _parseBlocks(jsonDecode(raw));
      }
      final dismissed = prefs.getStringList(_dismissedKey);
      if (dismissed != null) {
        _dismissedIds = dismissed.toSet();
      }
    } catch (_) {}
  }

  Future<void> _saveBlocksCache(dynamic raw) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(raw ?? {}));
    } catch (_) {}
  }

  Future<void> dismissBlock(String id) async {
    _dismissedIds.add(id);
    revision.value++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_dismissedKey, _dismissedIds.toList());
    } catch (_) {}
  }

  /// Returns active, version-compatible, scheduled, non-dismissed SDUI blocks
  /// for a given [placement] (e.g. `home_top`, `atrium_top`, `vent_top`, `profile_top`).
  List<SduiBlock> blocksForPlacement(
    String placement, {
    String? userId,
    int? nowMs,
  }) {
    if (!FeatureFlagService().isSduiBannersEnabled) return const [];

    final currentMs = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final uid = userId ??
        (() {
          try {
            return FirebaseAuth.instance.currentUser?.uid;
          } catch (_) {
            return null;
          }
        })() ??
        'anon';

    return _blocks.where((b) {
      if (!b.enabled) return false;
      if (b.placement != placement) return false;
      if (b.schemaVersion > maxSupportedSchemaVersion) return false;
      if (b.dismissible && _dismissedIds.contains(b.id)) return false;
      if (!AppVersionUtils.isPlatformAllowed(b.platforms)) return false;
      if (!AppVersionUtils.isVersionCompatible(
        minVersion: b.minAppVersion,
        maxVersion: b.maxAppVersion,
      )) {
        return false;
      }
      if (b.startAtMs != null && currentMs < b.startAtMs!) return false;
      if (b.endAtMs != null && currentMs > b.endAtMs!) return false;
      if (b.rolloutPercentage < 100 &&
          !AppVersionUtils.isInRollout('sdui:${b.id}:$uid', b.rolloutPercentage)) {
        return false;
      }
      return true;
    }).toList();
  }

  @visibleForTesting
  void setTestBlocks(List<SduiBlock> blocks) {
    _blocks = List<SduiBlock>.from(blocks)
      ..sort((a, b) => a.priority.compareTo(b.priority));
    revision.value++;
  }

  void dispose() {
    _sub?.cancel();
  }
}
