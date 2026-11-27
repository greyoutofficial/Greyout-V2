import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/nb_design_system.dart';

/// Mirrors: WelcomeFragment.java
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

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

              // Logo container
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
                  boxShadow: const [
                    BoxShadow(color: NB.electricPurple, offset: Offset(4, 4), blurRadius: 0),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/images/app_logo.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              NBTiltPill(
                label: 'CULTURE UNDERGROUND',
                bg: NB.electricPurple,
                textColor: Colors.white,
                angleRadians: -0.02,
              ),
              const SizedBox(height: 18),

              Text(
                'WELCOME TO GREYOUT',
                style: NB.display(size: 28, color: NB.textPrimary, weight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),

              Text(
                'No seniors. No juniors. No labels.\nJust real people and raw authentic vibes.',
                style: NB.body(size: 14, color: NB.textSecondary),
                textAlign: TextAlign.center,
              ),

              const Spacer(),

              NBButton(
                label: 'GET STARTED →',
                bg: NB.acidLime,
                textColor: NB.deepBlack,
                onTap: () => context.go('/auth'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
