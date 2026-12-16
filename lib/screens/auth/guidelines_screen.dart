import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Screen data model
// ─────────────────────────────────────────────────────────────────────────────

class _Scr {
  final Color primary;
  final IconData icon;
  final String? imageAsset;
  final String? emoji;
  final String badge;
  final String headline;
  final String body;
  final String btnText;
  final Color btnBg;
  final Color btnFg;

  const _Scr({
    required this.primary,
    required this.icon,
    this.imageAsset,
    this.emoji,
    required this.badge,
    required this.headline,
    required this.body,
    required this.btnText,
    required this.btnBg,
    required this.btnFg,
  });
}

const _screens = <_Scr>[
  _Scr(
    primary: NB.electricPurple,
    icon: Icons.shield_rounded,
    imageAsset: 'assets/images/app_logo.png',
    emoji: '⚡',
    badge: 'WELCOME TO GREYOUT',
    headline: 'YOUR CAMPUS,\nBUT ANONYMOUS',
    body: 'A verified student community where you speak freely — no real names, no judgment, just pure student culture.',
    btnText: 'NEXT →',
    btnBg: NB.electricPurple,
    btnFg: Colors.white,
  ),
  _Scr(
    primary: NB.acidLime,
    icon: Icons.edit_note_rounded,
    emoji: '🏠',
    badge: 'HOME FEED',
    headline: 'POST ANYTHING,\nSTAY GREY',
    body: 'Share confessions, hot takes, and campus moments anonymously. React, comment, vibe — identity stays 100% hidden.',
    btnText: 'NEXT →',
    btnBg: NB.acidLime,
    btnFg: NB.deepBlack,
  ),
  _Scr(
    primary: NB.hotPink,
    icon: Icons.favorite_rounded,
    emoji: '💫',
    badge: 'ATRIUM',
    headline: 'MEET SOMEONE\nFOR REAL',
    body: 'Get matched with a verified student from your campus. Opposite gender, shared vibes — blind anonymous connections.',
    btnText: 'NEXT →',
    btnBg: NB.hotPink,
    btnFg: Colors.white,
  ),
  _Scr(
    primary: NB.mintGreen,
    icon: Icons.record_voice_over_rounded,
    emoji: '🗣️',
    badge: 'VENT OUT',
    headline: "SAY WHAT YOU\nCAN'T SAY ALOUD",
    body: 'Talk to a 1-on-1 peer listener about exam stress, burnout, loneliness — confidential, safe, zero logs.',
    btnText: "LET'S GO ✦",
    btnBg: NB.mintGreen,
    btnFg: NB.deepBlack,
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
// GuidelinesScreen — Electric Neo-Brutalist 6-Page Onboarding
// ─────────────────────────────────────────────────────────────────────────────

class GuidelinesScreen extends StatefulWidget {
  const GuidelinesScreen({super.key});

  @override
  State<GuidelinesScreen> createState() => _GuidelinesScreenState();
}

class _GuidelinesScreenState extends State<GuidelinesScreen> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < _screens.length - 1) {
      _ctrl.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    } else {
      _done();
    }
  }

  Future<void> _done() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isGuidelineChecked', true);
    if (mounted) context.go('/auth/terms');
  }

  @override
  Widget build(BuildContext context) {
    final s = _screens[_page];

    return Scaffold(
      backgroundColor: NB.bg,
      body: Stack(
        children: [
          // Background ambient cyber grain / gradient
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: AppColors.isDarkMode
                      ? [
                          const Color(0xFF191726),
                          NB.bgDark,
                          const Color(0xFF0D0D12),
                        ]
                      : [
                          NB.surfaceLow,
                          NB.bg,
                          NB.surfaceBase,
                        ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),

          // Top Header / Step indicator
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Brand / step tag
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: NB.surfaceContainer,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: s.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'STEP 0${_page + 1} / 0${_screens.length}',
                            style: NB.mono(
                              size: 11,
                              color: NB.textPrimary,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Skip button
                    GestureDetector(
                      onTap: _done,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: NB.surfaceCard,
                          borderRadius: NB.radiusXs,
                          border: Border.all(color: NB.borderBlack, width: 1.5),
                        ),
                        child: Text(
                          'SKIP INTRO ✕',
                          style: NB.mono(
                            size: 11,
                            color: NB.textSecondary,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Main PageView
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 60),
              child: PageView.builder(
                controller: _ctrl,
                itemCount: _screens.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _buildPage(i),
              ),
            ),
          ),

          // Bottom Bar Fade
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 180,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      NB.bg.withValues(alpha: 0.95),
                      NB.bg,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // Bottom Controls (Dots + CTA button)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildBrutalistDots(),
                    const SizedBox(height: 16),
                    _buildActionButton(s),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Page Content ─────────────────────────────────────────────────────────

  Widget _buildPage(int index) {
    final s = _screens[index];

    return SafeArea(
      top: false,
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),

            // Top Icon in Brutalist Box
            _buildTopIcon(s),
            const SizedBox(height: 20),

            // Slanted Category Sticker Pill
            NBTiltPill(
              label: '${s.emoji ?? '✦'} ${s.badge}',
              bg: s.primary,
              textColor: s.btnFg,
              angleRadians: -0.025,
            ),
            const SizedBox(height: 16),

            // Display Headline in Space Grotesk
            Text(
              s.headline,
              textAlign: TextAlign.center,
              style: NB.display(
                size: 32,
                weight: FontWeight.w800,
                color: NB.textPrimary,
              ).copyWith(height: 1.05),
            ),
            const SizedBox(height: 12),

            // Subtitle Body
            Text(
              s.body,
              textAlign: TextAlign.center,
              style: NB.body(
                size: 14,
                color: NB.textSecondary,
                weight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 22),

            // Interactive / Visual Preview Card
            _previewFor(index),

            // Bottom Spacer for navigation controls
            const SizedBox(height: 170),
          ],
        ),
      ),
    );
  }

  // ── Top Icon ─────────────────────────────────────────────────────────────

  Widget _buildTopIcon(_Scr s) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: NB.radiusSm,
        border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
        boxShadow: [
          BoxShadow(
            color: s.primary,
            offset: const Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: s.imageAsset != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: Transform.scale(
                scale: 2.1,
                child: Image.asset(
                  s.imageAsset!,
                  width: 72,
                  height: 72,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(s.icon, size: 36, color: s.primary),
                ),
              ),
            )
          : Icon(s.icon, size: 36, color: s.primary),
    );
  }

  // ── Brutalist Dots ───────────────────────────────────────────────────────

  Widget _buildBrutalistDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_screens.length, (i) {
        final isActive = i == _page;
        final s = _screens[_page];
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isActive ? 28 : 9,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? s.primary : NB.surfaceHighest,
            borderRadius: NB.radiusXs,
            border: Border.all(
              color: NB.borderBlack,
              width: 1.5,
            ),
            boxShadow: isActive ? NB.shadowSm : null,
          ),
        );
      }),
    );
  }

  // ── Action Button ────────────────────────────────────────────────────────

  Widget _buildActionButton(_Scr s) {
    return NBPressable(
      onTap: _next,
      child: Container(
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          color: s.btnBg,
          borderRadius: NB.radiusSm,
          border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
          boxShadow: NB.shadow,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              s.btnText,
              style: NB.heading(
                size: 16,
                color: s.btnFg,
                weight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Slide Previews Router ────────────────────────────────────────────────

  Widget _previewFor(int index) {
    switch (index) {
      case 0:
        return _previewZeroLogIdentity();
      case 1:
        return _previewSocialPost();
      case 2:
        return _previewMatchCard();
      case 3:
        return _previewChatBubbles();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Preview 0: Zero-Log Identity Spec Pass ────────────────────────────────

  Widget _previewZeroLogIdentity() {
    return NBCard(
      bg: NB.surfaceCard,
      borderWidth: NB.borderWidthThick,
      borderColor: NB.borderBlack,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.fingerprint_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'HOLO IDENTITY SPEC',
                      style: NB.mono(size: 11, color: NB.textPrimary, weight: FontWeight.w800),
                    ),
                    Text(
                      'ZERO-LOG PROTOCOL // ENCRYPTED',
                      style: NB.caption(size: 10, color: NB.accentPurpleInk),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: NB.acidLime,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                child: Text(
                  '100% RAW',
                  style: NB.mono(size: 9, color: NB.deepBlack, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Inner Spec Block
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: NB.surfaceContainer,
              borderRadius: NB.radiusXs,
              border: Border.all(color: NB.borderBlack, width: 1.5),
            ),
            child: Row(
              children: [
                // Glitch avatar container
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C1E4A),
                    borderRadius: NB.radiusXs,
                    border: Border.all(color: NB.borderBlack, width: 2),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B5CF6), Color(0xFFFF2E93)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Text('👾', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'ANON_8849',
                            style: NB.heading(size: 15, color: NB.textPrimary, weight: FontWeight.w800),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.verified_rounded, size: 14, color: NB.acidLime),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Scrambled every 24h · Untraceable by faculty or peers',
                        style: NB.body(size: 11, color: NB.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Bullet row tags
          _identityTag(
            icon: Icons.bolt_rounded,
            title: 'CONFESS WITHOUT CONSEQUENCES',
            sub: 'Zero digital footprint. No screenshots tracked.',
            accent: NB.acidLime,
          ),
          const SizedBox(height: 8),
          _identityTag(
            icon: Icons.verified_user_rounded,
            title: 'VERIFIED COLLEGE DOMAIN',
            sub: 'One-way crypto hash. Email verifies student, never identity.',
            accent: NB.hotPink,
          ),
        ],
      ),
    );
  }

  Widget _identityTag({
    required IconData icon,
    required String title,
    required String sub,
    required Color accent,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: NB.radiusXs,
            border: Border.all(color: NB.borderBlack, width: 1.5),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: NB.deepBlack),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: NB.mono(size: 10, color: Colors.white, weight: FontWeight.w800),
              ),
              Text(
                sub,
                style: NB.body(size: 11, color: NB.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Preview 1: Social Post ───────────────────────────────────────────────

  Widget _previewSocialPost() {
    return NBCard(
      bg: NB.surfaceCard,
      borderWidth: NB.borderWidthThick,
      borderColor: NB.borderBlack,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: NB.acidLime,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: NB.shadowSm,
                ),
                alignment: Alignment.center,
                child: const Text('🦊', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SilentFox42',
                      style: NB.heading(size: 14, color: NB.textPrimary, weight: FontWeight.w700),
                    ),
                    Text(
                      'VNIT · 2m ago · 2nd Year CSE',
                      style: NB.caption(size: 10, color: NB.textHint),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: NB.surfaceHigh,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                child: Text(
                  'SPICY',
                  style: NB.mono(size: 9, color: NB.acidLime, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Post Text
          Text(
            '"anyone else pretending to study at the library but doing nothing 😭"',
            style: NB.heading(size: 14, color: NB.textPrimary, weight: FontWeight.w600).copyWith(height: 1.35),
          ),
          const SizedBox(height: 14),

          // Reaction Chips
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _brutalistChip('❤️', '42', NB.hotPink, Colors.white),
              _brutalistChip('😂', '18', NB.acidYellow, NB.deepBlack),
              _brutalistChip('📚', 'studying', NB.surfaceHigh, Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  // ── Preview 2: Match Card (Atrium) ───────────────────────────────────────

  Widget _previewMatchCard() {
    return NBCard(
      bg: NB.surfaceCard,
      borderWidth: NB.borderWidthThick,
      borderColor: NB.borderBlack,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header Match Status
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Avatar Left
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: NB.cobaltBlue,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: NB.shadowSm,
                ),
                alignment: Alignment.center,
                child: const Text('🦊', style: TextStyle(fontSize: 22)),
              ),
              const SizedBox(width: 10),

              // Match Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: NB.hotPink,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: NB.shadowSm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.favorite_rounded, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'MATCHED',
                      style: NB.mono(size: 10, color: Colors.white, weight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Avatar Right
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: NB.hotPink,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: NB.shadowSm,
                ),
                alignment: Alignment.center,
                child: const Text('🌹', style: TextStyle(fontSize: 22)),
              ),
            ],
          ),
          const SizedBox(height: 14),

          Text(
            '98% VIBE SYNCHRONIZED',
            style: NB.mono(size: 12, color: NB.hotPink, weight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'SilentFox42 · MysticRose17 · Same Campus',
            style: NB.caption(size: 11, color: NB.textSecondary),
          ),
          const SizedBox(height: 14),

          // Compatibility Tags
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _brutalistChip('⚙️', 'ENGINEERING', NB.electricPurple, Colors.white),
              const SizedBox(width: 8),
              _brutalistChip('🌙', 'NIGHT OWL', NB.electricPurple, Colors.white),
            ],
          ),
        ],
      ),
    );
  }

  // ── Preview 3: Chat Bubbles (Vent Out) ────────────────────────────────────

  Widget _previewChatBubbles() {
    return NBCard(
      bg: NB.surfaceCard,
      borderWidth: NB.borderWidthThick,
      borderColor: NB.borderBlack,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Room Header
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: NB.mintGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '1-ON-1 ANONYMOUS VENT ROOM',
                style: NB.mono(size: 10, color: NB.mintGreen, weight: FontWeight.w800),
              ),
              const Spacer(),
              Text(
                'ENCRYPTED',
                style: NB.caption(size: 9, color: NB.textHint),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Bubble Left (Peer Listener)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: NB.surfaceHighest,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                alignment: Alignment.center,
                child: const Text('🎧', style: TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: NB.surfaceContainer,
                    borderRadius: NB.radiusSm,
                    border: Border.all(color: NB.borderBlack, width: 2),
                    boxShadow: NB.shadowSm,
                  ),
                  child: Text(
                    'hey, how are you holding up rn?',
                    style: NB.body(size: 13, color: NB.textPrimary),
                  ),
                ),
              ),
              const SizedBox(width: 24),
            ],
          ),
          const SizedBox(height: 12),

          // Bubble Right (User)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 24),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF381E60),
                    borderRadius: NB.radiusSm,
                    border: Border.all(color: NB.borderBlack, width: 2),
                    boxShadow: NB.shadowSm,
                  ),
                  child: Text(
                    'honestly just exhausted with finals 😮‍💨',
                    style: NB.body(size: 13, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                alignment: Alignment.center,
                child: const Text('🎭', style: TextStyle(fontSize: 14)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Brutalist Pill Tag ───────────────────────────────────────────────────

  Widget _brutalistChip(String emoji, String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: NB.radiusXs,
        border: Border.all(color: NB.borderBlack, width: 1.5),
        boxShadow: NB.shadowSm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12)),
          const SizedBox(width: 5),
          Text(
            label,
            style: NB.mono(size: 10, color: fg, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
