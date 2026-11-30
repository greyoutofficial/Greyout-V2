import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import '../../models/session_model.dart';
import '../../models/session_history_model.dart';
import '../../services/fcm_sender_service.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/post_conversation_rating_sheet.dart';

class _S {
  _S._();
  static const purple = Color(0xFF9D7BFF);
}

class SessionHistoryScreen extends StatefulWidget {
  const SessionHistoryScreen({super.key});

  @override
  State<SessionHistoryScreen> createState() => _SessionHistoryScreenState();
}

class _SessionHistoryScreenState extends State<SessionHistoryScreen> {
  final _fbDb = FirebaseDatabase.instance;
  final _fcm = FcmSenderService();

  String? _myUserId;
  String _myAnonymousName = 'Anonymous User';
  bool _isLoading = true;
  bool _showHeart = false; 

  final List<SessionHistoryModel> _allSessions = [];
  final List<SessionHistoryModel> _filteredSessions = [];
  
  // Track peer online status: {peerId: isActive}
  final Map<String, bool> _peerOnlineStatus = {};
  final List<StreamSubscription> _statusSubscriptions = [];
  static List<SessionHistoryModel>? _cachedAllSessions;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    _myUserId = user.uid;
    
    // Fetch my anonymous name for pings
    final nameSnap = await _fbDb.ref('Users').child(_myUserId!).child('anonymousName').get();
    if (nameSnap.exists) {
      _myAnonymousName = nameSnap.value as String? ?? 'Someone';
    }

    await _fetchSessions();
  }

  Future<void> _fetchSessions() async {
    if (_cachedAllSessions != null && _cachedAllSessions!.isNotEmpty) {
      if (mounted) {
        setState(() {
          _allSessions.clear();
          _allSessions.addAll(_cachedAllSessions!);
          _isLoading = false;
        });
        _filterAndDisplay();
        _listenToPeerStatuses();
      }
    }

    final sessionsRef = _fbDb.ref('Sessions');
    final results = <SessionHistoryModel>[];
    final addedIds = <String>{};

    try {
      final querySnaps = await Future.wait([
        sessionsRef
            .orderByChild('sessionInitiatorId')
            .equalTo(_myUserId)
            .get()
            .timeout(const Duration(seconds: 8)),
        sessionsRef
            .orderByChild('receiverId')
            .equalTo(_myUserId)
            .get()
            .timeout(const Duration(seconds: 8)),
      ]);
      final merged = <String, Map<dynamic, dynamic>>{};
      for (final snapshot in querySnaps) {
        if (snapshot.exists && snapshot.value != null) {
          final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
          for (final entry in map.entries) {
            if (entry.value is Map) {
              merged[entry.key.toString()] =
                  Map<dynamic, dynamic>.from(entry.value as Map);
            }
          }
        }
      }
      if (merged.isNotEmpty) {
        for (final entry in merged.entries) {
          try {
            final sessionData = entry.value;
            final session = SessionModel.fromJson(sessionData);
            if (session.sessionId == null) continue;
            final isMember = (session.members != null && session.members!.contains(_myUserId)) ||
                session.sessionInitiatorId == _myUserId ||
                session.receiverId == _myUserId;
            if (!isMember) continue;
            if (addedIds.contains(session.sessionId)) continue;
            addedIds.add(session.sessionId!);

            String peerName = 'Unknown';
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

            if (peerName == 'Unknown') {
              if (session.sessionInitiatorId == _myUserId) {
                peerName = session.receiverAnonymousName ?? 'Peer';
                peerId = session.receiverId;
              } else {
                peerName = session.sessionInitiatorAnonymousName ?? 'Peer';
                peerId = session.sessionInitiatorId;
              }
            }

            results.add(SessionHistoryModel(
              sessionId: session.sessionId,
              sessionName: session.category ?? 'Chat',
              timestamp: _formatTimestamp(session.sessionStartTime ?? session.stateTimestamp),
              peerName: peerName,
              receiverId: peerId, // Store peerId for status tracking
              sessionType: session.sessionId!.startsWith('heart_') ? 'heart' : 'ventout',
            ));
          } catch (_) {}
        }
      }

      results.sort((a, b) => (b.sessionId ?? '').compareTo(a.sessionId ?? ''));
      _cachedAllSessions = results;

      if (mounted) {
        setState(() {
          _allSessions.clear();
          _allSessions.addAll(results);
        });
        _filterAndDisplay();
        _listenToPeerStatuses();
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Listens to real-time isActive status of each peer
  void _listenToPeerStatuses() {
    for (var sub in _statusSubscriptions) {
      sub.cancel();
    }
    _statusSubscriptions.clear();

    final uniquePeerIds = _allSessions
        .map((s) => s.receiverId)
        .whereType<String>()
        .toSet();

    for (final peerId in uniquePeerIds) {
      final sub = _fbDb.ref('Users').child(peerId).child('isActive').onValue.listen(
        (event) {
          if (mounted) {
            setState(() {
              _peerOnlineStatus[peerId] = event.snapshot.value == true;
            });
          }
        },
        onError: (_) {},
      );
      _statusSubscriptions.add(sub);
    }
  }

  String _formatTimestamp(int? timestamp) {
    if (timestamp == null) return 'Unknown';
    try {
      final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
      return DateFormat('MMM dd, yyyy').format(dt);
    } catch (_) {
      return 'Unknown';
    }
  }

  void _filterAndDisplay() {
    final filterType = _showHeart ? 'heart' : 'ventout';
    setState(() {
      _filteredSessions.clear();
      _filteredSessions.addAll(
        _allSessions.where((s) => s.sessionType == filterType),
      );
    });
  }

  Future<void> _pingPeer(SessionHistoryModel session) async {
    if (session.receiverId == null || _myUserId == null) return;
    
    await _fcm.sendCustomNotification(
      userId: session.receiverId!,
      title: 'Ping! ðŸ‘‹',
      body: '$_myAnonymousName wants to chat with you again!',
      data: {
        'type': 'ping',
        'sessionId': session.sessionId,
        'senderId': _myUserId,
      },
    );
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pinged ${session.peerName}!'),
          backgroundColor: _S.purple,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    for (var sub in _statusSubscriptions) {
      sub.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildToggle(),
            Container(height: 1.5, color: NB.borderBlack),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: NB.electricPurple))
                  : _filteredSessions.isEmpty
                      ? _buildEmptyState()
                      : _buildSessionList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          NBPressable(
            onTap: () => context.pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: NB.cardDecoration(
                bg: NB.card,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
            ),
          ),
          const SizedBox(width: 14),
          Text('conversations', style: NB.display(size: 24, color: NB.textPrimary)),
        ],
      ),
    );
  }

  Widget _buildToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: NB.card,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          children: [
            _buildToggleOption(
              emoji: '💫',
              label: 'Vent Out',
              isActive: !_showHeart,
              color: NB.mintGreen,
              onTap: () => setState(() {
                _showHeart = false;
                _filterAndDisplay();
              }),
            ),
            Container(width: 1.5, height: double.infinity, color: NB.borderBlack),
            _buildToggleOption(
              emoji: '💕',
              label: 'Atrium',
              isActive: _showHeart,
              color: NB.atriumPink,
              onTap: () => setState(() {
                _showHeart = true;
                _filterAndDisplay();
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleOption({
    required String emoji,
    required String label,
    required bool isActive,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          color: isActive ? NB.deepBlack : Colors.transparent,
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Text(
                label,
                style: NB.heading(
                  size: 13,
                  color: isActive ? color : NB.textSecondary,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: NB.cardDecoration(
              bg: NB.card,
              radius: NB.radiusMd,
              boxShadow: NB.shadowSm,
            ),
            child: const Center(child: Text('💨', style: TextStyle(fontSize: 38))),
          ),
          const SizedBox(height: 16),
          Text('No conversations yet', style: NB.heading(size: 18, color: NB.textPrimary)),
          const SizedBox(height: 4),
          Text('Your past anonymous chats will appear here', style: NB.caption(size: 13)),
        ],
      ),
    );
  }

  Widget _buildSessionList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      itemCount: _filteredSessions.length,
      itemBuilder: (context, index) {
        final session = _filteredSessions[index];
        final isOnline = _peerOnlineStatus[session.receiverId] ?? false;
        final accentBarColor = _showHeart ? NB.atriumPink : NB.mintGreen;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: NBCard(
            padding: EdgeInsets.zero,
            shadow: NB.shadowSm,
            onTap: () => context.push('/chat/${session.sessionId}'),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Container(
                    width: 6,
                    decoration: BoxDecoration(
                      color: accentBarColor,
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(14)),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  session.peerName ?? 'Anonymous',
                                  style: NB.heading(size: 15, color: NB.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: isOnline ? NB.mintGreen : NB.textHint,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: NB.borderBlack, width: 1),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isOnline ? 'online' : 'offline',
                                      style: NB.caption(
                                        size: 12,
                                        color: isOnline ? NB.mintGreen : NB.textSecondary,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          NBPressable(
                            onTap: () {
                              if (session.receiverId != null && session.sessionId != null) {
                                PostConversationRatingSheet.show(
                                  context,
                                  sessionId: session.sessionId!,
                                  peerUserId: session.receiverId!,
                                  peerAnonymousName: session.peerName ?? 'Anonymous',
                                );
                              }
                            },
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: NB.cardDecoration(
                                bg: NB.acidYellow,
                                radius: NB.radiusXs,
                                boxShadow: NB.shadowSm,
                              ),
                              child: const Icon(
                                Icons.star_rounded,
                                color: NB.deepBlack,
                                size: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          NBButton(
                            label: 'Ping →',
                            bg: NB.electricPurple,
                            textColor: Colors.white,
                            height: 36,
                            width: 82,
                            shadow: NB.shadowSm,
                            onTap: () => _pingPeer(session),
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
    );
  }
}
