import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/auth_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

/// PendingVerificationScreen
/// Displays status of identity verification.
/// Shows a rejection message if the document was not accepted.
class PendingVerificationScreen extends StatefulWidget {
  const PendingVerificationScreen({super.key});

  @override
  State<PendingVerificationScreen> createState() => _PendingVerificationScreenState();
}

class _PendingVerificationScreenState extends State<PendingVerificationScreen> {
  final AuthService _authService = AuthService();
  String _status = 'pending';
  String? _rejectionReason;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    _fetchStatus();
  }

  Future<void> _fetchStatus() async {
    final uid = _authService.currentUserId;
    if (uid == null) return;

    setState(() => _isChecking = true);
    try {
      final snap = await FirebaseDatabase.instance.ref('Users/$uid').get();
      if (!snap.exists || snap.value == null) {
        if (mounted) setState(() => _isChecking = false);
        return;
      }
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final status = (data['verificationStatus'] as String? ?? 'pending').toLowerCase();
      final reason = data['rejectionReason'] as String?;
      final anonymousName = data['anonymousName'] as String?;
      final survey = data['atriumSurvey'];

      if (mounted) {
        setState(() {
          _status = status;
          _rejectionReason = reason;
          _isChecking = false;
        });
        
        // Auto-redirect if verified
        if (_status == 'verified') {
          if (anonymousName == null || anonymousName.isEmpty) {
            context.go('/auth/create-profile');
          } else if (survey == null) {
            context.go('/atrium-survey');
          } else {
            context.go('/heart');
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRejected = _status != 'pending' && _status != 'verified';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          context.go('/');
        }
      },
      child: Scaffold(
        backgroundColor: NB.bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                // Top bar
                Row(
                  children: [
                    NBPressable(
                      onTap: () => context.go('/'),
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'atrium verification',
                      style: NB.heading(size: 20),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const NBTiltPill(
                    label: 'ATRIUM ACCESS',
                    bg: NB.electricPurple,
                    textColor: Colors.white,
                    angleRadians: 0.02,
                  ),
                ],
              ),
              const Spacer(),
              // Brutalist Illustration Box
              if (_isChecking)
                const CircularProgressIndicator(color: NB.electricPurple)
              else
                Container(
                  width: 170,
                  height: 170,
                  decoration: NB.cardDecoration(
                    bg: isRejected ? NB.hotPinkContainer : NB.acidYellow,
                    borderColor: NB.borderBlack,
                    borderWidth: 3,
                    boxShadow: isRejected ? NB.shadowPink : NB.shadowLg,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isRejected ? Icons.gpp_bad_rounded : Icons.hourglass_top_rounded,
                        size: 54,
                        color: isRejected ? Colors.white : NB.deepBlack,
                      ).animate(onPlay: (c) => isRejected ? null : c.repeat(reverse: true)).scale(
                            begin: const Offset(0.95, 0.95),
                            end: const Offset(1.08, 1.08),
                            duration: 1.5.seconds,
                          ),
                      const SizedBox(height: 8),
                      Text(
                        isRejected ? 'REJECTED' : 'IN QUEUE',
                        style: NB.heading(
                          size: 13,
                          color: isRejected ? Colors.white : NB.deepBlack,
                        ).copyWith(letterSpacing: 1.5),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 28),

              // Status Chip
              NBChip(
                label: isRejected ? 'ACTION REQUIRED' : 'Verification Pending',
                bg: isRejected ? NB.hotPinkContainer : NB.acidYellow,
                borderColor: NB.borderBlack,
                textColor: isRejected ? Colors.white : NB.deepBlack,
              ),

              const SizedBox(height: 16),

              Text(
                isRejected ? 'Document Not Accepted' : "You're in the queue",
                style: NB.display(size: 30, color: NB.textPrimary),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              if (isRejected)
                NBCard(
                  bg: NB.card,
                  borderColor: NB.hotPinkContainer,
                  shadow: NB.shadowPink,
                  child: Text(
                    _rejectionReason != null && _rejectionReason!.trim().isNotEmpty
                        ? 'Reason: $_rejectionReason\n\nPlease submit an official government ID document to access Atrium.'
                        : 'Your previous submission was not accepted by our moderators. Please upload a valid government ID or document.',
                    style: NB.body(size: 14, color: NB.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                )
              else
                Text(
                  'Our team is reviewing your documents. This typically takes 24–48 hours. You can continue using Feed and Vent Out in the meantime!',
                  style: NB.body(size: 14),
                  textAlign: TextAlign.center,
                ),

              const Spacer(),

              if (isRejected)
                NBButton(
                  label: 'Re-submit Document',
                  icon: Icons.upload_file_rounded,
                  bg: NB.electricPurple,
                  textColor: Colors.white,
                  width: double.infinity,
                  onTap: () => context.push('/auth/upload-document'),
                )
              else
                NBButton(
                  label: 'Check Status',
                  icon: Icons.refresh_rounded,
                  bg: NB.electricPurple,
                  width: double.infinity,
                  onTap: _fetchStatus,
                ),

              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => context.go('/'),
                    child: Text('Return to Feed', style: NB.label(color: NB.textSecondary)),
                  ),
                  const Text(' · '),
                  TextButton(
                    onPressed: () async {
                      await AuthService().signOut();
                      if (!mounted) return;
                      context.go('/auth');
                    },
                    child: Text('Sign Out', style: NB.label(color: AppColors.error)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
  }
}
