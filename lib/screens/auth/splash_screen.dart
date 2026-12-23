import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/auth_service.dart';
import '../../services/guest_helper.dart';
import '../../theme/nb_design_system.dart';

/// Mirrors: SplashActivity.java
/// Auth check â†’ verification check â†’ guest redirect
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final AuthService _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    // Delay matching Android's 2-second splash
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    try {
      // Check guest mode
      final isGuest = await GuestHelper.isGuest();
      if (!mounted) return;
      if (isGuest) {
        context.go('/');
        return;
      }

      // Wait for Firebase Auth to initialize and emit the current state.
      // Timeout prevents hanging on splash if auth stream stalls.
      final authUser = await FirebaseAuth.instance
          .authStateChanges()
          .first
          .timeout(const Duration(seconds: 6), onTimeout: () => null);

      if (authUser != null) {
        try {
          final route = await _authService.requiredRouteForCurrentUser();
          if (!mounted) return;

          if (route == '/tutorial' || route == '/') {
            final prefs = await SharedPreferences.getInstance();
            if (!mounted) return;
            final hasSeen = prefs.getBool('has_seen_tutorial') ?? false;
            context.go(!hasSeen ? '/tutorial' : '/');
          } else {
            context.go(route);
          }
        } catch (e) {
          if (mounted) {
            if (_authService.isLoggedIn) {
              context.go('/');
            } else {
              context.go('/auth');
            }
          }
        }
      } else {
        // Not logged in â€” check if first-time user
        final prefs = await SharedPreferences.getInstance();
        final guidelinesSeen = prefs.getBool('isGuidelineChecked') ?? false;
        if (!mounted) return;
        if (!guidelinesSeen) {
          context.go('/auth/guidelines');
        } else {
          final termsAccepted = prefs.getBool('terms_accepted') ?? false;
          context.go(termsAccepted ? '/auth' : '/auth/terms');
        }
      }
    } catch (e) {
      debugPrint('Splash auth check error: $e');
      if (mounted) {
        bool loggedIn = false;
        try {
          loggedIn = _authService.isLoggedIn;
        } catch (_) {}
        context.go(loggedIn ? '/' : '/auth');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.surfaceBase,
      body: SafeArea(
        child: SizedBox.expand(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Spacer(),
                // Slanted Underground Badge over Stacked Logo Block
                Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 26),
                        decoration: BoxDecoration(
                          color: NB.surfaceLowest,
                          borderRadius: NB.radiusSm,
                          border: Border.all(color: NB.electricPurple, width: 3),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x997C3AED),
                              blurRadius: 20,
                              spreadRadius: 0,
                            ),
                            BoxShadow(
                              color: NB.electricPurple,
                              offset: Offset(6, 6),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'grey',
                              style: NB.display(size: 64, color: NB.textPrimary)
                                  .copyWith(letterSpacing: 1.5, height: 0.9),
                            ),
                            Text(
                              'out',
                              style: NB.display(size: 64, color: NB.accentLimeInk)
                                  .copyWith(letterSpacing: 1.5, height: 0.9),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              width: 64,
                              height: 3,
                              color: NB.hotPinkContainer,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'ZERO-LOG ANONYMOUS PROTOCOL',
                              style: NB.mono(
                                size: 10,
                                color: NB.textSecondary,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Positioned(
                        top: -16,
                        right: -10,
                        child: NBTiltPill(
                          label: '100% RAW // ANON',
                          bg: NB.acidLime,
                          textColor: NB.deepBlack,
                          icon: Icons.bolt_rounded,
                          angleRadians: -0.04,
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 450.ms, curve: Curves.easeOut)
                    .slideY(
                        begin: 0.12,
                        end: 0,
                        duration: 450.ms,
                        curve: Curves.easeOutBack),
                const Spacer(),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'INITIALIZING ENCRYPTED NODE...',
                        style: NB.mono(size: 10, color: NB.textHint),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 160,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: NB.radiusXs,
                            border:
                                Border.all(color: NB.borderBlack, width: 2),
                          ),
                          child: LinearProgressIndicator(
                            backgroundColor: NB.surfaceContainer,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(NB.accentLimeInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 260.ms, duration: 360.ms),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
