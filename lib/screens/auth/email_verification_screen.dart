import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isSending = false;
  bool _isVerified = false;
  bool _emailSent = false;
  Timer? _pollTimer;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _sendVerificationEmail();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _sendVerificationEmail() async {
    if (_isSending || _resendCooldown > 0) return;
    setState(() => _isSending = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        if (mounted) {
          setState(() {
            _emailSent = true;
            _resendCooldown = 60;
          });
          _startCooldownTimer();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Verification email sent to ${user.email}',
                style: NB.mono(size: 12, color: NB.deepBlack, weight: FontWeight.w700),
              ),
              backgroundColor: NB.acidLime,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: NB.radiusXs,
                side: const BorderSide(color: NB.borderBlack, width: 2),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to send email: $e',
              style: NB.mono(size: 12, color: Colors.white, weight: FontWeight.w600),
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: NB.radiusXs,
              side: const BorderSide(color: NB.borderBlack, width: 2),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _resendCooldown--);
      if (_resendCooldown <= 0) timer.cancel();
    });
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      await _checkVerification();
    });
  }

  Future<void> _checkVerification() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      await user.reload();
      final refreshedUser = FirebaseAuth.instance.currentUser;
      if (refreshedUser != null && refreshedUser.emailVerified) {
        _pollTimer?.cancel();
        try {
          await FirebaseDatabase.instance
              .ref('Users')
              .child(refreshedUser.uid)
              .child('isEmailVerified')
              .set(true);
        } catch (_) {}
        if (mounted) {
          setState(() => _isVerified = true);
          await Future.delayed(const Duration(milliseconds: 1200));
          if (mounted) {
            final authService = AuthService();
            final route = await authService.requiredRouteForCurrentUser();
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
        }
      }
    } catch (_) {}
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/auth');
    }
  }

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? 'your email';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: NB.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                // ── Top Bar ──────────────────────────────────────────────
                Row(
                  children: [
                    NBPressable(
                      onTap: _handleBack,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: NB.cardDecoration(
                          bg: NB.card,
                          radius: NB.radiusSm,
                          boxShadow: NB.shadowSm,
                        ),
                        child: Icon(Icons.arrow_back_rounded, color: NB.textPrimary, size: 20),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('verify email', style: NB.heading(size: 20)),
                    const Spacer(),
                    const NBTiltPill(
                      label: 'SECURITY // ZERO-LOG',
                      bg: NB.electricPurple,
                      textColor: Colors.white,
                      angleRadians: 0.02,
                    ),
                  ],
                ),

                const Spacer(flex: 2),

                // ── Brutalist Center Illustration Box ───────────────────
                Container(
                  width: 150,
                  height: 150,
                  decoration: NB.cardDecoration(
                    bg: _isVerified ? NB.mintGreen : NB.surfaceCard,
                    borderColor: NB.borderBlack,
                    borderWidth: NB.borderWidthThick,
                    boxShadow: [
                      BoxShadow(
                        color: _isVerified ? NB.mintGreen : NB.electricPurple,
                        offset: const Offset(5, 5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isVerified) ...[
                        const Icon(Icons.check_circle_rounded, size: 58, color: NB.deepBlack),
                        const SizedBox(height: 8),
                        Text(
                          'VERIFIED',
                          style: NB.heading(size: 13, color: NB.deepBlack).copyWith(letterSpacing: 1.5),
                        ),
                      ] else ...[
                        const Icon(
                          Icons.mark_email_unread_rounded,
                          size: 52,
                          color: NB.electricPurple,
                        ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                              begin: const Offset(0.95, 0.95),
                              end: const Offset(1.08, 1.08),
                              duration: 1.5.seconds,
                            ),
                        const SizedBox(height: 8),
                        Text(
                          'CHECK INBOX',
                          style: NB.heading(size: 12, color: Colors.white).copyWith(letterSpacing: 1.5),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Status Chip ──────────────────────────────────────────
                NBChip(
                  label: _isVerified ? 'Email Verified' : 'Action Required',
                  bg: _isVerified ? NB.mintGreen : NB.acidYellow,
                  borderColor: NB.borderBlack,
                  textColor: NB.deepBlack,
                ),

                const SizedBox(height: 16),

                // ── Title ────────────────────────────────────────────────
                Text(
                  _isVerified ? 'Email Verified!' : 'Verify Your Email',
                  style: NB.display(size: 28, color: NB.textPrimary),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 10),

                // ── Description / Email Badge ────────────────────────────
                if (_isVerified)
                  Text(
                    'Your email has been verified successfully.\nSetting up your profile...',
                    textAlign: TextAlign.center,
                    style: NB.body(size: 14, color: NB.textSecondary),
                  )
                else ...[
                  Text(
                    _emailSent
                        ? 'We sent a verification link to your registered email.\nPlease check your inbox and verify to continue.'
                        : 'Sending verification email...',
                    textAlign: TextAlign.center,
                    style: NB.body(size: 14, color: NB.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: NB.surfaceContainer,
                      borderRadius: NB.radiusXs,
                      border: Border.all(color: NB.borderBlack, width: 1.5),
                      boxShadow: NB.shadowSm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.mail_outline_rounded, size: 16, color: NB.acidLime),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            userEmail,
                            style: NB.mono(size: 13, color: NB.acidLime, weight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // ── Action Buttons ───────────────────────────────────────
                if (!_isVerified) ...[
                  NBButton(
                    label: "I'VE VERIFIED",
                    icon: Icons.refresh_rounded,
                    bg: NB.electricPurple,
                    textColor: Colors.white,
                    width: double.infinity,
                    onTap: _checkVerification,
                  ),
                  const SizedBox(height: 12),
                  if (_resendCooldown > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      alignment: Alignment.center,
                      child: Text(
                        'RESEND IN ${_resendCooldown}S',
                        style: NB.mono(size: 12, color: NB.textHint, weight: FontWeight.w700),
                      ),
                    )
                  else
                    NBButton(
                      label: 'RESEND VERIFICATION EMAIL',
                      icon: Icons.send_rounded,
                      bg: NB.card,
                      textColor: NB.textPrimary,
                      width: double.infinity,
                      onTap: _sendVerificationEmail,
                    ),
                  if (_isSending) ...[
                    const SizedBox(height: 12),
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: NB.electricPurple,
                      ),
                    ),
                  ],
                ],

                const Spacer(flex: 3),

                // ── Bottom Info Banner ───────────────────────────────────
                NBCard(
                  bg: NB.surfaceContainer,
                  borderColor: NB.borderBlack,
                  borderWidth: 1.5,
                  shadow: NB.shadowSm,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, size: 20, color: NB.acidLime),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'We check automatically every few seconds. Once verified, you will be redirected to complete your profile.',
                          style: NB.caption(size: 12, color: NB.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
