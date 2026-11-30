import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/user_model.dart';
import '../../models/safety_tip_model.dart';
import '../../services/database_service.dart';
import '../../services/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../models/behaviour_rating_model.dart';
import '../../widgets/user_behaviour_rating_dialog.dart';

// Design tokens
class _P {
  _P._();
  static Color get card => AppColors.card;
  static Color get cardOutline => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textMeta => AppColors.textHint;
  static Color get purple => AppColors.isDarkMode ? const Color(0xFF9D7BFF) : const Color(0xFF7C3AED);
}

class PublicProfileScreen extends StatefulWidget {
  final String userId;
  const PublicProfileScreen({super.key, required this.userId});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final _db = DatabaseService();
  final _sessionManager = SessionManager();
  UserModel? _user;
  int _streak = 0;
  bool _isLoading = true;
  int _activeTab = 0;
  bool _isConnecting = false;
  // 'none' | 'pending_sent' | 'pending_received' | 'connected'
  String _connectionStatus = 'none';

  bool get _isMe {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    return myUid != null && widget.userId == myUid;
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = await _db.fetchUser(widget.userId);
      final streak = await _db.fetchUserStreak(widget.userId);

      String connStatus = 'none';
      final myUid = FirebaseAuth.instance.currentUser?.uid;
      if (myUid != null && myUid != widget.userId) {
        try {
          final existingSession = await _sessionManager.findExistingSessionBetween(
            firstUserId: myUid,
            secondUserId: widget.userId,
            fragmentType: 'VENTOUT',
          );
          if (existingSession?.sessionId != null) {
            connStatus = 'connected';
          } else {
            final existingReq =
                await _sessionManager.findExistingConnectionRequestBetween(
              firstUserId: myUid,
              secondUserId: widget.userId,
            );
            if (existingReq != null) {
              if (existingReq.requestStatus == 'accepted') {
                connStatus = 'connected';
              } else if (existingReq.requestStatus == 'pending') {
                connStatus = existingReq.senderId == myUid
                    ? 'pending_sent'
                    : 'pending_received';
              }
            }
          }
        } catch (_) {}
      }

      if (mounted) {
        setState(() {
          _user = user;
          _streak = streak;
          _connectionStatus = connStatus;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnack(String message, {Color? bg}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.dmSans(color: Colors.white)),
        backgroundColor: bg ?? AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  Future<void> _handleConnect() async {
    final myUid = FirebaseAuth.instance.currentUser?.uid;
    if (myUid == null || myUid == widget.userId) return;
    if (_connectionStatus != 'none' || _isConnecting) return;

    setState(() => _isConnecting = true);
    try {
      final me = await _db.fetchUser(myUid);
      await _sessionManager.sendConnectionRequest(
        senderId: myUid,
        senderAnonymousName: me?.anonymousName ?? 'Anonymous',
        senderGender: me?.gender ?? 'NA',
        receiverId: widget.userId,
        receiverAnonymousName: _user?.anonymousName ?? 'Anonymous',
        category: 'Profile',
        fragmentType: 'VENTOUT',
      );
      if (!mounted) return;
      setState(() {
        _isConnecting = false;
        _connectionStatus = 'pending_sent';
      });
      _showSnack('Ping & Connect request sent!');
    } on ConnectionRequestBlockedException catch (error) {
      if (!mounted) return;
      setState(() {
        _isConnecting = false;
        switch (error.reason) {
          case ConnectionRequestBlockReason.outgoingRequestExists:
            _connectionStatus = 'pending_sent';
            break;
          case ConnectionRequestBlockReason.incomingRequestExists:
            _connectionStatus = 'pending_received';
            break;
          case ConnectionRequestBlockReason.sessionExists:
            _connectionStatus = 'connected';
            break;
          case ConnectionRequestBlockReason.userBanned:
            break;
        }
      });
      switch (error.reason) {
        case ConnectionRequestBlockReason.outgoingRequestExists:
          _showSnack('Request already sent and pending.');
          break;
        case ConnectionRequestBlockReason.incomingRequestExists:
          _showSnack('This user already sent you a request. Check Notifications.');
          break;
        case ConnectionRequestBlockReason.sessionExists:
          _showSnack('You are already connected with this user.');
          break;
        case ConnectionRequestBlockReason.userBanned:
          _showSnack(
            error.customMessage ??
                'Your account is currently restricted from connecting.',
            bg: AppColors.error,
          );
          break;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      _showSnack('Failed to send request. Try again.', bg: AppColors.error);
    }
  }

  void _showReportUserDialog() {
    final reasons = [
      'Spam',
      'Harassment or Bullying',
      'Fake Profile',
      'Impersonation',
      'Hate Speech',
      'Explicit/Sexual Content',
      'Self-Harm/Suicide',
      'Other',
    ];
    String? selectedReason;
    final otherCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text('Report User', style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: _P.textPrimary)),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Why are you reporting ${_user?.anonymousName ?? 'this user'}?', style: GoogleFonts.dmSans(fontSize: 13, color: _P.textSecondary)),
                const SizedBox(height: 12),
                ...reasons.map((r) => RadioListTile<String>(
                  title: Text(r, style: GoogleFonts.dmSans(fontSize: 14, color: _P.textPrimary)),
                  value: r,
                  groupValue: selectedReason,
                  onChanged: (v) => setDialogState(() => selectedReason = v),
                  activeColor: AppColors.error,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                )),
                if (selectedReason == 'Other') ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: otherCtrl,
                    maxLines: 3,
                    maxLength: 300,
                    style: GoogleFonts.dmSans(fontSize: 14, color: _P.textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Describe the issue...',
                      hintStyle: GoogleFonts.dmSans(color: _P.textMeta),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: AppColors.surface,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: GoogleFonts.dmSans(color: _P.textSecondary)),
            ),
            TextButton(
              onPressed: () async {
                if (selectedReason == null) return;
                final reason = selectedReason == 'Other'
                    ? otherCtrl.text.trim()
                    : selectedReason!;
                if (reason.isEmpty) return;
                Navigator.pop(ctx);
                await _db.submitUserReport(
                  reportedBy: FirebaseAuth.instance.currentUser?.uid ?? '',
                  reportedUserId: widget.userId,
                  reason: reason,
                  reportedUserName: _user?.anonymousName,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('User reported. Thank you.', style: GoogleFonts.dmSans(color: Colors.white)),
                      backgroundColor: AppColors.primary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    ),
                  );
                }
              },
              child: Text('Submit', style: GoogleFonts.dmSans(color: AppColors.error, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: NB.bg,
        body: const Center(child: CircularProgressIndicator(color: NB.electricPurple)),
      );
    }

    if (_user == null) {
      return Scaffold(
        backgroundColor: NB.bg,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: Center(
          child: Text('User not found', style: NB.body()),
        ),
      );
    }

    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 100),
          physics: const BouncingScrollPhysics(),
          child: Column(children: [
            _buildHeader(),
            const SizedBox(height: 18),
            _buildAvatar(),
            const SizedBox(height: 16),
            _buildUsername(),
            const SizedBox(height: 6),
            _buildBio(),
            const SizedBox(height: 12),
            _buildRankBadge(),
            const SizedBox(height: 18),
            _buildConnectButton(),
            const SizedBox(height: 22),
            _buildStats(),
            const SizedBox(height: 22),
            _buildTabs(),
            const SizedBox(height: 18),
            if (_activeTab == 0) _buildSafetyTips(),
            if (_activeTab == 1) _buildVibes(),
          ]),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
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
          const SizedBox(width: 12),
          Text('anonymous profile', style: NB.heading(size: 18)),
          const Spacer(),
          if (!_isMe)
            PopupMenuButton<String>(
              icon: Container(
                width: 40,
                height: 40,
                decoration: NB.cardDecoration(
                  bg: NB.card,
                  radius: NB.radiusSm,
                  boxShadow: NB.shadowSm,
                ),
                child: Icon(Icons.more_horiz_rounded, size: 20, color: NB.textPrimary),
              ),
              padding: EdgeInsets.zero,
              onSelected: (value) {
                if (value == 'report') _showReportUserDialog();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'report',
                  child: Row(children: [
                    Icon(Icons.flag_outlined, size: 18, color: AppColors.error),
                    const SizedBox(width: 8),
                    Text('Report User', style: NB.label(color: AppColors.error)),
                  ]),
                ),
              ],
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildRankBadge() {
    final rating = _user?.behaviourRating ?? const BehaviourRatingModel();
    return Center(
      child: NBPressable(
        onTap: () => UserBehaviourRatingDialog.show(
          context,
          rating: rating,
          username: _user?.anonymousName ?? 'Anonymous',
          isMe: _isMe,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: NB.cardDecoration(
            bg: NB.acidYellow,
            borderColor: NB.borderBlack,
            borderWidth: 2,
            radius: NB.radiusPill,
            boxShadow: NB.shadowSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 15, color: NB.deepBlack),
              const SizedBox(width: 5),
              Text(
                rating.isEstablished
                    ? '${rating.averageScore.toStringAsFixed(1)} · ${rating.trustBadgeLabel}'
                    : 'New Member · Building Reputation',
                style: NB.label(size: 12, color: NB.deepBlack),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.info_outline_rounded, size: 13, color: NB.deepBlack),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final name = _user?.anonymousName ?? 'Anonymous';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    return Center(
      child: NBGlanceAvatar(
        initial: initial,
        size: 96,
        fontSize: 42,
        borderWidth: 3,
        borderRadius: NB.radiusLg,
        boxShadow: NB.shadow,
      ),
    ).animate().fadeIn(duration: 350.ms).scale(begin: const Offset(0.92, 0.92));
  }

  Widget _buildUsername() {
    return Center(
      child: Text(
        _user?.anonymousName ?? 'Anonymous',
        textAlign: TextAlign.center,
        style: NB.display(size: 26, color: NB.textPrimary),
      ),
    );
  }

  Widget _buildBio() {
    final parts = <String>[];
    if (_user?.collegeName != null && _user!.collegeName != 'Open Community') parts.add(_user!.collegeName!);
    if (_user?.age != null) {
      parts.add('${_user!.age} yrs');
    } else if (_user?.currentYear != null) {
      parts.add(_user!.currentYear!);
    }
    parts.add('anonymous');
    return Center(
      child: Text(
        parts.join(' · '),
        textAlign: TextAlign.center,
        style: NB.caption(size: 12, color: NB.textSecondary, weight: FontWeight.w600),
      ),
    );
  }

  Widget _buildConnectButton() {
    if (_isMe) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: NB.surfaceContainer,
            borderRadius: NB.radiusSm,
            border: Border.all(color: NB.borderBlack, width: 2),
            boxShadow: NB.shadowSm,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified_user_rounded, color: NB.acidLime, size: 18),
              const SizedBox(width: 8),
              Text(
                'THIS IS YOUR ANONYMOUS PROFILE',
                style: NB.mono(size: 11, color: Colors.white, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }

    final isDone = _connectionStatus != 'none';
    final label = switch (_connectionStatus) {
      'connected' => 'Connected ✓',
      'pending_sent' => 'Request Sent ✓',
      'pending_received' => 'Request Received',
      _ => 'Ping & Connect →',
    };
    final icon = switch (_connectionStatus) {
      'connected' => Icons.check_rounded,
      'pending_sent' => Icons.schedule_send_rounded,
      'pending_received' => Icons.notifications_active_rounded,
      _ => Icons.person_add_rounded,
    };
    final bg = switch (_connectionStatus) {
      'connected' => NB.mintGreen,
      'pending_sent' || 'pending_received' => NB.surfaceHigh,
      _ => NB.electricPurple,
    };
    final textColor = switch (_connectionStatus) {
      'connected' => NB.deepBlack,
      'pending_sent' || 'pending_received' => NB.textSecondary,
      _ => Colors.white,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: NBButton(
        label: label,
        icon: icon,
        bg: bg,
        textColor: textColor,
        isLoading: _isConnecting,
        height: 48,
        onTap: isDone || _isConnecting ? null : _handleConnect,
      ),
    );
  }

  Widget _buildStats() {
    final postsCount = _user?.posts?.length ?? 0;
    final rating = _user?.behaviourRating ?? const BehaviourRatingModel();
    final ratingScore =
        rating.isEstablished ? '${rating.averageScore.toStringAsFixed(1)} ★' : 'New';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: NBCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        shadow: NB.shadow,
        child: Row(children: [
          _statItem(postsCount.toString(), 'posts', NB.textPrimary),
          _divider(),
          _statItem('$_streak 🔥', 'streak', NB.hotPink),
          _divider(),
          _statItem(ratingScore, 'behaviour', NB.electricPurple),
        ]),
      ),
    );
  }

  Widget _statItem(String value, String label, Color valueColor) {
    return Expanded(
      child: Column(children: [
        Text(value, style: NB.heading(size: 17, color: valueColor, weight: FontWeight.w800)),
        const SizedBox(height: 3),
        Text(label, style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w600)),
      ]),
    );
  }

  Widget _divider() => Container(width: 1.5, height: 34, color: NB.borderBlack);

  Widget _buildTabs() {
    final tabs = ['safety tips', 'vibes'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: NB.card,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          children: List.generate(tabs.length, (i) {
            final active = _activeTab == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _activeTab = i),
                child: Container(
                  decoration: BoxDecoration(
                    color: active ? NB.deepBlack : Colors.transparent,
                    border: i == 0
                        ? const Border(right: BorderSide(color: NB.borderBlack, width: 1.5))
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[i],
                    style: NB.heading(
                      size: 13,
                      color: active ? NB.acidYellow : NB.textSecondary,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildSafetyTips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(children: [
        Row(
          children: [
            Icon(Icons.security_rounded, size: 18, color: AppColors.isDarkMode ? const Color(0xFF22C55E) : const Color(0xFF22C55E)),
            const SizedBox(width: 8),
            Text('Identity Protection Tips', style: GoogleFonts.syne(fontSize: 16, fontWeight: FontWeight.w800, color: _P.textPrimary)),
          ]
        ),
        const SizedBox(height: 12),
        ...SafetyTipsRegistry.allTips.map((tip) {
          return _tipCard(tip.icon, tip.title, tip.description);
        }),
      ]),
    );
  }

  Widget _tipCard(String emoji, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _P.card, borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _P.cardOutline),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF22C55E).withValues(alpha: AppColors.isDarkMode ? 0.15 : 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(emoji, style: const TextStyle(fontSize: 20)),
        ),
        const SizedBox(width: 16),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: _P.textPrimary)),
          const SizedBox(height: 6),
          Text(subtitle, style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w500, color: _P.textSecondary, height: 1.4)),
        ])),
      ]),
    );
  }

  Widget _buildVibes() {
    final interests = _user?.interests ?? ['coding', 'music', 'night owl', 'coffee'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('VIBES', style: GoogleFonts.dmSans(
          fontSize: 11, fontWeight: FontWeight.w700, color: _P.textMeta, letterSpacing: 2.0,
        )),
        const SizedBox(height: 16),
        Wrap(spacing: 8, runSpacing: 8, children: interests.map((i) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _P.purple.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: _P.purple.withValues(alpha: 0.3)),
          ),
          child: Text(i, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: _P.purple)),
        )).toList()),
        const SizedBox(height: 24),
        Text('COLLEGE INFO', style: GoogleFonts.dmSans(
          fontSize: 11, fontWeight: FontWeight.w700, color: _P.textMeta, letterSpacing: 2.0,
        )),
        const SizedBox(height: 16),
        _infoRow('🏛️', 'College', _user?.collegeName ?? 'Unknown'),
        _infoRow('📚', 'Year', _user?.currentYear ?? 'N/A'),
        _infoRow('🎓', 'Batch', _user?.batchYear ?? 'N/A'),
        _infoRow('👤', 'Gender', _user?.gender ?? 'Anonymous'),
      ]),
    );
  }

  Widget _infoRow(String emoji, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 10),
        Text(label, style: GoogleFonts.dmSans(fontSize: 13, color: _P.textMeta)),
        const Spacer(),
        Text(value, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: _P.textPrimary)),
      ]),
    );
  }
}
