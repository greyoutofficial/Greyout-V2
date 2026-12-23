import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../models/session_model.dart';
import '../../models/session_history_model.dart';
import '../../models/user_model.dart';
import '../../models/atrium_survey_model.dart';
import '../../services/database_service.dart';
import '../../services/session_manager.dart';
import '../../services/logs_service.dart';
import '../../services/presence_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/sdui_renderer.dart';

/// Atrium direct matching state
enum AtriumMatchState {
  idle,
  searching,
  queued,
  matched,
  noMatch,
}

/// Helper function for strict gender compatibility:
/// - Male <-> Female
/// - Female <-> Male
/// - Lesbian <-> Lesbian
/// - Gay <-> Gay
/// - Bisexual <-> Bisexual
/// - Transgender <-> Transgender
/// - Queer <-> Queer
/// - NA <-> NA
bool isAtriumGenderCompatible(String myGender, String theirGender) {
  final me = myGender.trim().toLowerCase();
  final them = theirGender.trim().toLowerCase();
  if (me.isEmpty || them.isEmpty) return false;

  const oppositeMap = {
    'male': 'female',
    'female': 'male',
  };
  final expected = oppositeMap[me];
  if (expected != null) {
    return them == expected;
  }
  return me == them;
}

/// Target gender label displayed in the Atrium standby queue card.
String atriumTargetGenderLabel(String myGender) {
  final me = myGender.trim().toLowerCase();
  if (me == 'male') return 'FEMALE';
  if (me == 'female') return 'MALE';
  if (me.isEmpty) return 'NA';
  return myGender.trim().toUpperCase();
}

/// HeartScreen (Atrium)
///
/// An exclusive, document-verified student lounge with direct vibe matching.
/// Matching is automated and direct: users do not manually pick candidates or categories.
/// Gender pairing is strictly enforced, and compatibility is scored using
/// the 7-question vibe survey dimensions.
class HeartScreen extends StatefulWidget {
  const HeartScreen({super.key});

  @override
  State<HeartScreen> createState() => _HeartScreenState();
}

class _HeartScreenState extends State<HeartScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final _db = DatabaseService();
  final _sessionManager = SessionManager();
  final _fbDb = FirebaseDatabase.instance;

  // ── User Information ──
  String? _myUserId;
  String _myAnonymousName = 'Anonymous User';
  String _myGender = 'NA';
  String? _myCollegeName;
  AtriumSurveyModel? _mySurvey;

  // ── Match State ──
  AtriumMatchState _matchState = AtriumMatchState.idle;
  UserModel? _matchedUser;
  int? _matchedScore;
  bool _hasNavigatedAway = false;
  int _searchEpoch = 0;
  bool _isPollingMatch = false;

  // ── Connectivity State ──
  bool _isConnected = true;
  StreamSubscription? _connectivitySub;

  StreamSubscription? _sessionSubscription;
  StreamSubscription? _receiverSessionSub;
  StreamSubscription? _initiatorSessionSub;
  Timer? _searchTimeoutTimer;
  Timer? _searchTimer;
  int _searchSecondsRemaining = 30;

  // ── Queue State ──
  StreamSubscription? _queueSubscription;
  StreamSubscription? _rootQueueSubscription;
  Timer? _queueElapsedTimer;
  DateTime? _queueEntryTime;
  bool _isRecheckingQueue = false;

  // ── Tabs & History ──
  int _activeTab = 0; // 0 = Atrium matching, 1 = Atrium Chats
  List<SessionHistoryModel> _historySessions = [];
  bool _isLoadingHistory = false;
  final Map<String, bool> _peerOnlineStatus = {};
  final List<StreamSubscription> _statusSubscriptions = [];
  Set<String> _blockedUserIds = {};
  static List<SessionHistoryModel>? _cachedAtriumHistory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LogsService().startTracking('atrium');
    _startConnectivityMonitor();
    _init();
  }

  void _startConnectivityMonitor() {
    _connectivitySub?.cancel();
    _connectivitySub = _fbDb.ref('.info/connected').onValue.listen((event) {
      final connected = event.snapshot.value == true;
      final wasConnected = _isConnected;
      if (mounted) {
        setState(() => _isConnected = connected);
      } else {
        _isConnected = connected;
      }

      if (connected && !wasConnected && _myUserId != null) {
        // Re-sync presence, onDisconnect handlers, and pending matches on reconnect
        if (_matchState == AtriumMatchState.searching) {
          _publishSearchPresence();
          _pollForMatch();
        } else if (_matchState == AtriumMatchState.queued) {
          _publishQueuePresence();
          _recheckQueuePairing();
        } else if (_activeTab == 1) {
          _fetchHistory();
        }
      }
    }, onError: (_) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_myUserId == null) return;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // If user backgrounds/closes app while actively searching, cancel search
      // immediately so peers don't ghost-pair with an unreachable client.
      if (_matchState == AtriumMatchState.searching) {
        _cancelMatch();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_matchState == AtriumMatchState.queued) {
        _recheckQueuePairing();
      } else if (_activeTab == 1) {
        _fetchHistory();
      }
    }
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) context.go('/auth');
      return;
    }
    _myUserId = user.uid;

    final allowed = await _enforceBackendVerification();
    if (!allowed || !mounted) return;

    // Fetch user's profile details
    final userData = await _db.fetchUser(_myUserId!);
    if (userData != null && mounted) {
      setState(() {
        _myAnonymousName = userData.anonymousName ?? 'Anonymous User';
        _myGender = userData.gender ?? 'NA';
        _myCollegeName = userData.collegeName;
      });
    }

    // Clean up active search presence safely
    _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
    _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
    _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});

    // Check if user is already waiting in queue (e.g. returning from Vent)
    try {
      final userQSnap = await _fbDb.ref('Users/$_myUserId/atriumQueue').get();
      if (userQSnap.exists && userQSnap.value != null && mounted) {
        final qData = Map<dynamic, dynamic>.from(userQSnap.value as Map);
        if (qData['status'] == 'waiting') {
          final timestamp = qData['timestamp'] as int?;
          _queueEntryTime = timestamp != null
              ? DateTime.fromMillisecondsSinceEpoch(timestamp)
              : DateTime.now();
          _startQueueElapsedTimer();
          _listenToQueue();
          _listenForSessionWhileQueued();
          setState(() {
            _matchState = AtriumMatchState.queued;
          });
          _fetchHistory();
          return;
        }
      }
    } catch (_) {}

    try {
      final qSnap = await _fbDb.ref('AtriumQueue').child(_myUserId!).get();
      if (qSnap.exists && qSnap.value != null && mounted) {
        final qData = Map<dynamic, dynamic>.from(qSnap.value as Map);
        if (qData['status'] == 'waiting') {
          final timestamp = qData['timestamp'] as int?;
          _queueEntryTime = timestamp != null
              ? DateTime.fromMillisecondsSinceEpoch(timestamp)
              : DateTime.now();
          _startQueueElapsedTimer();
          _listenToQueue();
          _listenForSessionWhileQueued();
          setState(() {
            _matchState = AtriumMatchState.queued;
          });
        }
      }
    } catch (_) {}

    // Fetch user's survey responses for compatibility scoring
    try {
      final sSnap = await _fbDb.ref('Users/$_myUserId/atriumSurvey').get();
      if (sSnap.exists && sSnap.value != null && mounted) {
        _mySurvey = AtriumSurveyModel.fromJson(
          Map<dynamic, dynamic>.from(sSnap.value as Map),
        );
      }
    } catch (_) {}

    // Preload Atrium chat history (do not auto-open the last chat when tapping Atrium)
    _fetchHistory();
  }

  /// Backend verification check to securely protect Atrium access
  Future<bool> _enforceBackendVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) context.go('/auth');
      return false;
    }

    try {
      final snap = await _fbDb.ref('Users/${user.uid}').get();
      if (!snap.exists || snap.value == null) {
        if (mounted) context.go('/auth/upload-document');
        return false;
      }

      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final isBanned = data['isBanned'] == true;
      final bannedUntil = data['bannedUntil'];
      if (isBanned &&
          (bannedUntil == null ||
              (bannedUntil is num &&
                  (bannedUntil <= 0 ||
                      bannedUntil > DateTime.now().millisecondsSinceEpoch)))) {
        if (mounted) context.go('/');
        return false;
      }

      final status =
          (data['verificationStatus'] as String? ?? 'unverified').toLowerCase();
      final doc = data['authenticationDocuments'] as String?;

      if (!mounted) return false;

      // 1. If unverified or no document, redirect to upload document
      if (doc == null || doc.trim().isEmpty || status == 'unverified') {
        context.go('/upload-document');
        return false;
      }

      // 2. If pending or rejected, redirect to pending verification screen
      if (status == 'pending' || status == 'rejected') {
        context.go('/pending-verification');
        return false;
      }

      if (status != 'verified') {
        context.go('/upload-document');
        return false;
      }

      // 3. Approved: Check whether 7-question survey is completed
      final survey = data['atriumSurvey'];
      if (survey == null) {
        context.go('/atrium-survey');
        return false;
      }

      return true;
    } catch (_) {
      // Fail-closed: never grant Atrium access if verification check errors
      if (mounted) context.go('/');
      return false;
    }
  }

  /// Initiate automated direct matching with Tiered Priority:
  /// - Runs search on radar screen for 30 seconds.
  /// - Priority 1: Real-time active peers online right now.
  /// - Priority 2: Eligible queued person in AtriumQueue.
  /// - If no match found within 30 seconds, automatically transitions to the Waiting List screen!
  Future<void> _startDirectMatch() async {
    if (_myUserId == null) return;

    if (!_isConnected && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Waiting for internet connection to find a match...'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }

    _searchEpoch++;
    final epoch = _searchEpoch;
    _isPollingMatch = false;
    _hasNavigatedAway = false;
    _searchTimer?.cancel();
    _searchTimeoutTimer?.cancel();
    _queueElapsedTimer?.cancel();
    _queueSubscription?.cancel();
    _rootQueueSubscription?.cancel();
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _initiatorSessionSub?.cancel();

    setState(() {
      _matchState = AtriumMatchState.searching;
      _searchSecondsRemaining = 30;
      _matchedUser = null;
      _matchedScore = null;
    });

    // Listen for incoming matches while actively searching too, so if a peer
    // claims us first we join their session immediately instead of double-creating.
    _listenToQueue();
    _listenForSessionWhileQueued();

    // 1. Start 30-second countdown timer IMMEDIATELY
    // This is synchronous so the UI countdown ticks reliably every second without network blocking.
    _searchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted ||
          epoch != _searchEpoch ||
          _matchState != AtriumMatchState.searching) {
        timer.cancel();
        return;
      }

      setState(() {
        _searchSecondsRemaining--;
      });

      // 30 seconds reached: automatically enter the Waiting List queue!
      if (_searchSecondsRemaining <= 0) {
        timer.cancel();
        _enterQueue();
        return;
      }

      // Periodically poll for matches every 2 seconds without blocking the clock
      if (_searchSecondsRemaining % 2 == 0) {
        _pollForMatch();
      }
    });

    // 2. Safely publish search presence in the background
    _publishSearchPresence();

    // 3. Quick initial scan after brief radar warmup
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted &&
          epoch == _searchEpoch &&
          _matchState == AtriumMatchState.searching) {
        _pollForMatch();
      }
    });
  }

  /// Publish active search presence without throwing permission errors
  void _publishSearchPresence() {
    if (_myUserId == null || _matchState != AtriumMatchState.searching) return;
    try {
      final userRef = _fbDb.ref('Users/$_myUserId');
      userRef.update({
        'atriumStatus': 'searching',
        'atriumSearchTime': ServerValue.timestamp,
      }).catchError((_) {});
      userRef.child('atriumStatus').onDisconnect().remove();
      userRef.child('atriumSearchTime').onDisconnect().remove();
    } catch (_) {}

    try {
      final searchRef = _fbDb.ref('AtriumActiveSearches').child(_myUserId!);
      searchRef.set({
        'userId': _myUserId,
        'anonymousName': _myAnonymousName,
        'gender': _myGender,
        'status': 'searching',
        'timestamp': ServerValue.timestamp,
        'atriumSurvey': _mySurvey?.toJson(),
      }).catchError((_) {});
      searchRef.onDisconnect().remove();
    } catch (_) {}
  }

  /// Poll for available real-time active peers or queued candidates
  Future<bool> _pollForMatch() async {
    if (_myUserId == null ||
        _matchState != AtriumMatchState.searching ||
        _hasNavigatedAway ||
        _isPollingMatch ||
        !_isConnected) {
      return false;
    }

    _isPollingMatch = true;
    final epoch = _searchEpoch;
    bool isSearchActive() =>
        mounted &&
        epoch == _searchEpoch &&
        !_hasNavigatedAway &&
        _matchState == AtriumMatchState.searching;

    try {
      List<UserModel> activeUsers = [];
      try {
        activeUsers = await _db.fetchActiveUsers();
      } catch (_) {}
      if (!isSearchActive()) return false;

      DataSnapshot? queueSnap;
      try {
        queueSnap = await _fbDb.ref('AtriumQueue').get();
      } catch (_) {}
      if (!isSearchActive()) return false;

      DataSnapshot? activeSearchesSnap;
      try {
        activeSearchesSnap = await _fbDb.ref('AtriumActiveSearches').get();
      } catch (_) {}
      if (!isSearchActive()) return false;

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      const activeSearchFreshnessMs = 45000; // 45s window for active searchers
      const queueFreshnessMs = 30 * 60 * 1000; // 30m window for queued peers

      final queuedUserIds = <String>{};
      final queuedCandidates = <Map<String, dynamic>>[];

      // 1. Gather queued candidates from AtriumQueue root if readable
      if (queueSnap != null && queueSnap.exists && queueSnap.value != null) {
        try {
          final qMap = Map<dynamic, dynamic>.from(queueSnap.value as Map);
          for (final entry in qMap.entries) {
            final qData = Map<dynamic, dynamic>.from(entry.value as Map);
            final qUserId = qData['userId'] as String? ?? entry.key.toString();
            final qStatus = qData['status'] as String? ?? 'waiting';
            final qGender = qData['gender'] as String? ?? 'NA';
            final qTs = (qData['timestamp'] as num?)?.toInt() ?? 0;

            queuedUserIds.add(qUserId);

            if (qUserId != _myUserId &&
                qStatus == 'waiting' &&
                (qTs == 0 || (nowMs - qTs).abs() <= queueFreshnessMs) &&
                !_blockedUserIds.contains(qUserId) &&
                isAtriumGenderCompatible(_myGender, qGender)) {
              queuedCandidates.add(Map<String, dynamic>.from(qData));
            }
          }
        } catch (_) {}
      }

      // 2. Also inspect activeUsers for queued members (ONLY when status == 'waiting')
      for (final u in activeUsers) {
        if (u.userId == null || u.userId == _myUserId) continue;
        final queueStatus = u.atriumQueue?['status'] as String?;
        final isWaiting =
            queueStatus == 'waiting' ||
            (u.atriumQueue == null && u.atriumStatus == 'waiting');
        if (isWaiting) {
          queuedUserIds.add(u.userId!);
          if (!_blockedUserIds.contains(u.userId) &&
              isAtriumGenderCompatible(_myGender, u.gender ?? 'NA')) {
            final qMap = u.atriumQueue != null
                ? Map<String, dynamic>.from(u.atriumQueue!)
                : <String, dynamic>{
                    'userId': u.userId,
                    'anonymousName': u.anonymousName,
                    'gender': u.gender,
                    'status': 'waiting',
                    'atriumSurvey': u.atriumSurvey,
                    'timestamp': nowMs,
                  };
            if (!queuedCandidates.any((c) => c['userId'] == u.userId)) {
              queuedCandidates.add(qMap);
            }
          }
        }
      }

      // 3. Gather real-time searchers from AtriumActiveSearches (fresh <= 45s only)
      final realTimeSearcherModels = <UserModel>[];
      if (activeSearchesSnap != null &&
          activeSearchesSnap.exists &&
          activeSearchesSnap.value != null) {
        try {
          final sMap = Map<dynamic, dynamic>.from(activeSearchesSnap.value as Map);
          for (final entry in sMap.entries) {
            final sData = Map<dynamic, dynamic>.from(entry.value as Map);
            final sUserId = sData['userId'] as String? ?? entry.key.toString();
            final sGender = sData['gender'] as String? ?? 'NA';
            final sStatus = sData['status'] as String? ?? 'searching';
            final sTs = (sData['timestamp'] as num?)?.toInt() ?? 0;

            if (sUserId == _myUserId) continue;
            if (sStatus != 'searching') continue;
            if (sTs > 0 && (nowMs - sTs) > activeSearchFreshnessMs) continue;
            if (_blockedUserIds.contains(sUserId)) continue;
            if (queuedUserIds.contains(sUserId)) continue;
            if (!isAtriumGenderCompatible(_myGender, sGender)) continue;

            Map<String, dynamic>? surveyMap;
            if (sData['atriumSurvey'] != null) {
              try {
                surveyMap = Map<String, dynamic>.from(sData['atriumSurvey'] as Map);
              } catch (_) {}
            }
            realTimeSearcherModels.add(UserModel(
              userId: sUserId,
              anonymousName: sData['anonymousName'] as String? ?? 'Anonymous',
              gender: sGender,
              atriumSurvey: surveyMap,
            ));
          }
        } catch (_) {}
      }

      // 4. Also inspect activeUsers with atriumStatus == 'searching'
      for (final u in activeUsers) {
        if (u.userId == null || u.userId == _myUserId) continue;
        if (u.atriumStatus == 'searching' &&
            !_blockedUserIds.contains(u.userId) &&
            !queuedUserIds.contains(u.userId) &&
            isAtriumGenderCompatible(_myGender, u.gender ?? 'NA')) {
          if (!realTimeSearcherModels.any((m) => m.userId == u.userId)) {
            realTimeSearcherModels.add(u);
          }
        }
      }

      // ── PRIORITY 1: REAL-TIME ACTIVE ATRIUM SEARCHERS ONLY ──
      // Never match random users who are not actively searching in Atrium.
      if (realTimeSearcherModels.isNotEmpty) {
        final scoredCandidates = <UserModel, int>{};
        for (final candidate in realTimeSearcherModels) {
          final candidateSurvey = candidate.atriumSurvey != null
              ? AtriumSurveyModel.fromJson(candidate.atriumSurvey!)
              : null;
          scoredCandidates[candidate] = AtriumSurveyModel.calculateCompatibility(
            _mySurvey,
            candidateSurvey,
          );
        }

        realTimeSearcherModels.sort((a, b) {
          final scoreA = scoredCandidates[a] ?? 70;
          final scoreB = scoredCandidates[b] ?? 70;
          return scoreB.compareTo(scoreA);
        });

        for (final candidate in realTimeSearcherModels) {
          if (!isSearchActive()) return false;
          final peerId = candidate.userId;
          if (peerId == null) continue;

          // Verify peer is STILL actively searching right now before pairing
          try {
            final peerStatusSnap = await _fbDb
                .ref('Users/$peerId/atriumStatus')
                .get()
                .timeout(const Duration(seconds: 3));
            if (!isSearchActive()) return false;
            if (peerStatusSnap.value != 'searching') {
              continue;
            }
          } catch (_) {
            continue;
          }

          final matchScore = scoredCandidates[candidate] ?? 85;
          if (!isSearchActive()) return false;

          // Cleanup our own search presence
          _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
          _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
          _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});

          setState(() {
            _matchState = AtriumMatchState.matched;
            _matchedUser = candidate;
            _matchedScore = matchScore;
          });

          await _connectWithPeer(candidate, epoch: epoch);
          return true;
        }
      }

      // ── PRIORITY 2: QUEUED CANDIDATES (ATOMIC CLAIM) ──
      if (queuedCandidates.isNotEmpty) {
        final scoredQueued = <Map<String, dynamic>, int>{};
        for (final qc in queuedCandidates) {
          AtriumSurveyModel? qcSurvey;
          if (qc['atriumSurvey'] != null) {
            try {
              qcSurvey = AtriumSurveyModel.fromJson(
                Map<dynamic, dynamic>.from(qc['atriumSurvey'] as Map),
              );
            } catch (_) {}
          }
          scoredQueued[qc] = AtriumSurveyModel.calculateCompatibility(
            _mySurvey,
            qcSurvey,
          );
        }

        queuedCandidates.sort((a, b) {
          final scoreA = scoredQueued[a] ?? 70;
          final scoreB = scoredQueued[b] ?? 70;
          if (scoreA != scoreB) return scoreB.compareTo(scoreA);
          final timeA = a['timestamp'] as int? ?? 0;
          final timeB = b['timestamp'] as int? ?? 0;
          return timeA.compareTo(timeB);
        });

        for (final topQueued in queuedCandidates) {
          if (!isSearchActive()) return false;

          final peerUserId = topQueued['userId'] as String;
          final peerAnonymousName =
              topQueued['anonymousName'] as String? ?? 'Anonymous Peer';
          final matchScore = scoredQueued[topQueued] ?? 85;
          final sessionId =
              'heart_${DateTime.now().millisecondsSinceEpoch}_${_myUserId!.substring(0, 4)}';

          final matchUpdate = {
            'status': 'matched',
            'matchedWithUserId': _myUserId,
            'matchedUserName': _myAnonymousName,
            'matchedScore': matchScore,
            'sessionId': sessionId,
            'matchedTimestamp': ServerValue.timestamp,
          };

          // Atomically claim the peer's queue node so two searchers never double-match
          // and a peer who just cancelled cannot be ghost-matched.
          bool claimed = false;
          try {
            final txResult = await _fbDb
                .ref('Users/$peerUserId/atriumQueue')
                .runTransaction((currentData) {
              if (currentData == null) return Transaction.abort();
              final map = Map<dynamic, dynamic>.from(currentData as Map);
              if (map['status'] != 'waiting') return Transaction.abort();
              map.addAll(matchUpdate);
              return Transaction.success(map);
            });
            claimed = txResult.committed;
          } catch (_) {
            claimed = false;
          }

          if (!claimed) continue;

          // If WE cancelled while the transaction was in flight, roll back peer's queue status
          if (!isSearchActive()) {
            _fbDb.ref('Users/$peerUserId/atriumQueue').update({
              'status': 'waiting',
              'matchedWithUserId': null,
              'matchedUserName': null,
              'matchedScore': null,
              'sessionId': null,
            }).catchError((_) {});
            return false;
          }

          final session = SessionModel(
            sessionId: sessionId,
            sessionInitiatorId: _myUserId,
            sessionInitiatorAnonymousName: _myAnonymousName,
            receiverId: peerUserId,
            receiverAnonymousName: peerAnonymousName,
            members: [_myUserId!, peerUserId],
            membersToCharacterMap: {
              _myUserId!: _myAnonymousName,
              peerUserId: peerAnonymousName,
            },
            category: 'HeartConnect',
            isActive: true,
            sessionStartTime: DateTime.now().millisecondsSinceEpoch,
          );

          await _fbDb
              .ref('Sessions')
              .child(session.sessionId!)
              .set(session.toJson())
              .catchError((_) {});

          _fbDb
              .ref('AtriumQueue')
              .child(peerUserId)
              .update(matchUpdate)
              .catchError((_) {});

          // Cleanup my own search presence & listeners
          _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
          _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
          _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});
          _queueSubscription?.cancel();
          _rootQueueSubscription?.cancel();
          _sessionSubscription?.cancel();
          _receiverSessionSub?.cancel();
          _initiatorSessionSub?.cancel();

          _hasNavigatedAway = true;
          setState(() {
            _matchState = AtriumMatchState.matched;
            _matchedUser = UserModel(
              userId: peerUserId,
              anonymousName: peerAnonymousName,
            );
            _matchedScore = matchScore;
          });

          Future.delayed(const Duration(milliseconds: 1400), () async {
            if (!mounted || epoch != _searchEpoch) return;
            await context.push('/chat/${session.sessionId}');
            if (!mounted) return;
            setState(() {
              _hasNavigatedAway = false;
              _matchState = AtriumMatchState.idle;
            });
            _fetchHistory();
          });
          return true;
        }
      }
    } catch (_) {
    } finally {
      _isPollingMatch = false;
    }

    return false;
  }

  /// Enter Atrium Standby Queue
  Future<void> _enterQueue() async {
    if (_myUserId == null) return;

    _searchTimer?.cancel();
    _queueEntryTime = DateTime.now();

    // 1. Transition state to queued IMMEDIATELY so the Waiting List UI appears instantly!
    if (mounted) {
      setState(() {
        _matchState = AtriumMatchState.queued;
      });
    }

    // 2. Safely publish queue presence to database in background
    _publishQueuePresence();

    // 4. Listen for incoming match events
    _listenToQueue();
    _listenForSessionWhileQueued();
  }

  /// Safely register in queue with zero unhandled permissions
  void _publishQueuePresence() {
    if (_myUserId == null) return;

    final queuePayload = {
      'userId': _myUserId,
      'anonymousName': _myAnonymousName,
      'gender': _myGender,
      'collegeName': _myCollegeName ?? '',
      'status': 'waiting',
      'timestamp': ServerValue.timestamp,
      'atriumSurvey': _mySurvey?.toJson(),
    };

    // Clean up active search presence
    _fbDb.ref('Users/$_myUserId/atriumStatus').set('waiting').catchError((_) {});
    _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});

    // Write queue entry under Users node (100% permitted by rules)
    try {
      final userQueueRef = _fbDb.ref('Users/$_myUserId/atriumQueue');
      userQueueRef.set(queuePayload).catchError((_) {});
      userQueueRef.onDisconnect().remove();
      _fbDb.ref('Users/$_myUserId/atriumStatus').onDisconnect().remove();
    } catch (_) {}

    // Fallback: Also write to AtriumQueue root if permitted
    try {
      final queueRef = _fbDb.ref('AtriumQueue').child(_myUserId!);
      queueRef.set(queuePayload).catchError((_) {});
      queueRef.onDisconnect().remove();
    } catch (_) {}
  }

  void _startQueueElapsedTimer() {
    _queueElapsedTimer?.cancel();
  }

  /// Manually recheck pairing status while in the Atrium Standby Queue
  Future<void> _recheckQueuePairing() async {
    if (_isRecheckingQueue || _myUserId == null || !mounted) return;

    setState(() {
      _isRecheckingQueue = true;
    });

    try {
      // 1. Check if an incoming match already assigned a session to this user
      DataSnapshot? userQueueSnap;
      try {
        userQueueSnap = await _fbDb.ref('Users/$_myUserId/atriumQueue').get();
      } catch (_) {}

      if (userQueueSnap != null &&
          userQueueSnap.exists &&
          userQueueSnap.value != null) {
        final qData = Map<dynamic, dynamic>.from(userQueueSnap.value as Map);
        final status = qData['status'] as String?;
        final sessionId = qData['sessionId'] as String?;
        if (status == 'matched' && sessionId != null) {
          _queueElapsedTimer?.cancel();
          _queueSubscription?.cancel();
          _sessionSubscription?.cancel();
          _hasNavigatedAway = true;

          final peerName =
              qData['matchedUserName'] as String? ?? 'Anonymous Match';
          final score = qData['matchedScore'] as int? ?? 85;
          final peerUserId = qData['matchedWithUserId'] as String?;

          _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
          _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
          _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});

          if (mounted) {
            setState(() {
              _isRecheckingQueue = false;
              _matchState = AtriumMatchState.matched;
              _matchedUser = UserModel(
                userId: peerUserId,
                anonymousName: peerName,
              );
              _matchedScore = score;
            });
            Future.delayed(const Duration(milliseconds: 1400), () {
              if (mounted) {
                context.push('/chat/$sessionId');
              }
            });
          }
          return;
        }
      }

      // 2. Check active Sessions node for a recently formed session with current user
      //    using rule-permitted indexed queries (receiverId & sessionInitiatorId).
      final sessionEntries = <String, Map<dynamic, dynamic>>{};
      try {
        final results = await Future.wait([
          _fbDb
              .ref('Sessions')
              .orderByChild('receiverId')
              .equalTo(_myUserId)
              .get(),
          _fbDb
              .ref('Sessions')
              .orderByChild('sessionInitiatorId')
              .equalTo(_myUserId)
              .get(),
        ]);
        for (final snap in results) {
          if (snap.exists && snap.value != null) {
            final m = Map<dynamic, dynamic>.from(snap.value as Map);
            for (final e in m.entries) {
              if (e.value is Map) {
                sessionEntries[e.key.toString()] =
                    Map<dynamic, dynamic>.from(e.value as Map);
              }
            }
          }
        }
      } catch (_) {}

      if (sessionEntries.isNotEmpty) {
        final queueStart = _queueEntryTime?.millisecondsSinceEpoch ?? 0;
        for (final entry in sessionEntries.entries) {
          try {
            final session = SessionModel.fromJson(entry.value);
            if (session.sessionId != null &&
                session.sessionId!.startsWith('heart_') &&
                session.isActive &&
                session.members != null &&
                session.members!.contains(_myUserId)) {
              if (session.sessionStartTime == null ||
                  session.sessionStartTime! >= queueStart - 10000) {
                _hasNavigatedAway = true;
                _queueSubscription?.cancel();
                _rootQueueSubscription?.cancel();
                _queueElapsedTimer?.cancel();
                _sessionSubscription?.cancel();
                _receiverSessionSub?.cancel();
                _initiatorSessionSub?.cancel();
                _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
                _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
                _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});

                String peerName = 'Anonymous Match';
                String? peerId;
                if (session.membersToCharacterMap != null) {
                  for (final m in session.membersToCharacterMap!.entries) {
                    if (m.key != _myUserId) {
                      peerName = m.value;
                      peerId = m.key;
                      break;
                    }
                  }
                }
                peerId ??= session.members!.firstWhere(
                  (m) => m != _myUserId,
                  orElse: () => '',
                );

                if (mounted) {
                  setState(() {
                    _isRecheckingQueue = false;
                    _matchState = AtriumMatchState.matched;
                    _matchedUser = UserModel(
                      userId: peerId,
                      anonymousName: peerName,
                    );
                    _matchedScore = 88;
                  });
                  Future.delayed(const Duration(milliseconds: 1400), () {
                    if (mounted) {
                      context.push('/chat/${session.sessionId}');
                    }
                  });
                }
                return;
              }
            }
          } catch (_) {}
        }
      }

      // 3. Actively check if an opposite-gender member is available right now
      final matched = await _attemptPairingFromQueue();
      if (matched) return;

      // 4. Ensure queue registration is active and fresh
      _publishQueuePresence();

      // Brief animation pause for smooth tactile feedback
      await Future.delayed(const Duration(milliseconds: 500));

      // 5. Notify user that check finished and they are confirmed in queue
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: NB.surfaceContainer,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: NB.acidLime, width: 2),
            ),
            content: Row(
              children: [
                const Icon(Icons.refresh_rounded, color: NB.acidLime, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'QUEUE CHECKED // No matching partner online yet. You remain at top priority for incoming members.',
                    style: NB.mono(
                      size: 11,
                      color: NB.textPrimary,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _isRecheckingQueue = false;
        });
      }
    }
  }

  /// Look for available candidates while in queue and match if possible
  Future<bool> _attemptPairingFromQueue() async {
    if (_myUserId == null || _matchState != AtriumMatchState.queued) {
      return false;
    }

    try {
      List<UserModel> activeUsers = [];
      try {
        activeUsers = await _db.fetchActiveUsers();
      } catch (_) {}

      DataSnapshot? queueSnap;
      try {
        queueSnap = await _fbDb.ref('AtriumQueue').get();
      } catch (_) {}

      DataSnapshot? activeSearchesSnap;
      try {
        activeSearchesSnap = await _fbDb.ref('AtriumActiveSearches').get();
      } catch (_) {}

      final queuedCandidates = <Map<String, dynamic>>[];
      final realTimeCandidates = <UserModel>[];

      // 1. Gather real-time searchers from AtriumActiveSearches
      if (activeSearchesSnap != null &&
          activeSearchesSnap.exists &&
          activeSearchesSnap.value != null) {
        try {
          final sMap = Map<dynamic, dynamic>.from(activeSearchesSnap.value as Map);
          for (final entry in sMap.entries) {
            final sData = Map<dynamic, dynamic>.from(entry.value as Map);
            final sUserId = sData['userId'] as String? ?? entry.key.toString();
            final sGender = sData['gender'] as String? ?? 'NA';

            if (sUserId == _myUserId) continue;
            if (_blockedUserIds.contains(sUserId)) continue;
            if (!isAtriumGenderCompatible(_myGender, sGender)) continue;

            Map<String, dynamic>? surveyMap;
            if (sData['atriumSurvey'] != null) {
              try {
                surveyMap = Map<String, dynamic>.from(sData['atriumSurvey'] as Map);
              } catch (_) {}
            }
            realTimeCandidates.add(UserModel(
              userId: sUserId,
              anonymousName: sData['anonymousName'] as String? ?? 'Anonymous',
              gender: sGender,
              atriumSurvey: surveyMap,
            ));
          }
        } catch (_) {}
      }

      // 2. Also search activeUsers with atriumStatus == 'searching'
      for (final u in activeUsers) {
        if (u.userId == null || u.userId == _myUserId) continue;
        if (u.atriumStatus == 'searching' &&
            !_blockedUserIds.contains(u.userId) &&
            isAtriumGenderCompatible(_myGender, u.gender ?? 'NA')) {
          if (!realTimeCandidates.any((c) => c.userId == u.userId)) {
            realTimeCandidates.add(u);
          }
        }
      }

      // Priority 1: Match with a real-time searching peer if available
      if (realTimeCandidates.isNotEmpty) {
        final scored = <UserModel, int>{};
        for (final candidate in realTimeCandidates) {
          final candidateSurvey = candidate.atriumSurvey != null
              ? AtriumSurveyModel.fromJson(candidate.atriumSurvey!)
              : null;
          scored[candidate] = AtriumSurveyModel.calculateCompatibility(
            _mySurvey,
            candidateSurvey,
          );
        }
        realTimeCandidates.sort((a, b) => (scored[b] ?? 70).compareTo(scored[a] ?? 70));

        final top = realTimeCandidates.first;
        final score = scored[top] ?? 85;

        final sessionId =
            'heart_${DateTime.now().millisecondsSinceEpoch}_${_myUserId!.substring(0, 4)}';
        final session = SessionModel(
          sessionId: sessionId,
          sessionInitiatorId: _myUserId,
          sessionInitiatorAnonymousName: _myAnonymousName,
          receiverId: top.userId,
          receiverAnonymousName: top.anonymousName,
          members: [_myUserId!, top.userId!],
          membersToCharacterMap: {
            _myUserId!: _myAnonymousName,
            top.userId!: top.anonymousName ?? 'Anonymous Match',
          },
          category: 'HeartConnect',
          isActive: true,
          sessionStartTime: DateTime.now().millisecondsSinceEpoch,
        );

        await _fbDb.ref('Sessions').child(session.sessionId!).set(session.toJson()).catchError((_) {});

        final matchUpdate = {
          'status': 'matched',
          'matchedWithUserId': _myUserId,
          'matchedUserName': _myAnonymousName,
          'matchedScore': score,
          'sessionId': session.sessionId,
          'matchedTimestamp': ServerValue.timestamp,
        };

        _fbDb.ref('Users/${top.userId}/atriumStatus').remove().catchError((_) {});
        _fbDb.ref('AtriumActiveSearches').child(top.userId!).remove().catchError((_) {});
        _fbDb.ref('Users/${top.userId}/atriumQueue').update(matchUpdate).catchError((_) {});

        _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
        _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
        _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});

        _hasNavigatedAway = true;
        if (mounted) {
          setState(() {
            _isRecheckingQueue = false;
            _matchState = AtriumMatchState.matched;
            _matchedUser = top;
            _matchedScore = score;
          });
          Future.delayed(const Duration(milliseconds: 1400), () {
            if (mounted) {
              context.push('/chat/${session.sessionId}');
            }
          });
        }
        return true;
      }

      // Priority 2: Check for other queued candidates
      if (queueSnap != null && queueSnap.exists && queueSnap.value != null) {
        try {
          final qMap = Map<dynamic, dynamic>.from(queueSnap.value as Map);
          for (final entry in qMap.entries) {
            final qData = Map<dynamic, dynamic>.from(entry.value as Map);
            final qUserId = qData['userId'] as String? ?? entry.key.toString();
            final qStatus = qData['status'] as String? ?? 'waiting';
            final qGender = qData['gender'] as String? ?? 'NA';

            if (qUserId != _myUserId &&
                qStatus == 'waiting' &&
                !_blockedUserIds.contains(qUserId) &&
                isAtriumGenderCompatible(_myGender, qGender)) {
              queuedCandidates.add(Map<String, dynamic>.from(qData));
            }
          }
        } catch (_) {}
      }

      for (final u in activeUsers) {
        if (u.userId == null || u.userId == _myUserId) continue;
        if ((u.atriumQueue != null || u.atriumStatus == 'waiting') &&
            !_blockedUserIds.contains(u.userId) &&
            isAtriumGenderCompatible(_myGender, u.gender ?? 'NA')) {
          if (!queuedCandidates.any((c) => c['userId'] == u.userId)) {
            final qMap = u.atriumQueue != null
                ? Map<String, dynamic>.from(u.atriumQueue!)
                : <String, dynamic>{
                    'userId': u.userId,
                    'anonymousName': u.anonymousName,
                    'gender': u.gender,
                    'atriumSurvey': u.atriumSurvey,
                    'timestamp': DateTime.now().millisecondsSinceEpoch,
                  };
            queuedCandidates.add(qMap);
          }
        }
      }

      if (queuedCandidates.isNotEmpty) {
        final scoredQueued = <Map<String, dynamic>, int>{};
        for (final qc in queuedCandidates) {
          AtriumSurveyModel? qcSurvey;
          if (qc['atriumSurvey'] != null) {
            try {
              qcSurvey = AtriumSurveyModel.fromJson(
                Map<dynamic, dynamic>.from(qc['atriumSurvey'] as Map),
              );
            } catch (_) {}
          }
          scoredQueued[qc] = AtriumSurveyModel.calculateCompatibility(
            _mySurvey,
            qcSurvey,
          );
        }

        queuedCandidates.sort((a, b) {
          final scoreA = scoredQueued[a] ?? 70;
          final scoreB = scoredQueued[b] ?? 70;
          if (scoreA != scoreB) return scoreB.compareTo(scoreA);
          final timeA = a['timestamp'] as int? ?? 0;
          final timeB = b['timestamp'] as int? ?? 0;
          return timeA.compareTo(timeB);
        });

        final topQueued = queuedCandidates.first;
        final peerUserId = topQueued['userId'] as String;
        final peerAnonymousName =
            topQueued['anonymousName'] as String? ?? 'Anonymous Peer';
        final matchScore = scoredQueued[topQueued] ?? 85;

        final sessionId =
            'heart_${DateTime.now().millisecondsSinceEpoch}_${_myUserId!.substring(0, 4)}';
        final session = SessionModel(
          sessionId: sessionId,
          sessionInitiatorId: _myUserId,
          sessionInitiatorAnonymousName: _myAnonymousName,
          receiverId: peerUserId,
          receiverAnonymousName: peerAnonymousName,
          members: [_myUserId!, peerUserId],
          membersToCharacterMap: {
            _myUserId!: _myAnonymousName,
            peerUserId: peerAnonymousName,
          },
          category: 'HeartConnect',
          isActive: true,
          sessionStartTime: DateTime.now().millisecondsSinceEpoch,
        );

        await _fbDb.ref('Sessions').child(session.sessionId!).set(session.toJson()).catchError((_) {});

        final matchUpdate = {
          'status': 'matched',
          'matchedWithUserId': _myUserId,
          'matchedUserName': _myAnonymousName,
          'matchedScore': matchScore,
          'sessionId': session.sessionId,
          'matchedTimestamp': ServerValue.timestamp,
        };

        _fbDb.ref('Users/$peerUserId/atriumQueue').update(matchUpdate).catchError((_) {});
        _fbDb.ref('AtriumQueue').child(peerUserId).update(matchUpdate).catchError((_) {});

        _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
        _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
        _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});

        _hasNavigatedAway = true;
        if (mounted) {
          setState(() {
            _isRecheckingQueue = false;
            _matchState = AtriumMatchState.matched;
            _matchedUser = UserModel(
              userId: peerUserId,
              anonymousName: peerAnonymousName,
            );
            _matchedScore = matchScore;
          });
          Future.delayed(const Duration(milliseconds: 1400), () {
            if (mounted) {
              context.push('/chat/${session.sessionId}');
            }
          });
        }
        return true;
      }
    } catch (_) {}

    return false;
  }

  /// Leave the Atrium Standby Queue
  Future<void> _leaveQueue() async {
    _searchEpoch++;
    _isPollingMatch = false;
    _searchTimer?.cancel();
    _queueElapsedTimer?.cancel();
    _queueSubscription?.cancel();
    _rootQueueSubscription?.cancel();
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _initiatorSessionSub?.cancel();

    if (_myUserId != null) {
      _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
      _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
      _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
      _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});
      _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});
    }

    if (mounted) {
      setState(() {
        _matchState = AtriumMatchState.idle;
        _searchSecondsRemaining = 30;
        _matchedUser = null;
        _matchedScore = null;
        _queueEntryTime = null;
      });
    }
  }

  /// Listen for match events on current user's queue entry
  void _listenToQueue() {
    _queueSubscription?.cancel();
    _rootQueueSubscription?.cancel();
    if (_myUserId == null) return;

    void handleQueueData(Map<dynamic, dynamic> data) {
      if (!mounted || _hasNavigatedAway) return;
      if (_matchState != AtriumMatchState.queued &&
          _matchState != AtriumMatchState.searching) {
        return;
      }
      final status = data['status'] as String?;
      final sessionId = data['sessionId'] as String?;

      if (status == 'matched' && sessionId != null) {
        _searchEpoch++;
        _searchTimer?.cancel();
        _queueElapsedTimer?.cancel();
        _queueSubscription?.cancel();
        _rootQueueSubscription?.cancel();
        _sessionSubscription?.cancel();
        _receiverSessionSub?.cancel();
        _initiatorSessionSub?.cancel();
        _hasNavigatedAway = true;

        final peerName =
            data['matchedUserName'] as String? ?? 'Anonymous Match';
        final score = data['matchedScore'] as int? ?? 85;
        final peerUserId = data['matchedWithUserId'] as String?;

        // Clean up self from queue & search presence
        _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
        _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
        _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
        _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});
        _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});

        setState(() {
          _matchState = AtriumMatchState.matched;
          _matchedUser = UserModel(
            userId: peerUserId,
            anonymousName: peerName,
          );
          _matchedScore = score;
        });

        Future.delayed(const Duration(milliseconds: 1400), () async {
          if (!mounted) return;
          await context.push('/chat/$sessionId');
          if (!mounted) return;
          setState(() {
            _hasNavigatedAway = false;
            _matchState = AtriumMatchState.idle;
          });
          _fetchHistory();
        });
      }
    }

    // 1. Listen on user's own queue node (guaranteed permitted)
    _queueSubscription = _fbDb
        .ref('Users/$_myUserId/atriumQueue')
        .onValue
        .listen((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        try {
          final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          handleQueueData(data);
        } catch (_) {}
      }
    }, onError: (_) {});

    // 2. Also listen on AtriumQueue fallback safely (stored so it cancels cleanly)
    try {
      _rootQueueSubscription = _fbDb
          .ref('AtriumQueue')
          .child(_myUserId!)
          .onValue
          .listen((event) {
        if (event.snapshot.exists && event.snapshot.value != null) {
          try {
            final data = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            handleQueueData(data);
          } catch (_) {}
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  /// Backup listener for new active sessions while searching or in queue.
  /// Uses indexed per-user queries permitted by RTDB security rules.
  void _listenForSessionWhileQueued() {
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _initiatorSessionSub?.cancel();
    if (_myUserId == null) return;

    void handleSessionsSnapshot(DataSnapshot snapshot) {
      if (!mounted || _hasNavigatedAway) return;
      if (_matchState != AtriumMatchState.queued &&
          _matchState != AtriumMatchState.searching) {
        return;
      }
      if (!snapshot.exists || snapshot.value == null) return;
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);

      final cutoffTime = _matchState == AtriumMatchState.queued
          ? (_queueEntryTime?.millisecondsSinceEpoch ?? 0) - 5000
          : DateTime.now().millisecondsSinceEpoch - 15000;

      for (final entry in map.entries) {
        try {
          final session = SessionModel.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
          if (session.sessionId == null ||
              !session.sessionId!.startsWith('heart_')) {
            continue;
          }
          if (!session.isActive) continue;
          final isMember = (session.members != null &&
                  session.members!.contains(_myUserId)) ||
              session.receiverId == _myUserId ||
              session.sessionInitiatorId == _myUserId;
          if (!isMember) continue;

          if (session.sessionStartTime != null &&
              session.sessionStartTime! >= cutoffTime) {
            _searchEpoch++;
            _hasNavigatedAway = true;
            _searchTimer?.cancel();
            _queueSubscription?.cancel();
            _rootQueueSubscription?.cancel();
            _queueElapsedTimer?.cancel();
            _sessionSubscription?.cancel();
            _receiverSessionSub?.cancel();
            _initiatorSessionSub?.cancel();
            _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
            _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
            _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
            _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});
            _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});

            String peerName = 'Anonymous Match';
            String? peerId;
            if (session.membersToCharacterMap != null) {
              for (final m in session.membersToCharacterMap!.entries) {
                if (m.key != _myUserId) {
                  peerName = m.value;
                  peerId = m.key;
                  break;
                }
              }
            }
            peerId ??= session.members?.firstWhere(
              (m) => m != _myUserId,
              orElse: () => '',
            );

            setState(() {
              _matchState = AtriumMatchState.matched;
              _matchedUser = UserModel(
                userId: peerId,
                anonymousName: peerName,
              );
              _matchedScore = 88;
            });

            Future.delayed(const Duration(milliseconds: 1400), () async {
              if (!mounted) return;
              await context.push('/chat/${session.sessionId}');
              if (!mounted) return;
              setState(() {
                _hasNavigatedAway = false;
                _matchState = AtriumMatchState.idle;
              });
              _fetchHistory();
            });
            return;
          }
        } catch (_) {}
      }
    }

    _receiverSessionSub = _fbDb
        .ref('Sessions')
        .orderByChild('receiverId')
        .equalTo(_myUserId)
        .onValue
        .listen((event) => handleSessionsSnapshot(event.snapshot),
            onError: (_) {});

    _initiatorSessionSub = _fbDb
        .ref('Sessions')
        .orderByChild('sessionInitiatorId')
        .equalTo(_myUserId)
        .onValue
        .listen((event) => handleSessionsSnapshot(event.snapshot),
            onError: (_) {});
  }

  /// Automatically connect directly with candidate and open chat session
  Future<void> _connectWithPeer(UserModel peer, {int? epoch}) async {
    if (_myUserId == null || peer.userId == null) return;
    final activeEpoch = epoch ?? _searchEpoch;
    bool isStillActive() =>
        mounted && activeEpoch == _searchEpoch && !_hasNavigatedAway;

    Future<void> openChatSession(String sessionId) async {
      if (!isStillActive()) return;
      _hasNavigatedAway = true;
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted || activeEpoch != _searchEpoch) return;
      await context.push('/chat/$sessionId');
      if (!mounted) return;
      setState(() {
        _hasNavigatedAway = false;
        _matchState = AtriumMatchState.idle;
      });
      _fetchHistory();
    }

    Future<void> createAndOpenDirectSession() async {
      if (!isStillActive()) return;
      final peerUserId = peer.userId!;
      final peerAnonymousName = peer.anonymousName ?? 'Anonymous Peer';
      final sessionId =
          'heart_${DateTime.now().millisecondsSinceEpoch}_${_myUserId!.substring(0, 4)}';
      final session = SessionModel(
        sessionId: sessionId,
        sessionInitiatorId: _myUserId,
        sessionInitiatorAnonymousName: _myAnonymousName,
        receiverId: peerUserId,
        receiverAnonymousName: peerAnonymousName,
        members: [_myUserId!, peerUserId],
        membersToCharacterMap: {
          _myUserId!: _myAnonymousName,
          peerUserId: peerAnonymousName,
        },
        category: 'HeartConnect',
        isActive: true,
        sessionStartTime: DateTime.now().millisecondsSinceEpoch,
      );

      await _fbDb.ref('Sessions').child(sessionId).set(session.toJson());
      if (!isStillActive()) return;

      final matchUpdate = {
        'status': 'matched',
        'matchedWithUserId': _myUserId,
        'matchedUserName': _myAnonymousName,
        'matchedScore': _matchedScore,
        'sessionId': sessionId,
        'matchedTimestamp': ServerValue.timestamp,
      };
      _fbDb.ref('Users/$peerUserId/atriumQueue').update(matchUpdate).catchError((_) {});
      _fbDb.ref('AtriumQueue').child(peerUserId).update(matchUpdate).catchError((_) {});

      await openChatSession(sessionId);
    }

    try {
      await _sessionManager.sendConnectionRequest(
        senderId: _myUserId!,
        senderAnonymousName: _myAnonymousName,
        senderGender: _myGender,
        receiverId: peer.userId!,
        receiverAnonymousName: peer.anonymousName ?? 'Anonymous Peer',
        category: 'Atrium Direct',
        fragmentType: 'HEART',
      );
      if (!isStillActive()) return;

      // Direct Atrium Match: create the heart_ session immediately so neither user hangs
      await createAndOpenDirectSession();
    } on ConnectionRequestBlockedException catch (error) {
      if (!isStillActive()) return;

      if (error.reason == ConnectionRequestBlockReason.userBanned) {
        setState(() {
          _hasNavigatedAway = false;
          _matchState = AtriumMatchState.idle;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.customMessage ??
                  'Your account is currently restricted from starting new chats.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      if (error.reason == ConnectionRequestBlockReason.sessionExists &&
          error.session?.sessionId != null) {
        await openChatSession(error.session!.sessionId!);
        return;
      }

      if (error.reason == ConnectionRequestBlockReason.incomingRequestExists &&
          error.request != null) {
        // Peer already initiated matching with me → accept & create session instantly!
        try {
          final session = _sessionManager.createSessionFromRequest(
            error.request!,
            _myUserId!,
            _myAnonymousName,
          );
          if (!isStillActive()) return;
          await _fbDb
              .ref('Sessions')
              .child(session.sessionId!)
              .set(session.toJson());
          await _fbDb
              .ref('ConnectionRequests')
              .child(error.request!.requestId!)
              .update({
            'requestStatus': 'accepted',
            'sessionId': session.sessionId,
            'statusTimestamp': ServerValue.timestamp,
          });

          await openChatSession(session.sessionId!);
          return;
        } catch (_) {}
      }

      // Outgoing request already pending or fallback: create direct session so user never hangs
      await createAndOpenDirectSession();
    } catch (_) {
      if (!isStillActive()) return;
      try {
        await createAndOpenDirectSession();
      } catch (_) {
        if (mounted) {
          setState(() {
            _hasNavigatedAway = false;
            _matchState = AtriumMatchState.idle;
          });
        }
      }
    }
  }

  void _cancelMatch() {
    _searchEpoch++;
    _isPollingMatch = false;
    _hasNavigatedAway = false;
    _searchTimer?.cancel();
    _searchTimeoutTimer?.cancel();
    _queueSubscription?.cancel();
    _rootQueueSubscription?.cancel();
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _initiatorSessionSub?.cancel();
    if (_myUserId != null) {
      _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
      _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
      _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});
    }
    if (mounted) {
      setState(() {
        _matchState = AtriumMatchState.idle;
        _searchSecondsRemaining = 30;
        _matchedUser = null;
        _matchedScore = null;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    LogsService().stopTracking('atrium');
    _searchEpoch++;
    _isPollingMatch = false;
    _connectivitySub?.cancel();
    _searchTimer?.cancel();
    _searchTimeoutTimer?.cancel();
    _queueElapsedTimer?.cancel();
    _sessionSubscription?.cancel();
    _receiverSessionSub?.cancel();
    _initiatorSessionSub?.cancel();
    _queueSubscription?.cancel();
    _rootQueueSubscription?.cancel();
    if (_myUserId != null) {
      _fbDb.ref('Users/$_myUserId/atriumStatus').remove().catchError((_) {});
      _fbDb.ref('Users/$_myUserId/atriumSearchTime').remove().catchError((_) {});
      _fbDb.ref('AtriumActiveSearches').child(_myUserId!).remove().catchError((_) {});
      // Note: If user is queued (and navigated back to Vent), do NOT delete their queue entry!
      // It is safely preserved in Users/$_myUserId/atriumQueue and cleaned up by onDisconnect().remove()
      if (_matchState != AtriumMatchState.queued) {
        _fbDb.ref('Users/$_myUserId/atriumQueue').remove().catchError((_) {});
        _fbDb.ref('AtriumQueue').child(_myUserId!).remove().catchError((_) {});
      }
    }
    for (var sub in _statusSubscriptions) {
      sub.cancel();
    }
    _statusSubscriptions.clear();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _matchState != AtriumMatchState.searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _matchState == AtriumMatchState.searching) {
          _cancelMatch();
        }
      },
      child: Container(
        color: NB.bg,
        child: SafeArea(
          child: Column(
            children: [
              if (!_isConnected)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: Colors.amber,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 14, color: Colors.black),
                      const SizedBox(width: 6),
                      Text(
                        'CONNECTION LOST · RECONNECTING...',
                        style: NB.mono(
                          size: 10,
                          color: Colors.black,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              const SduiSlot(placement: 'atrium_top'),
              Expanded(
                child: switch (_matchState) {
                  AtriumMatchState.idle => _buildIdleUI(),
                  AtriumMatchState.searching => _buildSearchingUI(),
                  AtriumMatchState.queued => _buildQueuedUI(),
                  AtriumMatchState.matched => _buildMatchedUI(),
                  AtriumMatchState.noMatch => _buildNoMatchUI(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: NB.surfaceLowest,
        border: Border(
          bottom: BorderSide(color: NB.surfaceHigh, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          NBPressable(
            onTap: () {
              if (_matchState == AtriumMatchState.searching) {
                _cancelMatch();
                return;
              }
              if (_matchState == AtriumMatchState.queued) {
                context.go('/vent');
                return;
              }
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: NB.surfaceHigh,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.outlineVariant, width: 1.5),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: NB.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'ATRIUM',
                        style: NB.heading(size: 20, color: NB.textPrimary),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: _matchState == AtriumMatchState.queued
                              ? NB.acidLime
                              : NB.hotPinkContainer,
                          borderRadius: NB.radiusXs,
                          border: Border.all(color: NB.borderBlack, width: 1.5),
                        ),
                        child: Text(
                          _matchState == AtriumMatchState.queued
                              ? 'WAITING LIST'
                              : 'DIRECT MATCH',
                          style: NB.mono(
                            size: 9,
                            color: _matchState == AtriumMatchState.queued
                                ? NB.deepBlack
                                : Colors.white,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'VERIFIED VIBE LOUNGE',
                    style: NB.mono(size: 9, color: NB.textHint, weight: FontWeight.w400),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          NBPressable(
            onTap: () async {
              await context.push('/atrium-survey');
              if (_myUserId != null) {
                final sSnap =
                    await _fbDb.ref('Users/$_myUserId/atriumSurvey').get();
                if (sSnap.exists && sSnap.value != null && mounted) {
                  setState(() {
                    _mySurvey = AtriumSurveyModel.fromJson(
                      Map<dynamic, dynamic>.from(sSnap.value as Map),
                    );
                  });
                }
              }
            },
            child: Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: NB.acidLime,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
                boxShadow: NB.shadowSm,
              ),
              child: const Icon(
                Icons.tune_rounded,
                size: 18,
                color: NB.deepBlack,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: NB.surfaceHigh,
              borderRadius: NB.radiusPill,
              border: Border.all(color: NB.outlineVariant, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _myGender == 'Male'
                      ? Icons.male_rounded
                      : _myGender == 'Female'
                          ? Icons.female_rounded
                          : Icons.person_rounded,
                  size: 15,
                  color: NB.hotPink,
                ),
                const SizedBox(width: 4),
                Text(
                  _myGender.toUpperCase(),
                  style: NB.mono(size: 10, color: NB.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATE 1: IDLE UI (Direct Matching Hub & Atrium Chats)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildIdleUI() {
    return Column(
      children: [
        _buildHeader(),
        _buildTabs(),
        Expanded(
          child: _activeTab == 0
              ? _buildMatchingContent()
              : _buildHistoryContent(),
        ),
      ],
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: NB.card,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          children: [
            _tab(0, '🏛️', 'Atrium'),
            Container(width: 2, height: double.infinity, color: NB.borderBlack),
            _tab(1, '💬', 'Chats'),
          ],
        ),
      ),
    );
  }

  Widget _tab(int index, String emoji, String label) {
    final active = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _activeTab = index);
          if (index == 1) _fetchHistory();
        },
        child: Container(
          color: active ? NB.deepBlack : Colors.transparent,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji),
              const SizedBox(width: 6),
              Text(
                label,
                style: NB.heading(
                  size: 13,
                  color: active ? NB.electricPurple : NB.textSecondary,
                  weight: FontWeight.w700,
                ),
              ),
              if (index == 1 && _historySessions.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: active ? NB.electricPurple : NB.surfaceHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${_historySessions.length}',
                    style: NB.mono(
                      size: 9,
                      color: active ? Colors.white : NB.textSecondary,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _fetchHistory() async {
    if (_myUserId == null) return;

    if (_cachedAtriumHistory != null && _cachedAtriumHistory!.isNotEmpty) {
      setState(() {
        _historySessions = List.from(_cachedAtriumHistory!);
        _isLoadingHistory = false;
      });
      _listenToPeerStatuses();
    } else {
      setState(() => _isLoadingHistory = true);
    }

    try {
      try {
        final blocked = await _db.getBlockedUsers(_myUserId!).timeout(
          const Duration(seconds: 3),
          onTimeout: () => _blockedUserIds,
        );
        if (mounted) setState(() => _blockedUserIds = blocked);
      } catch (_) {}

      final sessionsRef = _fbDb.ref('Sessions');
      final results = <SessionHistoryModel>[];
      final addedIds = <String>{};

      try {
        Future<DataSnapshot?> safeQuery(Query q) async {
          try {
            return await q.get().timeout(const Duration(seconds: 8));
          } catch (_) {
            return null;
          }
        }

        final querySnaps = await Future.wait([
          safeQuery(sessionsRef.orderByChild('sessionInitiatorId').equalTo(_myUserId)),
          safeQuery(sessionsRef.orderByChild('receiverId').equalTo(_myUserId)),
          safeQuery(sessionsRef.orderByChild('members/0').equalTo(_myUserId)),
          safeQuery(sessionsRef.orderByChild('members/1').equalTo(_myUserId)),
          safeQuery(sessionsRef.orderByChild('user1Id').equalTo(_myUserId)),
          safeQuery(sessionsRef.orderByChild('user2Id').equalTo(_myUserId)),
        ]);

        final mergedEntries = <String, Map<dynamic, dynamic>>{};
        for (final snapshot in querySnaps) {
          if (snapshot != null && snapshot.exists && snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
            for (final entry in map.entries) {
              if (entry.value is Map) {
                mergedEntries[entry.key.toString()] =
                    Map<dynamic, dynamic>.from(entry.value as Map);
              }
            }
          }
        }

        if (mergedEntries.isNotEmpty) {
          for (final entry in mergedEntries.entries) {
            try {
              final sessionData = entry.value;
              final deletedFor = sessionData['deletedFor'];
              if (deletedFor is Map && deletedFor[_myUserId] == true) continue;
              final session = SessionModel.fromJson(sessionData);
              session.sessionId ??= entry.key;

              // Filter ONLY sessions connected in Atrium
              final isAtrium = (session.sessionId != null &&
                      session.sessionId!.startsWith('heart_')) ||
                  session.category == 'HeartConnect' ||
                  session.category == 'Atrium' ||
                  session.category == 'Atrium Direct';
              if (!isAtrium) continue;

              final isMember = (session.members != null && session.members!.contains(_myUserId)) ||
                  session.sessionInitiatorId == _myUserId ||
                  session.receiverId == _myUserId;
              if (!isMember) continue;

              if (addedIds.contains(session.sessionId)) continue;
              addedIds.add(session.sessionId!);

              String peerName = 'Anonymous';
              String? peerId;
              if (session.membersToCharacterMap != null) {
                for (final e in session.membersToCharacterMap!.entries) {
                  if (e.key != _myUserId) {
                    peerName = e.value;
                    peerId = e.key;
                    break;
                  }
                }
              }
              if (peerId == null && session.members != null) {
                for (final m in session.members!) {
                  if (m != _myUserId) {
                    peerId = m;
                    break;
                  }
                }
              }

              if (peerName == 'Anonymous') {
                if (session.sessionInitiatorId == _myUserId) {
                  peerName = session.receiverAnonymousName ?? 'Anonymous';
                  peerId ??= session.receiverId;
                } else {
                  peerName = session.sessionInitiatorAnonymousName ?? 'Anonymous';
                  peerId ??= session.sessionInitiatorId;
                }
              }

              results.add(
                SessionHistoryModel(
                  sessionId: session.sessionId,
                  sessionName: 'Atrium Connection',
                  timestamp: _formatTimestamp(session.sessionStartTime ?? session.stateTimestamp),
                  peerName: peerName,
                  receiverId: peerId,
                  sessionType: 'heart',
                ),
              );
            } catch (_) {}
          }
        }
      } catch (_) {}

      results.sort((a, b) => (b.sessionId ?? '').compareTo(a.sessionId ?? ''));
      _cachedAtriumHistory = results;

      if (mounted) {
        setState(() {
          _historySessions = results;
        });
        _listenToPeerStatuses();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  void _listenToPeerStatuses() {
    for (var sub in _statusSubscriptions) {
      sub.cancel();
    }
    _statusSubscriptions.clear();

    final peerIds = _historySessions
        .map((s) => s.receiverId)
        .whereType<String>()
        .toSet();

    for (final id in peerIds) {
      final sub = _fbDb.ref('Users').child(id).onValue.listen((event) {
        if (!mounted) return;
        bool online = false;
        if (event.snapshot.exists && event.snapshot.value is Map) {
          final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
          final isActive = map['isActive'] == true;
          final lastSeen = map['lastSeen'] is int
              ? map['lastSeen'] as int
              : int.tryParse(map['lastSeen']?.toString() ?? '');
          online = PresenceService.isUserOnline(
            isActive: isActive,
            lastSeen: lastSeen,
          );
        }
        setState(() {
          _peerOnlineStatus[id] = online;
        });
      }, onError: (_) {});
      _statusSubscriptions.add(sub);
    }
  }

  String _formatTimestamp(int? timestamp) {
    if (timestamp == null) return 'Recent';
    try {
      return DateFormat('MMM dd, yyyy')
          .format(DateTime.fromMillisecondsSinceEpoch(timestamp));
    } catch (_) {
      return 'Recent';
    }
  }

  void _confirmDeleteAtriumChat(SessionHistoryModel session) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: NB.cardDecoration(
            bg: NB.card,
            borderColor: NB.hotPink,
            borderWidth: 2,
            boxShadow: NB.shadowLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: NB.cardDecoration(
                      bg: NB.hotPink.withValues(alpha: 0.16),
                      borderColor: NB.hotPink,
                      radius: NB.radiusSm,
                    ),
                    child: const Icon(Icons.delete_outline_rounded, color: NB.hotPink, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('Delete Chat?', style: NB.heading(size: 18, color: NB.textPrimary)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Remove your Atrium conversation with ${session.peerName ?? 'Anonymous'}?',
                style: NB.caption(size: 13, color: NB.textSecondary),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text('Cancel', style: NB.label(color: NB.textSecondary)),
                  ),
                  const SizedBox(width: 8),
                  NBButton(
                    label: 'Delete',
                    bg: NB.hotPink,
                    textColor: Colors.white,
                    height: 38,
                    width: 96,
                    shadow: NB.shadowSm,
                    onTap: () async {
                      Navigator.pop(ctx);
                      final uid = _myUserId;
                      if (uid == null) return;
                      setState(() {
                        _historySessions.removeWhere((x) => x.sessionId == session.sessionId);
                      });
                      try {
                        await _fbDb
                            .ref('Sessions/${session.sessionId}/deletedFor/$uid')
                            .set(true);
                      } catch (_) {}
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyHistoryState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: NB.electricPurple,
                borderRadius: NB.radiusMd,
                border: Border.all(color: NB.borderBlack, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: NB.borderBlack,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: const Icon(
                Icons.forum_rounded,
                size: 38,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'NO ATRIUM CHATS YET',
              style: NB.display(size: 20, color: NB.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              'Once you match with someone in Atrium, your 1-on-1 private conversations will appear here so you can talk with them again anytime.',
              style: NB.body(size: 13, color: NB.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            NBButton(
              label: 'Start Matching ⚡',
              bg: NB.electricPurple,
              textColor: Colors.white,
              width: 200,
              onTap: () => setState(() => _activeTab = 0),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryContent() {
    if (_isLoadingHistory && _historySessions.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: NB.electricPurple, strokeWidth: 2.5),
      );
    }
    if (_historySessions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchHistory,
        color: NB.electricPurple,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: _buildEmptyHistoryState(),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchHistory,
      color: NB.electricPurple,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
        itemCount: _historySessions.length,
        itemBuilder: (context, index) {
          final s = _historySessions[index];
          final online = _peerOnlineStatus[s.receiverId] ?? false;
          final isBlocked =
              s.receiverId != null && _blockedUserIds.contains(s.receiverId);
          final accentBarColor = isBlocked ? AppColors.error : NB.electricPurple;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: NBCard(
              padding: EdgeInsets.zero,
              borderColor: isBlocked ? AppColors.error : NB.borderBlack,
              shadow: NB.shadowSm,
              onTap: isBlocked
                  ? null
                  : () async {
                      await context.push('/chat/${s.sessionId}');
                      if (mounted) _fetchHistory();
                    },
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: accentBarColor,
                      borderRadius:
                          const BorderRadius.horizontal(left: Radius.circular(14)),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              NBGlanceAvatar(
                                initial: () {
                                  final clean = (s.peerName ?? '')
                                      .trim()
                                      .replaceFirst(RegExp(r'^@+'), '');
                                  return clean.isNotEmpty
                                      ? clean[0].toUpperCase()
                                      : 'A';
                                }(),
                                size: 42,
                                bg: isBlocked
                                    ? AppColors.error
                                    : (online ? null : NB.surfaceHigh),
                                gradient: (!isBlocked && online)
                                    ? const LinearGradient(
                                        colors: [NB.electricPurple, NB.atriumPink],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      )
                                    : null,
                                textColor: isBlocked || online
                                    ? Colors.white
                                    : NB.textSecondary,
                                borderColor: (!isBlocked && online)
                                    ? NB.acidLime
                                    : NB.borderBlack,
                                boxShadow: [
                                  BoxShadow(
                                    color: isBlocked
                                        ? AppColors.error
                                        : (online ? NB.acidLime : NB.borderBlack),
                                    offset: const Offset(3, 3),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              if (!isBlocked && online)
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: NB.acidLime,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: NB.borderBlack,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.peerName ?? 'Anonymous',
                                        style: NB.heading(
                                          size: 15,
                                          color: isBlocked ? AppColors.error : NB.textPrimary,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Text(
                                      s.timestamp ?? '',
                                      style: NB.mono(size: 10, color: NB.textHint),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (isBlocked) ...[
                                      Icon(Icons.block_rounded, size: 12, color: AppColors.error),
                                      const SizedBox(width: 4),
                                      Text('blocked', style: NB.caption(size: 12, color: AppColors.error)),
                                    ] else ...[
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: online ? NB.acidLime : NB.textHint,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: NB.borderBlack, width: 1),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        online ? 'online now' : 'offline',
                                        style: NB.caption(
                                          size: 12,
                                          color: online ? NB.acidLime : NB.textSecondary,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: NB.electricPurple.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: NB.electricPurple.withValues(alpha: 0.4), width: 1),
                                        ),
                                        child: Text(
                                          'ATRIUM',
                                          style: NB.mono(size: 8, color: NB.electricPurple, weight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          if (!isBlocked)
                            NBButton(
                              label: 'Chat →',
                              bg: NB.electricPurple,
                              textColor: Colors.white,
                              height: 36,
                              width: 96,
                              shadow: NB.shadowSm,
                              onTap: () async {
                                await context.push('/chat/${s.sessionId}');
                                if (mounted) _fetchHistory();
                              },
                            ),
                          const SizedBox(width: 8),
                          NBPressable(
                            onTap: () => _confirmDeleteAtriumChat(s),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: NB.cardDecoration(
                                bg: NB.hotPink.withValues(alpha: 0.14),
                                borderColor: NB.hotPink,
                                radius: NB.radiusSm,
                                boxShadow: NB.shadowSm,
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: NB.hotPink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    );
  }

  Widget _buildMatchingContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 110),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Underground Flyer Sticker
          NBStickerBanner(
            text: 'VERIFIED STUDENTS ONLY • VIBE-SCORED 1-ON-1 PAIRING',
            stampText: 'ATRIUM',
            bg: NB.acidLime,
            icon: Icons.favorite_rounded,
            angleRadians: -0.015,
          ),
          const SizedBox(height: 18),

          // Hero Banner
          _buildHeroBanner(),
          const SizedBox(height: 16),

          // Vibe Survey Status Card
          _buildSurveyStatusCard(),
          const SizedBox(height: 16),

          // Trust & Safety Badges
          _buildTrustBadges(),
          const SizedBox(height: 24),

          // Big Direct Match CTA Button
          _buildStartMatchButton(),
          const SizedBox(height: 14),

          Center(
            child: Text(
              'DIRECT AUTOMATED PAIRING BASED ON YOUR 7-QUESTION VIBE SURVEY',
              style: NB.mono(size: 10, color: NB.textHint, weight: FontWeight.w400),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: NB.card,
        borderRadius: NB.radiusMd,
        border: Border.all(color: NB.hotPinkContainer, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: NB.hotPinkContainer,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: NB.hotPinkContainer,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 2.5),
              boxShadow: NB.purpleGlow,
            ),
            child: const Icon(
              Icons.favorite_rounded,
              size: 30,
              color: Colors.white,
            ),
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .scale(
                begin: const Offset(0.93, 0.93),
                end: const Offset(1.06, 1.06),
                duration: 1100.ms,
                curve: Curves.easeInOut,
              ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: NBTiltPill(
                    label: 'ZERO SWIPES // INSTANT SPARK',
                    bg: NB.acidLime,
                    textColor: NB.deepBlack,
                    angleRadians: -0.015,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'FIND YOUR MATCH',
                  style: NB.heading(size: 20, color: NB.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Instant direct pairing with verified members on your exact wavelength.',
                  style: NB.body(size: 13, color: NB.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 360.ms).slideY(begin: 0.06, end: 0);
  }

  Widget _buildSurveyStatusCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: NB.cardDecoration(
        bg: NB.surfaceLow,
        borderColor: NB.borderBlack,
        borderWidth: 2.5,
        radius: NB.radiusMd,
        boxShadow: NB.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'VIBE PROFILE ACTIVE',
                      style: NB.title(size: 14, color: NB.textPrimary),
                    ),
                    Text(
                      '7/7 QUESTIONS LOCKED IN',
                      style: NB.mono(size: 10, color: NB.mintGreen),
                    ),
                  ],
                ),
              ),
              NBPressable(
                onTap: () => context.push('/atrium-survey'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: NB.acidLime,
                    borderRadius: NB.radiusXs,
                    border: Border.all(color: NB.borderBlack, width: 2),
                    boxShadow: NB.shadowSm,
                  ),
                  child: Text(
                    'EDIT VIBE',
                    style: NB.mono(
                      size: 10,
                      color: NB.deepBlack,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: NB.surfaceBase,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.outlineVariant, width: 1.5),
            ),
            child: Text(
              'Compatibility is scored across meme lore, conversation tempo, humour style, thinking patterns, and core interests.',
              style: NB.body(size: 12.5, color: NB.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustBadges() {
    final badges = [
      (
        Icons.verified_user_rounded,
        'VERIFIED',
        NB.mintGreen,
        NB.deepBlack,
      ),
      (
        Icons.visibility_off_rounded,
        'ANONYMOUS',
        NB.acidLime,
        NB.deepBlack,
      ),
      (
        Icons.bolt_rounded,
        'DIRECT MATCH',
        NB.hotPinkContainer,
        Colors.white,
      ),
    ];

    return Row(
      children: badges.map((b) {
        return Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            decoration: BoxDecoration(
              color: NB.surfaceContainer,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 2),
              boxShadow: NB.shadowSm,
            ),
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: b.$3,
                    borderRadius: NB.radiusXs,
                    border: Border.all(color: NB.borderBlack, width: 1.5),
                  ),
                  child: Icon(b.$1, size: 17, color: b.$4),
                ),
                const SizedBox(height: 7),
                Text(
                  b.$2,
                  style: NB.mono(size: 9.5, color: NB.textPrimary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStartMatchButton() {
    return NBButton(
      label: 'FIND MY MATCH →',
      icon: Icons.favorite_rounded,
      bg: NB.hotPinkContainer,
      textColor: Colors.white,
      height: 58,
      width: double.infinity,
      shadow: NB.shadow,
      onTap: _startDirectMatch,
    ).animate().fadeIn(duration: 380.ms).slideY(begin: 0.08, end: 0);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATE 2: SEARCHING RADAR UI
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildSearchingUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: NB.electricPurple.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .scale(
                      begin: const Offset(0.7, 0.7),
                      end: const Offset(1.3, 1.3),
                      duration: 1800.ms,
                    )
                    .fade(begin: 0.85, end: 0.0, duration: 1800.ms),
                Container(
                  width: 158,
                  height: 158,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: NB.hotPink.withValues(alpha: 0.55),
                      width: 2.5,
                    ),
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .scale(
                      begin: const Offset(0.6, 0.6),
                      end: const Offset(1.2, 1.2),
                      duration: 1400.ms,
                    )
                    .fade(begin: 0.95, end: 0.0, duration: 1400.ms),
                Container(
                  width: 102,
                  height: 102,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NB.electricPurple.withValues(alpha: 0.2),
                    border: Border.all(color: NB.acidLime, width: 2),
                  ),
                ),
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NB.hotPinkContainer,
                    border: Border.all(color: NB.borderBlack, width: 3),
                    boxShadow: NB.purpleGlow,
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    size: 32,
                    color: Colors.white,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .scale(
                      begin: const Offset(0.92, 0.92),
                      end: const Offset(1.1, 1.1),
                      duration: 850.ms,
                      curve: Curves.easeInOut,
                    ),
              ],
            ),
            const SizedBox(height: 36),
            const NBTiltPill(
              label: 'SCANNING VERIFIED NODES',
              bg: NB.acidLime,
              textColor: NB.deepBlack,
              angleRadians: -0.02,
            ),
            const SizedBox(height: 14),
            Text(
              'FINDING YOUR MATCH...',
              style: NB.heading(size: 22, color: NB.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Matching active verified members across survey vibes',
              style: NB.body(size: 13, color: NB.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            // Live 30s Countdown Pill & Progress Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: NB.surfaceContainer,
                borderRadius: NB.radiusPill,
                border: Border.all(color: NB.acidLime, width: 1.5),
                boxShadow: NB.shadowSm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: NB.acidLime,
                      shape: BoxShape.circle,
                    ),
                  )
                      .animate(onPlay: (c) => c.repeat(reverse: true))
                      .scale(begin: const Offset(0.7, 0.7), end: const Offset(1.3, 1.3), duration: 600.ms),
                  const SizedBox(width: 8),
                  Text(
                    'LOOKING FOR PARTNER: ${_searchSecondsRemaining}s',
                    style: NB.mono(size: 11, color: NB.acidLime, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 180,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_searchSecondsRemaining / 30.0).clamp(0.0, 1.0),
                  backgroundColor: NB.surfaceHigh,
                  color: NB.acidLime,
                  minHeight: 4,
                ),
              ),
            ),
            const SizedBox(height: 28),
            NBButton(
              label: 'CANCEL SEARCH',
              bg: NB.surfaceHigh,
              textColor: NB.textPrimary,
              borderColor: NB.purpleLight,
              width: 190,
              height: 46,
              shadow: NB.shadowSm,
              onTap: _cancelMatch,
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATE: QUEUED UI (Standby Match Queue Window)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildQueuedUI() {
    final targetGender = atriumTargetGenderLabel(_myGender);

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
            physics: const BouncingScrollPhysics(),
            child: Column(
              children: [
                // Animated Standby Radar
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: NB.electricPurple.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .scale(
                          begin: const Offset(0.75, 0.75),
                          end: const Offset(1.3, 1.3),
                          duration: 2000.ms,
                        )
                        .fade(begin: 0.8, end: 0.0, duration: 2000.ms),
                    Container(
                      width: 130,
                      height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: NB.acidLime.withValues(alpha: 0.45),
                          width: 2,
                        ),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat())
                        .scale(
                          begin: const Offset(0.7, 0.7),
                          end: const Offset(1.25, 1.25),
                          duration: 1600.ms,
                        )
                        .fade(begin: 0.9, end: 0.0, duration: 1600.ms),
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: NB.surfaceContainer,
                        border: Border.all(color: NB.acidLime, width: 2.5),
                        boxShadow: const [
                          BoxShadow(
                            color: NB.acidLime,
                            offset: Offset(0, 0),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.hourglass_top_rounded,
                        size: 38,
                        color: NB.acidLime,
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scale(
                          begin: const Offset(0.93, 0.93),
                          end: const Offset(1.08, 1.08),
                          duration: 1000.ms,
                          curve: Curves.easeInOut,
                        ),
                  ],
                ),
                const SizedBox(height: 24),

                const NBTiltPill(
                  label: 'IN WAITING LIST // PRIORITY STANDBY',
                  bg: NB.acidLime,
                  textColor: NB.deepBlack,
                  angleRadians: -0.015,
                ),
                const SizedBox(height: 14),

                Text(
                  'YOU ARE IN THE WAITING LIST',
                  style: NB.heading(size: 22, color: NB.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  "You'll get your match in sometime. Your profile is in the queue and will pair automatically as soon as an opposite-gender member enters!",
                  style: NB.body(size: 13, color: NB.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),

                // Gender Pairing Indicator Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: NB.card,
                    borderRadius: NB.radiusSm,
                    border: Border.all(color: NB.borderBlack, width: 2),
                    boxShadow: NB.shadowSm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _myGender.toLowerCase() == 'male'
                            ? Icons.male_rounded
                            : _myGender.toLowerCase() == 'female'
                                ? Icons.female_rounded
                                : Icons.person_rounded,
                        size: 16,
                        color: NB.hotPink,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _myGender.toUpperCase(),
                        style: NB.mono(
                          size: 11,
                          color: NB.textPrimary,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.arrow_forward_rounded, size: 14, color: NB.acidLime),
                      const SizedBox(width: 10),
                      Icon(
                        targetGender == 'FEMALE'
                            ? Icons.female_rounded
                            : targetGender == 'MALE'
                                ? Icons.male_rounded
                                : Icons.favorite_rounded,
                        size: 16,
                        color: NB.mintGreen,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'SEEKING $targetGender',
                        style: NB.mono(
                          size: 11,
                          color: NB.mintGreen,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Interactive Recheck Status Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _isRecheckingQueue ? null : _recheckQueuePairing,
                    borderRadius: NB.radiusSm,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: NB.surfaceContainer,
                        borderRadius: NB.radiusSm,
                        border: Border.all(
                          color: _isRecheckingQueue ? NB.acidLime : NB.electricPurple,
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _isRecheckingQueue ? NB.acidLime : NB.electricPurple,
                            offset: const Offset(3, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_isRecheckingQueue)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: NB.acidLime,
                              ),
                            )
                          else
                            const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                              color: NB.acidLime,
                            ),
                          const SizedBox(width: 10),
                          Text(
                            _isRecheckingQueue
                                ? 'RECHECKING STATUS...'
                                : 'RECHECK PAIRING STATUS',
                            style: NB.mono(
                              size: 12,
                              color: _isRecheckingQueue ? NB.acidLime : NB.textPrimary,
                              weight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          if (!_isRecheckingQueue) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.sync_rounded,
                              size: 15,
                              color: NB.electricPurple,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Priority Protocol Information Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: NB.surfaceBase,
                    borderRadius: NB.radiusSm,
                    border: Border.all(color: NB.outlineVariant, width: 1.5),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.bolt_rounded,
                            size: 16,
                            color: NB.electricPurple,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'TIERED MATCHING PROTOCOL',
                            style: NB.mono(
                              size: 10,
                              color: NB.electricPurple,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildProtocolStep(
                        '1',
                        'Active real-time searchers prioritize real-time online partners first.',
                      ),
                      const SizedBox(height: 8),
                      _buildProtocolStep(
                        '2',
                        'If no real-time peer is online, newcomers pair automatically with queued members like you.',
                      ),
                      const SizedBox(height: 8),
                      _buildProtocolStep(
                        '3',
                        'You don\'t need to swipe. When paired, your chat will launch immediately.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Back to Vent Button
                NBButton(
                  label: 'BACK TO THE VENT →',
                  icon: Icons.bolt_rounded,
                  bg: NB.acidLime,
                  textColor: NB.deepBlack,
                  height: 52,
                  width: double.infinity,
                  shadow: NB.shadow,
                  onTap: () {
                    context.go('/vent');
                  },
                ),
                const SizedBox(height: 12),

                // Leave Queue Button
                NBButton(
                  label: 'LEAVE QUEUE',
                  icon: Icons.close_rounded,
                  bg: NB.surfaceHigh,
                  textColor: AppColors.error,
                  borderColor: AppColors.error,
                  height: 48,
                  width: double.infinity,
                  shadow: NB.shadowSm,
                  onTap: _leaveQueue,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProtocolStep(String num, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: NB.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: NB.outlineVariant, width: 1),
          ),
          alignment: Alignment.center,
          child: Text(
            num,
            style: NB.mono(size: 9, color: NB.textPrimary, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: NB.body(size: 12, color: NB.textSecondary),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATE 3: MATCHED UI (Direct Connection)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildMatchedUI() {
    final user = _matchedUser;
    final initial = (user?.anonymousName ?? 'A')[0].toUpperCase();
    final score = _matchedScore ?? 85;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: NB.hotPinkContainer,
                border: Border.all(color: NB.borderBlack, width: 3),
                boxShadow: [
                  ...NB.purpleGlow,
                  ...NB.shadow,
                ],
              ),
              child: const Icon(
                Icons.favorite_rounded,
                size: 40,
                color: Colors.white,
              ),
            ).animate().scale(duration: 450.ms, curve: Curves.elasticOut),
            const SizedBox(height: 20),
            const NBTiltPill(
              label: "IT'S A VIBE MATCH!",
              bg: NB.acidLime,
              textColor: NB.deepBlack,
              icon: Icons.bolt_rounded,
            ),
            const SizedBox(height: 12),
            Text(
              'DIRECT LINK ESTABLISHED',
              style: NB.heading(size: 22, color: NB.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: NB.cardDecoration(
                bg: NB.card,
                borderColor: NB.hotPinkContainer,
                borderWidth: 2.5,
                radius: NB.radiusMd,
                boxShadow: NB.shadowPink,
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: NB.electricPurple,
                      shape: BoxShape.circle,
                      border: Border.all(color: NB.borderBlack, width: 2.5),
                      boxShadow: NB.purpleGlow,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: NB.heading(size: 22, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.anonymousName ?? 'Anonymous Peer',
                          style: NB.title(size: 16, color: NB.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        NBChip(
                          label: '$score% COMPATIBILITY',
                          bg: NB.acidLime,
                          textColor: NB.deepBlack,
                          borderColor: NB.borderBlack,
                          icon: Icons.auto_awesome_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: NB.acidLime,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'STARTING SECURE ANONYMOUS SESSION...',
              style: NB.mono(size: 10, color: NB.textSecondary),
            ),
            const SizedBox(height: 28),
            NBButton(
              label: 'CANCEL',
              bg: NB.surfaceHigh,
              textColor: NB.textPrimary,
              borderColor: NB.purpleLight,
              width: 150,
              height: 44,
              shadow: NB.shadowSm,
              onTap: _cancelMatch,
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STATE 4: NO MATCH FOUND UI
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildNoMatchUI() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: NB.cardDecoration(
            bg: NB.card,
            borderColor: NB.borderBlack,
            borderWidth: 2.5,
            radius: NB.radiusMd,
            boxShadow: NB.shadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: NB.surfaceContainer,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: 2.5),
                  boxShadow: NB.shadowSm,
                ),
                child: const Icon(
                  Icons.radar_rounded,
                  size: 36,
                  color: NB.hotPink,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'NO PEERS ONLINE RIGHT NOW',
                style: NB.heading(size: 19, color: NB.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'All verified members on your wavelength are currently in chats or offline. Check back in a few minutes!',
                style: NB.body(size: 13, color: NB.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: NBButton(
                      label: 'BACK',
                      bg: NB.surfaceHigh,
                      textColor: NB.textPrimary,
                      borderColor: NB.purpleLight,
                      height: 46,
                      shadow: NB.shadowSm,
                      onTap: _cancelMatch,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: NBButton(
                      label: 'TRY AGAIN',
                      bg: NB.acidLime,
                      textColor: NB.deepBlack,
                      height: 46,
                      shadow: NB.shadowSm,
                      onTap: _startDirectMatch,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
