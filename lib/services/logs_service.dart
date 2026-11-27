import 'package:flutter/widgets.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/activity_log_model.dart';
import 'dart:async';

class LogsService extends WidgetsBindingObserver {
  static final LogsService _instance = LogsService._internal();
  factory LogsService() => _instance;
  LogsService._internal();

  String? _currentFeature;
  int? _trackingStartTime;
  Timer? _periodicPushTimer;

  bool _isInit = false;

  void init() {
    if (!_isInit) {
      WidgetsBinding.instance.addObserver(this);
      _isInit = true;
      // Push logs to SharedPreferences periodically as a fallback
      _periodicPushTimer = Timer.periodic(const Duration(minutes: 5), (_) {
        _cacheCurrentSessionLocally();
      });
    }
  }

  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _periodicPushTimer?.cancel();
    _cacheCurrentSessionLocally();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached || state == AppLifecycleState.inactive) {
      _cacheCurrentSessionLocally();
    } else if (state == AppLifecycleState.resumed) {
      if (_currentFeature != null) {
        _trackingStartTime = DateTime.now().millisecondsSinceEpoch;
      }
    }
  }

  Future<void> startTracking(String featureName) async {
    if (_currentFeature != null && _currentFeature != featureName) {
      await _cacheCurrentSessionLocally();
    }
    _currentFeature = featureName;
    _trackingStartTime = DateTime.now().millisecondsSinceEpoch;
  }

  Future<void> stopTracking(String featureName) async {
    if (_currentFeature == featureName) {
      await _cacheCurrentSessionLocally();
      _currentFeature = null;
      _trackingStartTime = null;
    }
  }

  Future<void> _cacheCurrentSessionLocally() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _currentFeature == null || _trackingStartTime == null) {
      return;
    }

    final now = DateTime.now();
    final endTime = now.millisecondsSinceEpoch;
    final durationSpent = endTime - _trackingStartTime!;

    if (durationSpent <= 0) return;

    final dateString = "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final userDateKey = "${user.uid}_$dateString";
    final featureKey = "log_${userDateKey}_$_currentFeature";

    try {
      final prefs = await SharedPreferences.getInstance();
      final currentDuration = prefs.getInt(featureKey) ?? 0;
      await prefs.setInt(featureKey, currentDuration + durationSpent);
      
      // Keep track of which userDateKeys we have stored
      final storedKeys = prefs.getStringList('stored_log_keys') ?? [];
      if (!storedKeys.contains(userDateKey)) {
        storedKeys.add(userDateKey);
        await prefs.setStringList('stored_log_keys', storedKeys);
      }

      _trackingStartTime = DateTime.now().millisecondsSinceEpoch;
    } catch (e) {
    }
  }

  /// Called by WorkManager background isolate to push all cached logs to Firebase
  static Future<void> syncLogsToServer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedKeys = prefs.getStringList('stored_log_keys') ?? [];
      if (storedKeys.isEmpty) return;

      final db = FirebaseDatabase.instance;

      for (String userDateKey in storedKeys) {
        // userDateKey format: uid_YYYY-MM-DD
        final parts = userDateKey.split('_');
        if (parts.length != 2) continue;
        final uid = parts[0];
        final dateString = parts[1];

        int feed = prefs.getInt("log_${userDateKey}_feed") ?? 0;
        int atrium = prefs.getInt("log_${userDateKey}_atrium") ?? 0;
        int ventout = prefs.getInt("log_${userDateKey}_ventout") ?? 0;
        int spaces = prefs.getInt("log_${userDateKey}_spaces") ?? 0;
        int groupChat = prefs.getInt("log_${userDateKey}_group_chat") ?? 0;
        int datingChat = prefs.getInt("log_${userDateKey}_dating_chat") ?? 0;

        if (feed == 0 && atrium == 0 && ventout == 0 && spaces == 0 && groupChat == 0 && datingChat == 0) {
          continue;
        }

        final querySnapshot = await db.ref('Logs').orderByChild('user_date').equalTo(userDateKey).get();
        String pushId;

        if (querySnapshot.exists && querySnapshot.value != null) {
          final map = Map<dynamic, dynamic>.from(querySnapshot.value as Map);
          final entry = map.entries.first;
          pushId = entry.key.toString();
          
          final existingLog = ActivityLogModel.fromJson(Map<dynamic, dynamic>.from(entry.value as Map));
          feed += existingLog.feed;
          atrium += existingLog.atrium;
          ventout += existingLog.ventout;
          spaces += existingLog.spaces;
          groupChat += existingLog.groupChat;
          datingChat += existingLog.datingChat;
        } else {
          pushId = db.ref('Logs').push().key!;
        }

        final newLog = ActivityLogModel(
          id: pushId,
          userId: uid,
          userDate: userDateKey,
          timeOfActivity: DateTime.now().millisecondsSinceEpoch,
          dayOfActivity: dateString,
          feed: feed,
          atrium: atrium,
          ventout: ventout,
          spaces: spaces,
          groupChat: groupChat,
          datingChat: datingChat,
        );

        await db.ref('Logs').child(pushId).set(newLog.toJson());

        // Clear the local keys for this userDateKey
        await prefs.remove("log_${userDateKey}_feed");
        await prefs.remove("log_${userDateKey}_atrium");
        await prefs.remove("log_${userDateKey}_ventout");
        await prefs.remove("log_${userDateKey}_spaces");
        await prefs.remove("log_${userDateKey}_group_chat");
        await prefs.remove("log_${userDateKey}_dating_chat");
      }

      await prefs.remove('stored_log_keys');

    } catch (e) {
    }
  }
}
