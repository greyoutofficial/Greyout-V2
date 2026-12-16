import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/notification_model.dart';
import '../../models/search_request_model.dart';
import '../../models/session_model.dart';
import '../../services/notification_service.dart';
import '../../services/session_manager.dart';
import '../../services/fcm_sender_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

/// Redesigned Notifications screen — shows all notifications & connect requests
/// Supports dark and light mode via AppColors.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with SingleTickerProviderStateMixin {
  final _notifService = NotificationService();
  final _sessionManager = SessionManager();
  final _fbDb = FirebaseDatabase.instance;

  late TabController _tabController;
  StreamSubscription? _notifSub;
  StreamSubscription? _requestSub;
  StreamSubscription? _sentRequestSub;

  List<NotificationModel> _notifications = [];
  List<SearchRequestModel> _requests = [];
  List<SearchRequestModel> _sentRequests = [];
  bool _loadingNotifs = true;
  bool _loadingRequests = true;
  bool _loadingSentRequests = true;

  final Set<String> _acceptingRequestIds = {};
  final Set<String> _rejectingRequestIds = {};

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _listenNotifications();
    _listenRequests();
    _listenSentRequests();
  }

  void _listenNotifications() {
    final uid = _uid;
    if (uid == null) return;
    _notifSub = _notifService.watchNotifications(uid).listen((list) {
      if (mounted) {
        setState(() {
          _notifications = list;
          _loadingNotifs = false;
        });
      }
    });
  }

  void _listenRequests() {
    final uid = _uid;
    if (uid == null) return;
    _requestSub = _sessionManager.watchIncomingRequests(uid).listen(
      (reqs) {
        if (mounted) {
          setState(() {
            _requests = reqs;
            _loadingRequests = false;
          });
        }
      },
      onError: (_) {
        if (mounted) setState(() => _loadingRequests = false);
      },
    );
  }

  void _listenSentRequests() {
    final uid = _uid;
    if (uid == null) return;
    _sentRequestSub = _sessionManager.watchSentRequests(uid).listen(
      (reqs) {
        if (mounted) {
          setState(() {
            _sentRequests = reqs;
            _loadingSentRequests = false;
          });
        }
      },
      onError: (_) {
        if (mounted) setState(() => _loadingSentRequests = false);
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _notifSub?.cancel();
    _requestSub?.cancel();
    _sentRequestSub?.cancel();
    super.dispose();
  }

  // ── Accept request ──
  Future<void> _acceptRequest(SearchRequestModel request) async {
    final rid = request.requestId;
    if (rid != null && _acceptingRequestIds.contains(rid)) return;
    if (rid != null) setState(() => _acceptingRequestIds.add(rid));

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      final snapshot = await _fbDb.ref('Users').child(uid).get();
      String myName = 'Anonymous';
      if (snapshot.exists && snapshot.value != null) {
        final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
        myName = map['anonymousName'] as String? ?? 'Anonymous';
      }

      SessionModel? existingSession;
      if (request.sessionId != null) {
        final sessionSnapshot = await _fbDb
            .ref('Sessions')
            .child(request.sessionId!)
            .get();
        if (sessionSnapshot.exists && sessionSnapshot.value != null) {
          existingSession = SessionModel.fromJson(
            Map<dynamic, dynamic>.from(sessionSnapshot.value as Map),
          );
        }
      }
      existingSession ??= await _sessionManager.findExistingSessionBetween(
        firstUserId: request.senderId!,
        secondUserId: uid,
        fragmentType: request.fragmentType ?? 'VENTOUT',
      );

      final session =
          existingSession ??
          _sessionManager.createSessionFromRequest(request, uid, myName);

      if (existingSession == null) {
        await _fbDb
            .ref('Sessions')
            .child(session.sessionId!)
            .set(session.toJson());
      } else {
        await _sessionManager.transitionToResume(session.sessionId!);
      }

      await _fbDb.ref('ConnectionRequests').child(request.requestId!).update({
        'requestStatus': 'accepted',
        'sessionId': session.sessionId,
        'statusTimestamp': ServerValue.timestamp,
      });

      // Send push notification to the original sender (non-blocking)
      FcmSenderService().sendConnectAcceptedNotification(
        originalSenderId: request.senderId!,
        receiverId: uid,
        receiverName: myName,
        sessionId: session.sessionId,
      );

      if (mounted) {
        context.push('/chat/${session.sessionId}');
      }
    } finally {
      if (rid != null && mounted) {
        setState(() => _acceptingRequestIds.remove(rid));
      }
    }
  }

  Future<void> _rejectRequest(SearchRequestModel request) async {
    final rid = request.requestId;
    if (rid != null && _rejectingRequestIds.contains(rid)) return;
    if (rid != null) setState(() => _rejectingRequestIds.add(rid));

    try {
      final uid = FirebaseAuth.instance.currentUser!.uid;

      await _fbDb.ref('ConnectionRequests').child(request.requestId!).update({
        'requestStatus': 'rejected',
        'statusTimestamp': ServerValue.timestamp,
      });

      // Notify the sender that their request was declined
      if (request.senderId != null) {
        final declinerName = request.receiverAnonymousName ?? 'Anonymous';
        final notifRef = _fbDb.ref('Notifications').push();
        await notifRef.set({
          'notificationId': notifRef.key,
          'type': 'connect_rejected',
          'title': 'Request Declined',
          'body': '$declinerName declined your request',
          'intendedFor': request.senderId,
          'senderId': uid,
          'senderName': declinerName,
          'requestId': request.requestId,
          'timestamp': ServerValue.timestamp,
          'isRead': false,
        });
        FcmSenderService().sendCustomNotification(
          userId: request.senderId!,
          title: 'Request Declined',
          body: '$declinerName declined your request',
          data: {
            'type': 'connect_rejected',
            if (request.requestId != null) 'requestId': request.requestId!,
          },
        );
      }
    } finally {
      if (rid != null && mounted) {
        setState(() => _rejectingRequestIds.remove(rid));
      }
    }
  }

  void _onNotificationTap(NotificationModel notif) {
    // Mark as read
    if (notif.notificationId != null && !notif.isRead) {
      setState(() {
        notif.isRead = true;
      });
      _notifService.markAsRead(notif.notificationId!);
    }

    // Navigate based on type
    switch (notif.type) {
      case 'message':
        if (notif.sessionId != null) {
          context.push('/chat/${notif.sessionId}');
        }
        break;
      case 'connect_accepted':
        if (notif.sessionId != null) {
          context.push('/chat/${notif.sessionId}');
        }
        break;
      case 'connect_request':
        _tabController.animateTo(1); // Switch to Requests tab
        break;
      default:
        break;
    }
  }

  Future<void> _markAllRead() async {
    final uid = _uid;
    if (uid == null) return;
    final unreadIds = _notifications
        .where((n) => !n.isRead && n.notificationId != null)
        .map((n) => n.notificationId!)
        .toList();
    if (unreadIds.isEmpty) return;

    setState(() {
      for (final n in _notifications) {
        n.isRead = true;
      }
    });

    try {
      await _notifService.markAllAsRead(uid, notificationIds: unreadIds);
    } catch (e) {
      debugPrint('Failed to mark all as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(unreadCount),
            _buildTabBar(isDark),
            Container(height: 1.5, color: NB.borderBlack),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(isDark),
                  _buildRequestsTab(isDark),
                  _buildSentRequestsTab(isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int unreadCount) {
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
          Text('notifications', style: NB.display(size: 24, color: NB.textPrimary)),
          const Spacer(),
          if (unreadCount > 0)
            NBChip(
              label: 'Mark all read',
              bg: NB.acidYellow,
              borderColor: NB.borderBlack,
              textColor: NB.deepBlack,
              onTap: _markAllRead,
            ),
        ],
      ),
    );
  }

  Widget _buildTabBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: NB.card,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: TabBar(
          controller: _tabController,
          indicator: const BoxDecoration(color: NB.deepBlack),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: NB.acidYellow,
          unselectedLabelColor: NB.textSecondary,
          labelStyle: NB.heading(size: 13, weight: FontWeight.w700),
          unselectedLabelStyle: NB.label(size: 13, weight: FontWeight.w600),
          labelPadding: EdgeInsets.zero,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('All'),
                  if (_notifications.where((n) => !n.isRead).isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: NB.hotPink,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_notifications.where((n) => !n.isRead).length}',
                        style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Requests'),
                  if (_requests.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: NB.mintGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_requests.length}',
                        style: NB.caption(size: 10, color: NB.deepBlack, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Sent'),
                  if (_sentRequests.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: NB.electricPurple,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_sentRequests.length}',
                        style: NB.caption(size: 10, color: Colors.white, weight: FontWeight.w800),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // ALL TAB
  // ════════════════════════════════════════════════════════════════════════

  Widget _buildAllTab(bool isDark) {
    if (_loadingNotifs) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primaryLight,
        ),
      );
    }

    if (_notifications.isEmpty) {
      return _buildEmptyState(
        icon: Icons.notifications_off_rounded,
        title: 'No notifications yet',
        subtitle: 'You\'ll see messages, requests, and updates here',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final notif = _notifications[index];
        return _NotificationCard(
          notif: notif,
          isDark: isDark,
          index: index,
          onTap: () => _onNotificationTap(notif),
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // REQUESTS TAB
  // ════════════════════════════════════════════════════════════════════════

  Widget _buildRequestsTab(bool isDark) {
    if (_loadingRequests) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primaryLight,
        ),
      );
    }

    if (_requests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.person_add_disabled_rounded,
        title: 'No requests',
        subtitle: 'Connect requests from others will appear here',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final req = _requests[index];
        return _RequestCard(
          request: req,
          isDark: isDark,
          index: index,
          isIncoming: true,
          isAccepting: _acceptingRequestIds.contains(req.requestId),
          isRejecting: _rejectingRequestIds.contains(req.requestId),
          onAccept: () => _acceptRequest(req),
          onReject: () => _rejectRequest(req),
        );
      },
    );
  }

  Widget _buildSentRequestsTab(bool isDark) {
    if (_loadingSentRequests) {
      return Center(
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primaryLight,
        ),
      );
    }

    if (_sentRequests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.outbox_rounded,
        title: 'No sent requests',
        subtitle:
            'Requests you send from search, Heart, or Vent will appear here',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _sentRequests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final req = _sentRequests[index];
        return _RequestCard(
          request: req,
          isDark: isDark,
          index: index,
          isIncoming: false,
          isAccepting: false,
          isRejecting: false,
          onAccept: req.requestStatus == 'accepted' && req.sessionId != null
              ? () => context.push('/chat/${req.sessionId}')
              : null,
          onReject: null,
        );
      },
    );
  }

  // ════════════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ════════════════════════════════════════════════════════════════════════

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: NB.card,
                shape: BoxShape.circle,
                border: Border.all(color: NB.borderBlack, width: 2),
                boxShadow: NB.shadowSm,
              ),
              child: Icon(
                icon,
                size: 32,
                color: NB.textHint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: NB.heading(
                size: 18,
                color: NB.textPrimary,
                weight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: NB.body(
                size: 13,
                color: NB.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// NOTIFICATION CARD
// ══════════════════════════════════════════════════════════════════════════════

class _NotificationCard extends StatelessWidget {
  final NotificationModel notif;
  final bool isDark;
  final int index;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notif,
    required this.isDark,
    required this.index,
    required this.onTap,
  });

  // Icon + color for each notification type
  ({IconData icon, List<Color> gradient}) get _typeStyle {
    switch (notif.type) {
      case 'connect_request':
        return (
          icon: Icons.person_add_rounded,
          gradient: [const Color(0xFF7C3AED), const Color(0xFFA78BFA)],
        );
      case 'connect_accepted':
        return (
          icon: Icons.check_circle_rounded,
          gradient: [const Color(0xFF10B981), const Color(0xFF34D399)],
        );
      case 'message':
        return (
          icon: Icons.chat_bubble_rounded,
          gradient: [const Color(0xFF3B82F6), const Color(0xFF60A5FA)],
        );
      case 'verification_approved':
        return (
          icon: Icons.verified_rounded,
          gradient: [const Color(0xFF10B981), const Color(0xFF6EE7B7)],
        );
      case 'verification_rejected':
        return (
          icon: Icons.error_rounded,
          gradient: [const Color(0xFFEF4444), const Color(0xFFF87171)],
        );
      case 'level_up':
        return (
          icon: Icons.emoji_events_rounded,
          gradient: [const Color(0xFFF59E0B), const Color(0xFFFBBF24)],
        );
      case 'session_start':
        return (
          icon: Icons.forum_rounded,
          gradient: [const Color(0xFF06B6D4), const Color(0xFF22D3EE)],
        );
      default:
        return (
          icon: Icons.notifications_rounded,
          gradient: [const Color(0xFF6B7280), const Color(0xFF9CA3AF)],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _typeStyle;

    return NBCard(
      padding: const EdgeInsets.all(14),
      borderColor: notif.isRead ? NB.borderSubtle : NB.borderBlack,
      shadow: notif.isRead ? null : NB.shadowSm,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: style.gradient[0],
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 1.5),
            ),
            child: Icon(style.icon, size: 20, color: Colors.white),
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
                        notif.title,
                        style: NB.heading(
                          size: 14,
                          color: NB.textPrimary,
                          weight: notif.isRead ? FontWeight.w600 : FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!notif.isRead)
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: NB.hotPink,
                          shape: BoxShape.circle,
                          border: Border.all(color: NB.borderBlack, width: 1.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notif.body,
                  style: NB.body(size: 13, color: NB.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  notif.timeAgo,
                  style: NB.caption(size: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(
      delay: Duration(milliseconds: 35 * index),
      duration: 240.ms,
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// REQUEST CARD (with Accept / Decline)
// ══════════════════════════════════════════════════════════════════════════════

class _RequestCard extends StatelessWidget {
  final SearchRequestModel request;
  final bool isDark;
  final int index;
  final bool isIncoming;
  final bool isAccepting;
  final bool isRejecting;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  const _RequestCard({
    required this.request,
    required this.isDark,
    required this.index,
    required this.isIncoming,
    this.isAccepting = false,
    this.isRejecting = false,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final name = isIncoming
        ? request.senderAnonymousName ?? 'Anonymous'
        : request.receiverAnonymousName ?? 'Anonymous';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final type = request.fragmentType ?? '';
    final category = request.category ?? '';
    final status = request.requestStatus ?? 'pending';
    final requestMessage = request.requestMessage?.trim();

    // Avatar color varies by index
    final avatarColors = [
      NB.electricPurple,
      NB.cobaltBlue,
      NB.hotPink,
      NB.mintGreen,
      NB.acidLime,
    ];
    final avatarBg = avatarColors[index % avatarColors.length];
    final isAccepted = status == 'accepted';
    final isRejected = status == 'rejected';
    final isPending = !isAccepted && !isRejected;

    return NBCard(
      padding: const EdgeInsets.all(14),
      borderColor: NB.borderBlack,
      borderWidth: 2.0,
      shadow: NB.shadowSm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Neo-brutalist glance avatar
              NBGlanceAvatar(
                initial: initials,
                size: 46,
                bg: avatarBg,
                textColor:
                    avatarBg == NB.acidLime ? NB.deepBlack : Colors.white,
                borderColor: NB.borderBlack,
                borderWidth: 2.0,
                borderRadius: NB.radiusSm,
                fontSize: 18,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: NB.heading(
                        size: 15,
                        color: NB.textPrimary,
                        weight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (type.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: type == 'HEART'
                                  ? NB.hotPink.withValues(alpha: 0.15)
                                  : NB.mintGreen.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: type == 'HEART'
                                    ? NB.hotPink
                                    : NB.mintGreen,
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              type == 'HEART' ? '❤️ Heart' : '💨 Vent',
                              style: NB.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: type == 'HEART'
                                    ? NB.hotPink
                                    : NB.mintGreen,
                              ),
                            ),
                          ),
                        if (category.isNotEmpty)
                          Text(
                            category,
                            style: NB.caption(
                              size: 11,
                              color: NB.textSecondary,
                            ),
                          ),
                      ],
                    ),
                    if (!isIncoming) ...[
                      const SizedBox(height: 8),
                      _RequestStatusPill(status: status),
                    ],
                  ],
                ),
              ),
            ],
          ),

          if (requestMessage != null && requestMessage.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: NB.surfaceHigh,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: Text(
                requestMessage,
                style: NB.body(
                  size: 13,
                  color: NB.textPrimary,
                ),
              ),
            ),
          ],

          if (isIncoming && isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: NBButton(
                    label: isRejecting ? 'Declining...' : 'Decline',
                    bg: NB.surfaceHigh,
                    textColor: AppColors.error,
                    borderColor: NB.borderBlack,
                    height: 40,
                    onTap: isRejecting ? null : onReject,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NBButton(
                    label: isAccepting ? 'Accepting...' : 'Accept',
                    bg: NB.acidLime,
                    textColor: NB.deepBlack,
                    borderColor: NB.borderBlack,
                    shadow: NB.shadowSm,
                    height: 40,
                    onTap: isAccepting ? null : onAccept,
                  ),
                ),
              ],
            ),
          ] else if (isAccepted) ...[
            const SizedBox(height: 12),
            NBButton(
              label: request.sessionId != null ? 'Open chat →' : 'Accepted ✓',
              bg: request.sessionId != null ? NB.electricPurple : NB.card,
              textColor:
                  request.sessionId != null ? Colors.white : NB.mintGreen,
              borderColor: NB.borderBlack,
              shadow: request.sessionId != null ? NB.shadowSm : null,
              height: 42,
              onTap: request.sessionId != null ? onAccept : null,
            ),
          ] else if (isRejected) ...[
            const SizedBox(height: 12),
            const Center(child: _RequestStatusPill(status: 'rejected')),
          ],
        ],
      ),
    )
        .animate()
        .fadeIn(
          delay: Duration(milliseconds: 40 * index),
          duration: 250.ms,
        )
        .slideY(
          begin: 0.05,
          delay: Duration(milliseconds: 40 * index),
          duration: 250.ms,
          curve: Curves.easeOut,
        );
  }
}

class _RequestStatusPill extends StatelessWidget {
  final String status;

  const _RequestStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status.toLowerCase()) {
      'accepted' => ('ACCEPTED ✓', NB.mintGreen, NB.deepBlack),
      'rejected' => ('DECLINED ✕', AppColors.error, Colors.white),
      _ => ('PENDING ⏳', NB.acidYellow, NB.deepBlack),
    };

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: NB.borderBlack, width: 1.5),
          boxShadow: NB.shadowSm,
        ),
        child: Text(
          label,
          style: NB.mono(
            size: 10,
            weight: FontWeight.w800,
            color: fg,
          ),
        ),
      ),
    );
  }
}
