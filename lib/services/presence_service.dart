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
  StreamSubscription<User?>? _authSub;
  Timer? _heartbeatTimer;
  String? _activeUid;

  /// Check whether a user is genuinely online right now.
  static bool isUserOnline({
    required bool? isActive,
    int? lastSeen,
    int thresholdSeconds = 90,
  }) {
    if (isActive != true) return false;
    if (lastSeen == null || lastSeen <= 0) return false;

    final now = DateTime.now().millisecondsSinceEpoch;
    // Allow up to 60s forward clock skew, reject stale or far-future timestamps.
    if (lastSeen > now + 60000) return false;
    final ageMs = now - lastSeen;
    return ageMs <= (thresholdSeconds * 1000);
  }

  void _ensureAuthListener() {
    _authSub ??= _auth.authStateChanges().listen((user) {
      if (_activeUid != null && user?.uid != _activeUid) {
        final previousUid = _activeUid!;
        _markUidOffline(previousUid);
        _activeUid = null;
      }
    }, onError: (_) {});
  }

  Future<void> _markUidOffline(String uid) async {
    try {
      final userRef = _db.ref('Users').child(uid);
      await userRef.child('isActive').onDisconnect().cancel().catchError((_) {});
      await userRef.child('lastSeen').onDisconnect().cancel().catchError((_) {});
      await userRef.update({
        'isActive': false,
        'lastSeen': ServerValue.timestamp,
      });
    } catch (_) {}
  }

  /// Setup Firebase presence system with onDisconnect() and active status.
  void setupPresence() {
    final user = _auth.currentUser;
    if (user == null) return;

    _ensureAuthListener();

    // If a different account was previously active on this device/session, mark it offline first
    if (_activeUid != null && _activeUid != user.uid) {
      _markUidOffline(_activeUid!);
    }

    _activeUid = user.uid;
    final userRef = _db.ref('Users').child(user.uid);
    final connectedRef = _db.ref('.info/connected');

    _connectedSub?.cancel();
    _connectedSub = connectedRef.onValue.listen((event) {
      final connected = event.snapshot.value as bool? ?? false;
      if (connected && _activeUid == user.uid) {
        // 1. On disconnect: mark inactive and update lastSeen
        userRef.child('isActive').onDisconnect().set(false).catchError((_) {});
        userRef
            .child('lastSeen')
            .onDisconnect()
            .set(ServerValue.timestamp)
            .catchError((_) {});

        // 2. Mark active & update lastSeen
        userRef.update({
          'isActive': true,
          'lastSeen': ServerValue.timestamp,
        }).catchError((_) {});
      }
    }, onError: (_) {});

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_activeUid != null && _auth.currentUser?.uid == _activeUid) {
        _db
            .ref('Users')
            .child(_activeUid!)
            .child('lastSeen')
            .set(ServerValue.timestamp)
            .catchError((_) {});
      }
    });
  }

  /// Manually set user as inactive (called on sign-out, app destroy, lock, or background)
  Future<void> setInactive() async {
    _connectedSub?.cancel();
    _connectedSub = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;

    final uid = _activeUid ?? _auth.currentUser?.uid;
    _activeUid = null;
    if (uid == null) return;

    await _markUidOffline(uid);
  }
}
