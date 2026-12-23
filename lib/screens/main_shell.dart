import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/guest_helper.dart';
import '../services/database_service.dart';
import '../services/presence_service.dart';
import '../services/notification_service.dart';
import '../services/shorebird_service.dart';
import '../services/remote_config_service.dart';
import '../services/feature_flag_service.dart';
import '../theme/app_colors.dart';
import '../theme/nb_design_system.dart';
import '../widgets/neo_brutalist_leaf_icon.dart';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Design tokens
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _N {
  _N._();
  static Color get scaffoldBg => AppColors.background;
}

/// Main shell with bottom navigation â€” redesigned with glassmorphic nav
class MainShell extends StatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final _presenceService = PresenceService();
  bool _isGuest = false;
  StreamSubscription<DatabaseEvent>? _userDeletionSub;

  final _tabPaths = ['/', '/vent', '/heart', '/profile'];
  final _tabLabels = ['FEED', 'VENT', 'ATRIUM', 'PROFILE'];
  final _tabIcons = [
    Icons.local_fire_department_rounded,
    Icons.auto_awesome_rounded,
    Icons.favorite_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recordDailyEntry();
    _trySetupPresence();
    NotificationService().syncFcmToken();
    _checkGuestStatus();
    ShorebirdService().isRestartRequired.addListener(_onShorebirdRestartReady);
  }

  void _onShorebirdRestartReady() {
    if (!mounted || !ShorebirdService().isRestartRequired.value) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Update downloaded! Restart app to apply latest fixes.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: NB.electricPurple,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  void _checkGuestStatus() {
    GuestHelper.isGuest().then((val) {
      if (mounted) setState(() => _isGuest = val);
      if (!val) _watchAccountDeletion();
    });
  }

  void _watchAccountDeletion() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _userDeletionSub?.cancel();
    _userDeletionSub = FirebaseDatabase.instance
        .ref('Users/${user.uid}')
        .onValue
        .listen((event) async {
      if (!mounted) return;
      if (!event.snapshot.exists || event.snapshot.value == null) {
        _userDeletionSub?.cancel();
        try {
          await user.delete();
        } catch (_) {}
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your account was deleted by an administrator.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/auth');
      }
    }, onError: (_) {});
  }

  @override
  void dispose() {
    ShorebirdService().isRestartRequired.removeListener(_onShorebirdRestartReady);
    _userDeletionSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _presenceService.setInactive();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        _recordDailyEntry();
        _trySetupPresence();
        NotificationService().syncFcmToken();
        if (RemoteConfigService().shorebirdAutoCheckEnabled) {
          ShorebirdService().checkForUpdatesInBackground();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        // App went to background or was closed â†’ mark inactive
        _presenceService.setInactive();
        break;
      default:
        break;
    }
  }

  Future<void> _recordDailyEntry() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final isGuest = await GuestHelper.isGuest();
        if (!isGuest) {
          await DatabaseService().recordDailyActivity(user.uid);
        }
      }
    } catch (e) {
    }
  }

  void _trySetupPresence() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    FirebaseDatabase.instance
        .ref('Users/$uid/anonymousName')
        .get()
        .then((snap) {
      if (snap.exists && snap.value != null) {
        _presenceService.setupPresence();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _calculateSelectedIndex(context);
    return AnimatedBuilder(
      animation: Listenable.merge([
        RemoteConfigService().revision,
        FeatureFlagService().revision,
      ]),
      builder: (context, _) {
        final rc = RemoteConfigService();
        final flags = FeatureFlagService();

        Widget bodyContent = widget.child;
        if (rc.maintenanceMode) {
          bodyContent = _buildRemoteGateScreen(
            icon: Icons.construction_rounded,
            title: 'MAINTENANCE MODE',
            message: rc.maintenanceMessage,
            accent: NB.acidLime,
          );
        } else if (rc.isForceUpdateRequired) {
          bodyContent = _buildRemoteGateScreen(
            icon: Icons.system_update_rounded,
            title: 'UPDATE REQUIRED',
            message:
                'Please update GreyOut to version ${rc.minSupportedVersion} or newer to continue.',
            accent: NB.hotPink,
          );
        } else if ((selectedIndex == 0 && !flags.isHomeFeedEnabled) ||
            (selectedIndex == 1 && !flags.isVentOutEnabled) ||
            (selectedIndex == 2 && !flags.isAtriumEnabled)) {
          bodyContent = _buildRemoteGateScreen(
            icon: Icons.pause_circle_outline_rounded,
            title: 'TEMPORARILY PAUSED',
            message:
                'This section is temporarily paused by GreyOut Operations. Check back soon!',
            accent: NB.electricPurple,
          );
        }

        return Scaffold(
          backgroundColor: _N.scaffoldBg,
          // Theme-aware scaffold
          extendBody: true,
          body: bodyContent,
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  Widget _buildRemoteGateScreen({
    required IconData icon,
    required String title,
    required String message,
    required Color accent,
  }) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: NB.cardDecoration(
              bg: NB.card,
              borderColor: accent,
              borderWidth: 2,
              boxShadow: NB.shadowLg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 46, color: accent),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: NB.display(size: 20, color: NB.textPrimary),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: NB.caption(size: 13, color: NB.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _tabActiveColor(int index) {
    switch (index) {
      case 0:
        return NB.accentLimeInk;
      case 1:
        return NB.accentLimeInk;
      case 2:
        return NB.accentPinkInk;
      case 3:
        return NB.accentLimeInk;
      default:
        return NB.accentLimeInk;
    }
  }

  int _calculateSelectedIndex(BuildContext context) {
    try {
      final location = GoRouterState.of(context).matchedLocation;
      if (location.startsWith('/vent')) return 1;
      if (location.startsWith('/heart')) return 2;
      if (location.startsWith('/profile')) return 3;
    } catch (_) {}
    return 0; // '/' (Feed)
  }

  Widget _buildBottomNav() {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final selectedIndex = _calculateSelectedIndex(context);
    return SizedBox(
      height: 82 + bottomPad,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 68 + bottomPad,
            padding: EdgeInsets.only(bottom: bottomPad),
            decoration: BoxDecoration(
              color: NB.surfaceLowest,
              border: Border(
                top: BorderSide(color: NB.surfaceHigh, width: 1.5),
              ),
              boxShadow: const [
                BoxShadow(
                  color: NB.borderBlack,
                  offset: Offset(0, -3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(child: _navItem(0, selectedIndex)),
                Expanded(child: _navItem(1, selectedIndex)),
                const SizedBox(width: 72),
                Expanded(child: _navItem(2, selectedIndex)),
                Expanded(child: _navItem(3, selectedIndex)),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: _buildFab(),
          ),
        ],
      ),
    );
  }

  Widget _navItem(int index, int selectedIndex) {
    final isActive = selectedIndex == index;
    final activeColor = _tabActiveColor(index);
    return GestureDetector(
      onTap: () => _onTabTapped(index, selectedIndex),
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: double.infinity,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            index == 1
                ? NeoBrutalistLeafIcon(
                    size: 22,
                    color: isActive ? activeColor : NB.textHint,
                  )
                : Icon(
                    _tabIcons[index],
                    size: 22,
                    color: isActive ? activeColor : NB.textHint,
                  ),
            const SizedBox(height: 4),
            Text(
              _tabLabels[index],
              style: NB.mono(
                size: 10,
                color: isActive ? activeColor : NB.textHint,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFab() {
    return NBPressable(
      onTap: () => _guardedNavigate(context, '/add-post'),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: NB.acidLime,
          shape: BoxShape.circle,
          border: Border.all(color: NB.borderBlack, width: 3),
          boxShadow: NB.shadow,
        ),
        child: const Icon(Icons.add_rounded, size: 30, color: NB.deepBlack),
      ).animate().scale(
        delay: 220.ms,
        duration: 320.ms,
        curve: Curves.elasticOut,
      ),
    );
  }

  void _onTabTapped(int index, int selectedIndex) {
    HapticFeedback.lightImpact();
    if (index == selectedIndex) return;

    if (_isGuest && index > 0) {
      _showGuestDialog();
      return;
    }

    // Direct, single-click instant navigation
    context.go(_tabPaths[index]);
  }

  Future<void> _guardedNavigate(BuildContext ctx, String path) async {
    final router = GoRouter.of(ctx);
    final isGuest = await GuestHelper.isGuest();
    if (isGuest && mounted) { _showGuestDialog(); return; }
    if (mounted) router.push(path);
  }

  void _showGuestDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: NB.cardDecoration(
            bg: NB.card,
            borderColor: NB.borderBlack,
            borderWidth: 3,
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
                    decoration: BoxDecoration(
                      color: NB.acidYellow,
                      borderRadius: NB.radiusXs,
                      border: Border.all(color: NB.borderBlack, width: 2),
                    ),
                    child: const Icon(Icons.lock_rounded, color: NB.deepBlack, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text('feature locked', style: NB.heading(size: 20)),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Create an account to unlock this feature. As a guest, you can only browse the feed.',
                style: NB.body(size: 14),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        'not now',
                        style: NB.label(color: NB.textSecondary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: NBButton(
                      label: 'sign up →',
                      bg: NB.electricPurple,
                      height: 44,
                      onTap: () {
                        Navigator.pop(ctx);
                        GuestHelper.clearGuestMode();
                        context.go('/auth');
                      },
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
