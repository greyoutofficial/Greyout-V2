import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/neo_brutalist_leaf_icon.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _pages = [
    {
      'title': 'WELCOME TO GREYOUT',
      'tag': 'CAMPUS UNIVERSE',
      'description': 'Your exclusive, anonymous campus social layer. No seniors. No juniors. Just people.',
      'steps': [
        'Generate an untraceable anonymous alias',
        'Verify with your college email (zero-log)',
        'Jump straight into your campus feed',
      ],
      'icon': '🎭',
      'imageAsset': 'assets/images/app_logo.png',
      'accent': NB.electricPurple,
      'accentFg': Colors.white,
    },
    {
      'title': 'VENT OUT ROOMS',
      'tag': '1-ON-1 SAFE SPACE',
      'description': 'A safe, judgment-free space to speak your mind when campus life gets heavy.',
      'steps': [
        'Select what is on your mind',
        'Match instantly with a peer listener',
        'Express freely — chats leave no trace',
      ],
      'icon': '💫',
      'useLeafIcon': true,
      'accent': NB.mintGreen,
      'accentFg': NB.deepBlack,
    },
    {
      'title': 'ATRIUM MATCHING',
      'tag': 'BLIND DATING & VIBES',
      'description': 'Meet verified members based on shared vibe questions.',
      'steps': [
        'Answer 7 quick vibe questions',
        'Get matched with compatible members',
        'Chat anonymously — unmask only if you both choose',
      ],
      'icon': '💫',
      'iconData': Icons.favorite_rounded,
      'accent': NB.hotPink,
      'accentFg': Colors.white,
    },
  ];

  Future<void> _completeTutorial() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_tutorial', true);
    if (mounted) {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cur = _pages[_currentPage];
    final Color accent = cur['accent'] as Color;
    final Color accentFg = cur['accentFg'] as Color;

    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: NB.surfaceContainer,
                      borderRadius: NB.radiusXs,
                      border: Border.all(color: NB.borderBlack, width: 2),
                      boxShadow: NB.shadowSm,
                    ),
                    child: Text(
                      'TUTORIAL [ 0${_currentPage + 1} / 0${_pages.length} ]',
                      style: NB.mono(size: 11, color: NB.textPrimary, weight: FontWeight.w700),
                    ),
                  ),
                  GestureDetector(
                    onTap: _completeTutorial,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: NB.surfaceCard,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.borderBlack, width: 1.5),
                      ),
                      child: Text(
                        'SKIP ✕',
                        style: NB.mono(size: 11, color: NB.textSecondary, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  final p = _pages[index];
                  final pAccent = p['accent'] as Color;
                  final pAccentFg = p['accentFg'] as Color;
                  final steps = p['steps'] as List<String>;

                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),

                        // Icon Container
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: NB.radiusSm,
                            border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
                            boxShadow: [
                              BoxShadow(color: pAccent, offset: const Offset(4, 4), blurRadius: 0),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: p['imageAsset'] != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Transform.scale(
                                    scale: 2.1,
                                    child: Image.asset(
                                      p['imageAsset'] as String,
                                      width: 88,
                                      height: 88,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Text(
                                        p['icon'] as String,
                                        style: const TextStyle(fontSize: 44),
                                      ),
                                    ),
                                  ),
                                )
                              : p['useLeafIcon'] == true
                                  ? NeoBrutalistLeafIcon(
                                      size: 46,
                                      color: pAccent,
                                      outlineColor: NB.borderBlack,
                                      strokeWidth: 2.0,
                                    )
                                  : p['iconData'] != null
                                      ? Icon(
                                          p['iconData'] as IconData,
                                          size: 44,
                                          color: pAccent,
                                        )
                                      : Text(
                                          p['icon'] as String,
                                          style: const TextStyle(fontSize: 44),
                                        ),
                        ),
                        const SizedBox(height: 20),

                        // Slanted tag
                        NBTiltPill(
                          label: p['tag'] as String,
                          bg: pAccent,
                          textColor: pAccentFg,
                          angleRadians: -0.02,
                        ),
                        const SizedBox(height: 16),

                        // Title
                        Text(
                          p['title'] as String,
                          textAlign: TextAlign.center,
                          style: NB.display(
                            size: 26,
                            color: NB.textPrimary,
                            weight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Description
                        Text(
                          p['description'] as String,
                          textAlign: TextAlign.center,
                          style: NB.body(
                            size: 14,
                            color: NB.textSecondary,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Steps Card
                        NBCard(
                          bg: NB.surfaceCard,
                          borderWidth: NB.borderWidthThick,
                          borderColor: NB.borderBlack,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(steps.length, (sIdx) {
                              return Padding(
                                padding: EdgeInsets.only(bottom: sIdx < steps.length - 1 ? 12 : 0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: pAccent,
                                        borderRadius: NB.radiusXs,
                                        border: Border.all(color: NB.borderBlack, width: 1.5),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        '0${sIdx + 1}',
                                        style: NB.mono(
                                          size: 10,
                                          color: pAccentFg,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        steps[sIdx],
                                        style: NB.body(
                                          size: 13,
                                          color: NB.textPrimary,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Bottom Controls
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: NB.surfaceCard,
                border: const Border(
                  top: BorderSide(color: NB.borderBlack, width: NB.borderWidthThick),
                ),
              ),
              child: Row(
                children: [
                  // Progress Dots
                  Row(
                    children: List.generate(
                      _pages.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.only(right: 6),
                        height: 8,
                        width: _currentPage == index ? 24 : 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? accent : NB.surfaceHighest,
                          borderRadius: NB.radiusXs,
                          border: Border.all(color: NB.borderBlack, width: 1.5),
                          boxShadow: _currentPage == index ? NB.shadowSm : null,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),

                  // Next / Done Button
                  NBPressable(
                    onTap: () {
                      if (_currentPage < _pages.length - 1) {
                        _pageController.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        _completeTutorial();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: NB.radiusSm,
                        border: Border.all(color: NB.borderBlack, width: NB.borderWidthThick),
                        boxShadow: NB.shadow,
                      ),
                      child: Text(
                        _currentPage == _pages.length - 1 ? 'GET STARTED ✦' : 'NEXT →',
                        style: NB.heading(
                          size: 14,
                          color: accentFg,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
