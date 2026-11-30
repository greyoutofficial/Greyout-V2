import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/guest_helper.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design constants
// ─────────────────────────────────────────────────────────────────────────────

class _C {
  _C._();

  static Color get textTertiary =>
      AppColors.isDarkMode ? const Color(0xFF6C6A82) : const Color(0xFFA0AEC0);
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  int _activeTab = 0;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final _authService = AuthService();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _showEmailFallback = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _saveFcmTokenOnSuccess() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await NotificationService().saveFcmToken(token);
      }
    } catch (_) {}
  }

  String _getAuthErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-deleted':
        return e.message ?? 'This account was deleted by an administrator.';
      case 'email-already-in-use':
        return e.message ?? 'This email is already registered.';
      case 'too-many-requests':
        return 'Too many attempts. Try again later.';
      case 'operation-not-allowed':
        return 'Sign-in method is disabled in Firebase Console (Authentication tab).';
      default:
        return 'Auth error: ${e.message ?? e.code}';
    }
  }

  Future<void> _login() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    if (email.isEmpty || password.isEmpty) {
      _showSnackBar('Email and password required');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await _authService.signIn(email, password);
      final user = credential.user!;

      await _saveFcmTokenOnSuccess();

      if (!user.emailVerified) {
        if (mounted) context.go('/auth/email-verification');
        return;
      }

      if (mounted) {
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
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showSnackBar(_getAuthErrorMessage(e));
    } catch (e) {
      if (mounted) _showSnackBar('Login Failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signup() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();
    final confirm = _confirmCtrl.text.trim();
    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      _showSnackBar('All fields required');
      return;
    }
    if (password != confirm) {
      _showSnackBar('Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _authService.signUp(
        name: name,
        email: email,
        password: password,
      );

      await _saveFcmTokenOnSuccess();

      if (mounted) context.go('/auth/email-verification');
    } on FirebaseAuthException catch (e) {
      if (mounted) _showSnackBar(_getAuthErrorMessage(e));
    } catch (e) {
      if (mounted) _showSnackBar('Signup Failed: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      final credential = await _authService.signInWithGoogle();
      if (credential == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      await _saveFcmTokenOnSuccess();

      if (mounted) {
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
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _showSnackBar(_getAuthErrorMessage(e));
    } catch (e) {
      final errorStr = e.toString();
      if (errorStr.contains('ApiException: 10') ||
          errorStr.contains('12500') ||
          errorStr.contains('DEVELOPER_ERROR')) {
        if (mounted) {
          _showSnackBar('Google Sign-In: SHA-1 fingerprint needed in Firebase Console');
        }
      } else {
        if (mounted) _showSnackBar('Google Sign-In: $errorStr');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loginAsGuest() async {
    setState(() => _isLoading = true);
    try {
      if (_authService.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
    } catch (e) {
      debugPrint('Anonymous auth error (guest mode fallback): $e');
    } finally {
      await GuestHelper.setGuestMode(true);
      if (mounted) {
        setState(() => _isLoading = false);
        context.go('/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Top Header: Tag + Spacious Headline
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          NBTiltPill(
                            label: '✦ 100% ANONYMOUS',
                            bg: NB.acidLime,
                            textColor: NB.deepBlack,
                            angleRadians: -0.02,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: NB.surfaceContainer,
                              borderRadius: NB.radiusXs,
                              border: Border.all(color: NB.borderBlack, width: 1.5),
                            ),
                            child: Text(
                              'GREYOUT V2.0',
                              style: NB.mono(size: 10, color: NB.textSecondary, weight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ).animate().fadeIn(duration: 280.ms),

                      const SizedBox(height: 20),

                      Text(
                        'SPEAK FREELY.\nSTAY GREY.',
                        style: NB.display(
                          size: 34,
                          weight: FontWeight.w800,
                          color: NB.textPrimary,
                        ).copyWith(height: 1.05),
                      ).animate().fadeIn(delay: 80.ms).slideY(begin: 0.05),

                      const SizedBox(height: 10),

                      Text(
                        'Verified anonymous network. No real names, no judgment, zero digital footprint.',
                        style: NB.body(
                          size: 14,
                          color: NB.textSecondary,
                        ),
                      ).animate().fadeIn(delay: 140.ms),

                      const SizedBox(height: 24),

                      // 2. Spacious, Clean Anonymous Identity Card
                      _buildSpaciousIdentityCard()
                          .animate()
                          .fadeIn(delay: 180.ms, duration: 320.ms)
                          .slideY(begin: 0.04),

                      const SizedBox(height: 28),

                      // 3. Primary CTA: Google Sign-In
                      _buildGoogleButton()
                          .animate()
                          .fadeIn(delay: 240.ms)
                          .slideY(begin: 0.04),

                      const SizedBox(height: 12),

                      // 4. Secondary CTA: Explore as Guest
                      _buildExploreFeedsButton()
                          .animate()
                          .fadeIn(delay: 280.ms),

                      const SizedBox(height: 16),

                      // 5. Clean Email Toggle
                      GestureDetector(
                        onTap: () => setState(() => _showEmailFallback = !_showEmailFallback),
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _showEmailFallback ? 'HIDE EMAIL OPTIONS' : 'OR CONTINUE WITH EMAIL',
                                style: NB.mono(
                                  size: 11,
                                  color: NB.textSecondary,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                _showEmailFallback
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: NB.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 6. Expandable Email Form
                      if (_showEmailFallback) ...[
                        const SizedBox(height: 16),
                        _buildTabSwitcher(),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          child: _activeTab == 0 ? _buildLoginForm() : _buildSignUpForm(),
                        ),
                      ],
                    ],
                  ),

                  // 7. Minimal Clean Footer
                  Padding(
                    padding: const EdgeInsets.only(top: 24, bottom: 4),
                    child: _buildFooter(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── Spacious Anonymous Identity Card ──────────────────────────────────────

  Widget _buildSpaciousIdentityCard() {
    return NBCard(
      bg: NB.surfaceCard,
      borderColor: NB.borderBlack,
      borderWidth: NB.borderWidthThick,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Persona Row
          Row(
            children: [
              // Vibrant Avatar Squircle
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C3AED), Color(0xFFFF2E93)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: NB.shadowSm,
                ),
                alignment: Alignment.center,
                child: const Text('👾', style: TextStyle(fontSize: 26)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'ANON_8849',
                          style: NB.heading(size: 16, color: NB.textPrimary, weight: FontWeight.w800),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, size: 15, color: NB.acidLime),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Alias scrambled every 24h · Untraceable by peers',
                      style: NB.body(size: 12, color: NB.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Security Trust Badges
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _badgePill(Icons.bolt_rounded, 'ZERO LOGS', NB.acidLime, NB.deepBlack),
              _badgePill(Icons.lock_rounded, 'ENCRYPTED', NB.surfaceContainer, NB.textPrimary),
              _badgePill(Icons.verified_user_rounded, 'GOVT ID VERIFIED', NB.surfaceContainer, NB.textPrimary),
            ],
          ),
        ],
      ),
    );
  }

  Widget _badgePill(IconData icon, String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: NB.radiusXs,
        border: Border.all(color: NB.borderBlack, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: NB.mono(size: 10, color: fg, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  // ── Buttons ──────────────────────────────────────────────────────────────

  Widget _buildGoogleButton() {
    return NBPressable(
      onTap: _isLoading ? null : _loginWithGoogle,
      child: Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          color: NB.electricPurple,
          borderRadius: NB.radiusSm,
          border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
          boxShadow: NB.shadow,
        ),
        alignment: Alignment.center,
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildGoogleIcon(),
                  const SizedBox(width: 12),
                  Text(
                    'JOIN WITH GOOGLE',
                    style: NB.heading(size: 15, color: Colors.white, weight: FontWeight.w800),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                ],
              ),
      ),
    );
  }

  Widget _buildExploreFeedsButton() {
    return NBPressable(
      onTap: _isLoading ? null : _loginAsGuest,
      child: Container(
        height: 50,
        width: double.infinity,
        decoration: BoxDecoration(
          color: NB.surfaceCard,
          borderRadius: NB.radiusSm,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.visibility_rounded,
              size: 16,
              color: AppColors.isDarkMode ? NB.acidLime : NB.electricPurple,
            ),
            const SizedBox(width: 8),
            Text(
              'EXPLORE ANONYMOUS FEEDS',
              style: NB.mono(size: 12, color: NB.textPrimary, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: NB.borderBlack, width: 1.5),
      ),
      alignment: Alignment.center,
      child: const CustomPaint(
        size: Size(17, 17),
        painter: GoogleLogoPainter(),
      ),
    );
  }

  // ── Email Auth Forms ─────────────────────────────────────────────────────

  Widget _buildTabSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: NB.surfaceCard,
        borderRadius: NB.radiusSm,
        border: Border.all(color: NB.borderBlack, width: 2),
        boxShadow: NB.shadowSm,
      ),
      child: Row(
        children: [
          _tabItem('LOGIN', 0),
          _tabItem('SIGN UP', 1),
        ],
      ),
    );
  }

  Widget _tabItem(String label, int index) {
    final active = _activeTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _activeTab = index),
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? NB.acidLime : Colors.transparent,
            borderRadius: NB.radiusXs,
            border: active ? Border.all(color: NB.borderBlack, width: 1.5) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: NB.mono(
              size: 12,
              color: active ? NB.deepBlack : NB.textSecondary,
              weight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      key: const ValueKey('login'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _inputLabel('EMAIL ADDRESS'),
        const SizedBox(height: 6),
        _inputField(
          controller: _emailCtrl,
          hint: 'you@example.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _inputLabel('PASSWORD'),
        const SizedBox(height: 6),
        _inputField(
          controller: _passwordCtrl,
          hint: '••••••••',
          icon: Icons.lock_outline,
          obscure: _obscurePassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 18,
              color: _C.textTertiary,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push('/auth/forgot-password'),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Forgot Password?',
              style: NB.body(
                size: 12,
                color: NB.accentPurpleInk,
                weight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _primaryButton('Log In', onTap: _login),
      ],
    );
  }

  Widget _buildSignUpForm() {
    return Column(
      key: const ValueKey('signup'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _inputLabel('FULL NAME'),
        const SizedBox(height: 6),
        _inputField(
          controller: _nameCtrl,
          hint: 'Your Name',
          icon: Icons.person_outline_rounded,
        ),
        const SizedBox(height: 14),
        _inputLabel('EMAIL ADDRESS'),
        const SizedBox(height: 6),
        _inputField(
          controller: _emailCtrl,
          hint: 'you@example.com',
          icon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _inputLabel('PASSWORD'),
        const SizedBox(height: 6),
        _inputField(
          controller: _passwordCtrl,
          hint: '••••••••',
          icon: Icons.lock_outline,
          obscure: _obscurePassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 18,
              color: _C.textTertiary,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 14),
        _inputLabel('CONFIRM PASSWORD'),
        const SizedBox(height: 6),
        _inputField(
          controller: _confirmCtrl,
          hint: '••••••••',
          icon: Icons.lock_outline,
          obscure: _obscureConfirm,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              size: 18,
              color: _C.textTertiary,
            ),
            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
          ),
        ),
        const SizedBox(height: 20),
        _primaryButton('Create Account', onTap: _signup),
      ],
    );
  }

  Widget _inputLabel(String text) => Text(
        text,
        style: NB.mono(
          size: 10,
          color: NB.textSecondary,
          weight: FontWeight.w700,
        ),
      );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: NB.surfaceContainer,
        borderRadius: NB.radiusSm,
        border: Border.all(color: NB.borderBlack, width: 2),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscure,
        style: NB.body(size: 14, color: NB.textPrimary),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: NB.body(size: 14, color: NB.textHint),
          prefixIcon: Icon(icon, size: 18, color: NB.textSecondary),
          suffixIcon: suffixIcon,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _primaryButton(String label, {VoidCallback? onTap}) {
    return NBButton(
      label: label.toUpperCase(),
      onTap: onTap,
      bg: NB.acidLime,
      textColor: NB.deepBlack,
      isLoading: _isLoading,
      width: double.infinity,
      height: 52,
    );
  }

  Widget _buildFooter() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.shield_outlined, size: 13, color: NB.acidLime),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'ZERO-LOG CAMPUS PROTOCOL // 100% UNTRACEABLE',
              textAlign: TextAlign.center,
              style: NB.mono(
                size: 9,
                color: NB.textHint,
                weight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
}

/// Official, exact 4-color Google "G" logo vector painter with 1:1 circular proportions.
class GoogleLogoPainter extends CustomPainter {
  const GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 48.0;
    canvas.save();
    canvas.scale(scale, scale);

    // Blue (Horizontal arm & upper right arc)
    final bluePath = Path()
      ..moveTo(45.12, 24.5)
      ..cubicTo(45.12, 22.94, 44.98, 21.44, 44.72, 20.0)
      ..lineTo(24.0, 20.0)
      ..lineTo(24.0, 28.51)
      ..lineTo(35.84, 28.51)
      ..cubicTo(35.33, 31.26, 33.78, 33.59, 31.45, 35.15)
      ..lineTo(31.45, 40.67)
      ..lineTo(38.56, 40.67)
      ..cubicTo(42.72, 36.84, 45.12, 31.2, 45.12, 24.5)
      ..close();
    canvas.drawPath(
      bluePath,
      Paint()
        ..color = const Color(0xFF4285F4)
        ..style = PaintingStyle.fill,
    );

    // Green (Bottom arc)
    final greenPath = Path()
      ..moveTo(24.0, 46.0)
      ..cubicTo(29.94, 46.0, 34.92, 44.03, 38.56, 40.67)
      ..lineTo(31.45, 35.15)
      ..cubicTo(29.48, 36.47, 26.96, 37.25, 24.0, 37.25)
      ..cubicTo(18.27, 37.25, 13.42, 33.38, 11.69, 28.18)
      ..lineTo(4.34, 28.18)
      ..lineTo(4.34, 33.88)
      ..cubicTo(7.96, 41.07, 15.4, 46.0, 24.0, 46.0)
      ..close();
    canvas.drawPath(
      greenPath,
      Paint()
        ..color = const Color(0xFF34A853)
        ..style = PaintingStyle.fill,
    );

    // Yellow (Bottom-left arc)
    final yellowPath = Path()
      ..moveTo(11.69, 28.18)
      ..cubicTo(11.25, 26.86, 11.0, 25.45, 11.0, 24.0)
      ..cubicTo(11.0, 22.55, 11.25, 21.14, 11.69, 19.82)
      ..lineTo(11.69, 14.12)
      ..lineTo(4.34, 14.12)
      ..cubicTo(2.85, 17.09, 2.0, 20.45, 2.0, 24.0)
      ..cubicTo(2.0, 27.55, 2.85, 30.91, 4.34, 33.88)
      ..lineTo(11.69, 28.18)
      ..close();
    canvas.drawPath(
      yellowPath,
      Paint()
        ..color = const Color(0xFFFBBC05)
        ..style = PaintingStyle.fill,
    );

    // Red (Top arc)
    final redPath = Path()
      ..moveTo(24.0, 10.75)
      ..cubicTo(27.23, 10.75, 30.13, 11.86, 32.41, 14.04)
      ..lineTo(38.72, 7.73)
      ..cubicTo(34.91, 4.18, 29.93, 2.0, 24.0, 2.0)
      ..cubicTo(15.4, 2.0, 7.96, 6.93, 4.34, 14.12)
      ..lineTo(11.69, 19.82)
      ..cubicTo(13.42, 14.62, 18.27, 10.75, 24.0, 10.75)
      ..close();
    canvas.drawPath(
      redPath,
      Paint()
        ..color = const Color(0xFFEA4335)
        ..style = PaintingStyle.fill,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
