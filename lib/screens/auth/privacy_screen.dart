import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/nb_design_system.dart';

/// Mirrors: BuiltForPrivacyFragment.java
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Shield Icon Box
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: NB.surfaceCard,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
                  boxShadow: [
                    const BoxShadow(color: NB.electricPurple, offset: Offset(4, 4), blurRadius: 0),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.shield_rounded, size: 44, color: NB.electricPurple),
              ),
              const SizedBox(height: 24),

              NBTiltPill(
                label: 'ZERO-LOG CAMPUS PROTOCOL',
                bg: NB.acidLime,
                textColor: NB.deepBlack,
                angleRadians: -0.02,
              ),
              const SizedBox(height: 18),

              Text(
                'BUILT FOR PRIVACY',
                style: NB.display(size: 28, color: NB.textPrimary, weight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),

              NBCard(
                bg: NB.surfaceCard,
                borderColor: NB.borderBlack,
                borderWidth: NB.borderWidthThick,
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Your real identity is never exposed to peers or professors.\n\n'
                  'We do not sell, track, or leak your activity.\n\n'
                  'Speak freely. Stay anonymous. 100% student protected.',
                  style: NB.body(size: 13, color: NB.textSecondary).copyWith(height: 1.55),
                  textAlign: TextAlign.center,
                ),
              ),

              const Spacer(),

              NBButton(
                label: 'CONTINUE TO GUIDELINES →',
                bg: NB.electricPurple,
                textColor: Colors.white,
                onTap: () => context.go('/auth/guidelines'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
