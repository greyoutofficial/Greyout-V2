import 'package:flutter/foundation.dart';

/// Shared version compatibility, platform matching, and deterministic staged
/// rollout utilities for Remote Config, Feature Flags, SDUI, and Remote Assets.
class AppVersionUtils {
  /// Current app version matching `pubspec.yaml` (`version: 1.0.0+4`).
  static const String currentAppVersion = '1.0.0+4';

  /// Current normalized platform identifier (`android`, `ios`, `web`, `other`).
  static String get currentPlatform {
    if (kIsWeb) return 'web';
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'other';
    }
  }

  /// Parses `major.minor.patch+build` into `[major, minor, patch, build]`.
  static List<int> parseVersion(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return const [0, 0, 0, 0];

    final plusParts = trimmed.split('+');
    final semverParts = plusParts[0].split('.');
    int parsePart(List<String> list, int index) {
      if (index >= list.length) return 0;
      return int.tryParse(list[index].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    }

    final major = parsePart(semverParts, 0);
    final minor = parsePart(semverParts, 1);
    final patch = parsePart(semverParts, 2);
    final build = plusParts.length > 1
        ? (int.tryParse(plusParts[1].replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        : 0;
    return [major, minor, patch, build];
  }

  /// Returns negative if `a < b`, 0 if equal, positive if `a > b`.
  static int compareVersions(String a, String b) {
    final va = parseVersion(a);
    final vb = parseVersion(b);
    for (int i = 0; i < 4; i++) {
      if (va[i] != vb[i]) return va[i].compareTo(vb[i]);
    }
    return 0;
  }

  /// Checks whether [currentVersion] satisfies optional [minVersion] and [maxVersion].
  static bool isVersionCompatible({
    String currentVersion = currentAppVersion,
    String? minVersion,
    String? maxVersion,
  }) {
    if (minVersion != null && minVersion.trim().isNotEmpty) {
      if (compareVersions(currentVersion, minVersion) < 0) {
        return false;
      }
    }
    if (maxVersion != null && maxVersion.trim().isNotEmpty) {
      if (compareVersions(currentVersion, maxVersion) > 0) {
        return false;
      }
    }
    return true;
  }

  /// Checks whether [currentPlatform] is allowed by [platforms] (empty/null = all).
  static bool isPlatformAllowed(dynamic platforms) {
    if (platforms == null) return true;
    if (platforms is List) {
      if (platforms.isEmpty) return true;
      return platforms
          .map((e) => e.toString().toLowerCase().trim())
          .contains(currentPlatform);
    }
    if (platforms is Map) {
      if (platforms.isEmpty) return true;
      final val = platforms[currentPlatform];
      if (val is bool) return val;
      return false;
    }
    return true;
  }

  /// Deterministic FNV-1a 32-bit hash bucketing in [0, 99] for staged rollouts.
  /// Ensures a user stays consistently in or out of a rollout across restarts.
  static bool isInRollout(String seed, int percentage) {
    if (percentage >= 100) return true;
    if (percentage <= 0) return false;
    int hash = 0x811c9dc5;
    for (int i = 0; i < seed.length; i++) {
      hash ^= seed.codeUnitAt(i);
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    final bucket = hash % 100;
    return bucket < percentage;
  }
}
