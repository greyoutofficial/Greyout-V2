import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/user_model.dart';
import '../../models/safety_tip_model.dart';
import '../../models/behaviour_rating_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/sdui_renderer.dart';
import '../../widgets/user_behaviour_rating_dialog.dart';

class _P {
  _P._();
  static Color get textPrimary =>
      AppColors.isDarkMode ? AppColors.textPrimary : const Color(0xFF1A1A2E);
  static Color get statGreen => const Color(0xFF22C55E);
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _db = DatabaseService();
  UserModel? _user;
  int _streak = 0;
  int _postCount = 0;
  bool _isLoading = true;
  int _activeTab = 0; // 0: Menu, 1: Safety Tips, 2: Vibes

  static UserModel? _cachedProfileUser;
  static int? _cachedStreak;
  static int? _cachedPostCount;

  @override
  void initState() {
    super.initState();
    if (_cachedProfileUser != null) {
      _user = _cachedProfileUser;
      _streak = _cachedStreak ?? 0;
      _postCount = _cachedPostCount ?? 0;
      _isLoading = false;
    }
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _isLoading = false);
      return;
    }
    final results = await Future.wait([
      _db.fetchUser(uid),
      _db.fetchUserStreak(uid),
      _db.countUserPosts(uid),
    ]);
    if (mounted) {
      setState(() {
        _user = results[0] as UserModel?;
        _streak = results[1] as int;
        _postCount = results[2] as int;
        _isLoading = false;
      });
      _cachedProfileUser = _user;
      _cachedStreak = _streak;
      _cachedPostCount = _postCount;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: NB.bg,
      child: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: NB.electricPurple,
                  strokeWidth: 2.5,
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 100),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    const SduiSlot(placement: 'profile_top'),
                    const SizedBox(height: 20),
                    _buildAvatar(),
                    const SizedBox(height: 16),
                    _buildUsername(),
                    const SizedBox(height: 6),
                    _buildBio(),
                    _buildBehaviourRatingBadge(),
                    const SizedBox(height: 22),
                    _buildStats(),
                    const SizedBox(height: 22),
                    _buildTabs(),
                    const SizedBox(height: 18),
                    if (_activeTab == 0) _buildMenuItems(),
                    if (_activeTab == 1) _buildSafetyTips(),
                    if (_activeTab == 2) _buildVibes(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          Text('profile', style: NB.display(size: 26, color: NB.textPrimary)),
          const Spacer(),
          NBPressable(
            onTap: () => context.push('/settings'),
            child: Container(
              width: 40,
              height: 40,
              decoration: NB.cardDecoration(
                bg: NB.card,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: Icon(
                Icons.settings_outlined,
                size: 20,
                color: NB.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    final rating = _user?.behaviourRating ?? const BehaviourRatingModel();
    final name = _user?.anonymousName ?? 'Anonymous';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    return Center(
      child: NBPressable(
        onTap: () => UserBehaviourRatingDialog.show(
          context,
          rating: rating,
          username: name,
          isMe: true,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            NBGlanceAvatar(
              initial: initial,
              size: 100,
              fontSize: 44,
              borderWidth: 3,
              borderRadius: NB.radiusLg,
              boxShadow: [
                ...NB.purpleGlow,
                ...NB.shadow,
              ],
            ),
            Positioned(
              bottom: -4,
              right: -4,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: NB.acidYellow,
                  shape: BoxShape.circle,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                child: const Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: NB.deepBlack,
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 350.ms).scale(begin: const Offset(0.92, 0.92), end: const Offset(1, 1));
  }

  Widget _buildUsername() {
    final verified = _user?.verificationStatus == 'verified';
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              _user?.anonymousName ?? 'Anonymous',
              textAlign: TextAlign.center,
              style: NB.display(size: 26, color: NB.textPrimary),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (verified) ...[
            const SizedBox(width: 8),
            NBChip(
              label: '✓ verified',
              bg: NB.mintGreen,
              textColor: NB.deepBlack,
              borderColor: NB.borderBlack,
            ),
          ],
        ],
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          parts.join(' · '),
          style: NB.caption(size: 12, color: NB.textSecondary, weight: FontWeight.w600),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildBehaviourRatingBadge() {
    final rating = _user?.behaviourRating ?? const BehaviourRatingModel();
    return Center(
      child: NBPressable(
        onTap: () => UserBehaviourRatingDialog.show(
          context,
          rating: rating,
          username: _user?.anonymousName ?? 'Anonymous',
          isMe: true,
        ),
        child: Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: NB.cardDecoration(
            bg: NB.acidLime,
            borderColor: NB.borderBlack,
            borderWidth: 2,
            radius: NB.radiusPill,
            boxShadow: NB.shadowSm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, size: 16, color: NB.deepBlack),
              const SizedBox(width: 6),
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

  Widget _buildStats() {
    final rating = _user?.behaviourRating ?? const BehaviourRatingModel();
    final ratingScore =
        rating.isEstablished ? '${rating.averageScore.toStringAsFixed(1)} ★' : 'New';
    final statusText =
        (_user?.verificationStatus == 'verified') ? 'verified' : 'active';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: NBCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        shadow: NB.shadow,
        child: Row(
          children: [
            _statItem(_postCount.toString(), 'posts', NB.textPrimary),
            _divider(),
            _statItem('$_streak 🔥', 'streak', NB.hotPink),
            _divider(),
            _statItem(ratingScore, 'behaviour', NB.electricPurple),
            _divider(),
            _statItem(statusText, 'status', NB.mintGreen),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String value, String label, Color color) => Expanded(
        child: Column(
          children: [
            Text(
              value,
              style: NB.heading(size: 16, color: color, weight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w600),
            ),
          ],
        ),
      );

  Widget _divider() =>
      Container(width: 1.5, height: 34, color: NB.borderBlack);

  Widget _buildTabs() {
    final tabs = ['overview', 'safety', 'vibes'];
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
                    border: i < tabs.length - 1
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

  Widget _buildSafetyTips() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            _streakCard(),
            const SizedBox(height: 20),
            Row(
              children: [
                Icon(Icons.security_rounded, size: 18, color: _P.statGreen),
                const SizedBox(width: 8),
                Text(
                  'Identity Protection Tips',
                  style: GoogleFonts.syne(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: _P.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...SafetyTipsRegistry.allTips.map(
              (tip) => _tipCard(tip.icon, tip.title, tip.description),
            ),
          ],
        ),
      );

  Widget _streakCard() => NBCard(
        shadow: NB.shadowSm,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_streak-day streak',
                    style: NB.heading(size: 16, color: NB.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Login daily to keep it going',
                    style: NB.caption(size: 12),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 8,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: NB.cardSecondary,
                      borderRadius: NB.radiusPill,
                      border: Border.all(color: NB.borderBlack, width: 1.5),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (_streak % 30) / 30,
                      child: Container(
                        decoration: BoxDecoration(
                          color: NB.acidYellow,
                          borderRadius: NB.radiusPill,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _tipCard(String emoji, String title, String sub) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: NBCard(
          shadow: NB.shadowSm,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: NB.mintGreen.withValues(alpha: 0.16),
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: NB.heading(size: 15, color: NB.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sub,
                      style: NB.body(size: 13, color: NB.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildMenuItems() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            _menuItem(
              Icons.article_rounded,
              'My Posts',
              null,
              () => context.push('/my-posts'),
            ),
            _menuItem(
              Icons.notifications_rounded,
              'Notifications',
              'Incoming requests',
              () => context.push('/notifications'),
            ),
            _menuItem(
              Icons.send_rounded,
              'Sent Requests',
              null,
              () => context.push('/sent-requests'),
            ),
            _menuItem(
              Icons.history_rounded,
              'Session History',
              null,
              () => context.push('/session-history'),
            ),
            _menuItem(
              Icons.settings_rounded,
              'Settings',
              null,
              () => context.push('/settings'),
            ),
            const SizedBox(height: 12),
            _menuItem(
              Icons.logout_rounded,
              'Sign Out',
              null,
              () async {
                await AuthService().signOut();
                if (mounted) context.go('/auth');
              },
              isDestructive: true,
            ),
          ],
        ),
      );

  Widget _menuItem(
    IconData icon,
    String title,
    String? sub,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: NBCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          borderColor: isDestructive ? AppColors.error : NB.borderBlack,
          shadow: isDestructive
              ? [BoxShadow(color: AppColors.error, offset: const Offset(3, 3), blurRadius: 0)]
              : NB.shadowSm,
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isDestructive
                      ? AppColors.error.withValues(alpha: 0.14)
                      : NB.electricPurple.withValues(alpha: 0.14),
                  borderRadius: NB.radiusXs,
                  border: Border.all(
                    color: isDestructive ? AppColors.error : NB.borderBlack,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: isDestructive ? AppColors.error : NB.electricPurple,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: NB.heading(
                        size: 15,
                        color: isDestructive ? AppColors.error : NB.textPrimary,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub,
                        style: NB.caption(size: 12),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: isDestructive ? AppColors.error : NB.textPrimary,
              ),
            ],
          ),
        ),
      );

  Widget _buildVibes() {
    final interests =
        _user?.interests ?? ['coding', 'music', 'night owl', 'coffee'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR VIBES',
            style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w800)
                .copyWith(letterSpacing: 1.6),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: interests
                .map(
                  (i) => NBChip(
                    label: i,
                    bg: NB.electricPurple.withValues(alpha: 0.12),
                    textColor: NB.textPrimary,
                    borderColor: NB.borderBlack,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),
          Text(
            'PROFILE INFO',
            style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w800)
                .copyWith(letterSpacing: 1.6),
          ),
          const SizedBox(height: 12),
          NBCard(
            shadow: NB.shadowSm,
            child: Column(
              children: [
                if (_user?.age != null)
                  _infoRow('🎂', 'Age', '${_user!.age}'),
                if (_user?.collegeName != null && _user!.collegeName != 'Open Community')
                  _infoRow('🏛️', 'Community', _user!.collegeName!),
                if (_user?.currentYear != null && _user!.currentYear != 'General')
                  _infoRow('📚', 'Year', _user!.currentYear!),
                if (_user?.batchYear != null && _user!.batchYear != 'General')
                  _infoRow('🎓', 'Batch', _user!.batchYear!),
                _infoRow('👤', 'Gender', _user?.gender ?? 'Anonymous'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String emoji, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 10),
            Text(
              label,
              style: NB.caption(size: 13, color: NB.textSecondary),
            ),
            const Spacer(),
            Text(
              value,
              style: NB.label(size: 13, color: NB.textPrimary),
            ),
          ],
        ),
      );
}
