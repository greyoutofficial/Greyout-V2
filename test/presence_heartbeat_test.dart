import 'package:flutter_test/flutter_test.dart';
import 'package:greyoutapp/services/presence_service.dart';

void main() {
  group('PresenceService Accuracy & Heartbeat Validation', () {
    test('User with fresh heartbeat is truly online', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final recentTimestamp = now - 20000; // 20 seconds ago

      final isOnline = PresenceService.isUserOnline(
        isActive: true,
        lastSeen: recentTimestamp,
        thresholdSeconds: 90,
      );

      expect(isOnline, isTrue);
    });

    test('User with stale isActive=true but expired heartbeat (> 90s) is offline', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final expiredTimestamp = now - 180000; // 3 minutes ago (tab closed / ungraceful exit)

      final isOnline = PresenceService.isUserOnline(
        isActive: true,
        lastSeen: expiredTimestamp,
        thresholdSeconds: 90,
      );

      expect(isOnline, isFalse, reason: 'Expired heartbeat must be detected as offline');
    });

    test('User with stale isActive=true but null lastSeen is offline', () {
      final isOnline = PresenceService.isUserOnline(
        isActive: true,
        lastSeen: null,
        thresholdSeconds: 90,
      );

      expect(isOnline, isFalse, reason: 'Missing heartbeat must never be considered online');
    });

    test('User with isActive=false is offline regardless of lastSeen', () {
      final now = DateTime.now().millisecondsSinceEpoch;

      final isOnline = PresenceService.isUserOnline(
        isActive: false,
        lastSeen: now,
        thresholdSeconds: 90,
      );

      expect(isOnline, isFalse);
    });
  });
}
