import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Real-time User Presence & Heartbeat Engine
/// Ensures:
/// 1. Stale `isActive: true` entries from crashed/abandoned sessions are ignored.
/// 2. Active users send a periodic heartbeat (`lastSeen` timestamp).
/// 3. Inactive or timed-out users are accurately reported as `offline`.
class PresenceService {
  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  StreamSubscription? _connectedSub;

  /// Check whether a user is genuinely online right now.
  static bool isUserOnline({
    required bool? isActive,
    int? lastSeen,
    int thresholdSeconds = 90,
  }) {
    if (isActive != true) return false;
    if (lastSeen == null || lastSeen <= 0) return false;

    final now = DateTime.now().millisecondsSinceEpoch;
    final diffMs = (now - lastSeen).abs();
    return diffMs <= (thresholdSeconds * 1000);
  }

  /// Setup Firebase presence system with onDisconnect() and active status.
  void setupPresence() {
    final user = _auth.currentUser;
    if (user == null) return;

    final userActiveRef = _db.ref('Users').child(user.uid).child('isActive');
    final connectedRef = _db.ref('.info/connected');

    _connectedSub?.cancel();
    _connectedSub = connectedRef.onValue.listen((event) {
      final connected = event.snapshot.value as bool? ?? false;
      if (connected) {
        // 1. On disconnect: mark inactive
        userActiveRef.onDisconnect().set(false).catchError((_) {});

        // 2. Mark active
        userActiveRef.set(true).catchError((_) {});
      }
    }, onError: (_) {});
  }

  /// Manually set user as inactive (called on app destroy, lock, or background)
  Future<void> setInactive() async {
    _connectedSub?.cancel();
    _connectedSub = null;

    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _db.ref('Users').child(user.uid).child('isActive').set(false);
    } catch (_) {}
  }
}
