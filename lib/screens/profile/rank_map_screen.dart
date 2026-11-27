import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/database_service.dart';
import '../../utils/rank_helper.dart';
import '../../theme/app_colors.dart';

class _R {
  _R._();
  static Color get bg => AppColors.background;
  static Color get card => AppColors.card;
  static Color get infoCard => AppColors.isDarkMode ? const Color(0xFF0D0E13) : const Color(0xFFF3F4F6);
  static Color get badgeBg => AppColors.isDarkMode ? const Color(0xFF21222C) : const Color(0xFFE5E7EB);
  static Color get border => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get xpPill => AppColors.isDarkMode ? const Color(0xFF1A1B22) : const Color(0xFFFFFFFF);
}

class RankMapScreen extends StatefulWidget {
  const RankMapScreen({super.key});

  @override
  State<RankMapScreen> createState() => _RankMapScreenState();
}

class _RankMapScreenState extends State<RankMapScreen> {
  final _db = DatabaseService();
  int _currentXp = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadXp();
  }

  Future<void> _loadXp() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final user = await _db.fetchUser(uid);
      if (mounted) {
        setState(() {
          _currentXp = user?.xp ?? 0;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _R.bg,
        body: const Center(child: CircularProgressIndicator(color: Color(0xFFFF6D31))),
      );
    }

    final currentRankData = RankHelper.getRankData(_currentXp);
    final nextRankData = RankHelper.getNextRankData(_currentXp);
    
    final int currentRankMinXp = RankHelper.getCurrentRankMinXp(_currentXp);
    final int nextRankMinXp = RankHelper.getNextRankMinXp(_currentXp);
    
    int xpInCurrentTier = _currentXp - currentRankMinXp;
    int xpRequiredForNextTier = nextRankMinXp - currentRankMinXp;
    
    // In case user reached max rank
    if (xpRequiredForNextTier <= 0) xpRequiredForNextTier = 1;
    if (xpInCurrentTier < 0) xpInCurrentTier = 0;
    if (xpInCurrentTier > xpRequiredForNextTier) xpInCurrentTier = xpRequiredForNextTier;
    
    double progress = xpInCurrentTier / xpRequiredForNextTier;

    return Scaffold(
      backgroundColor: _R.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 110,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _R.textSecondary),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('league &', style: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.bold, color: _R.textPrimary)),
            Text('badges', style: GoogleFonts.syne(fontSize: 24, fontWeight: FontWeight.bold, color: _R.textPrimary)),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('tap your avatar · earn XP · level up', style: GoogleFonts.dmSans(fontSize: 12, color: _R.textSecondary)),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: _R.xpPill,
                  border: Border.all(color: _R.border, width: 1),
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.all(12),
                child: Text('$_currentXp XP', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFFFB84D))),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main Rank Card
            Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                decoration: BoxDecoration(
                  color: _R.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
                child: Column(
                  children: [
                    Center(
                      child: Image.asset(
                        currentRankData['image'],
                        height: 72,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.diamond_rounded, 
                          size: 72, 
                          color: currentRankData['color']
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text(
                        currentRankData['name'],
                        style: GoogleFonts.syne(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: currentRankData['color'],
                        ),
                      ),
                    ),
                    Text(
                      currentRankData['title'],
                      style: GoogleFonts.dmSans(fontSize: 16, color: _R.textPrimary),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '"${currentRankData['subtitle']}"',
                        style: GoogleFonts.dmSans(fontSize: 14, fontStyle: FontStyle.italic, color: _R.textSecondary),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: _R.badgeBg,
                              border: Border.all(color: _R.border, width: 1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome, size: 14, color: _R.textPrimary),
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Text('create communities', style: GoogleFonts.dmSans(fontSize: 12, color: _R.textPrimary)),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            decoration: BoxDecoration(
                              color: _R.badgeBg,
                              border: Border.all(color: _R.border, width: 1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Icon(Icons.local_fire_department, size: 14, color: _R.textPrimary),
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Text('streak multiplier ×1.2', style: GoogleFonts.dmSans(fontSize: 12, color: _R.textPrimary)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 28),
                      child: Center(
                        child: Text(
                          nextRankData != null ? 'progress to ${nextRankData['name']}' : 'Max Rank Reached',
                          style: GoogleFonts.dmSans(fontSize: 12, color: _R.textSecondary),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: _R.badgeBg,
                        color: currentRankData['color'],
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Center(
                      child: Text(
                        '$xpInCurrentTier / $xpRequiredForNextTier XP in this tier',
                        style: GoogleFonts.dmSans(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFFFB84D),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Info Card
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 24),
              child: Container(
                decoration: BoxDecoration(
                  color: _R.infoCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFFFFB84D), size: 24),
                    const SizedBox(width: 16),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: GoogleFonts.dmSans(fontSize: 13, color: _R.textPrimary, height: 1.5),
                          children: const [
                            TextSpan(
                              text: 'Your avatar auto-updates ',
                              style: TextStyle(color: Color(0xFFFFB84D), fontWeight: FontWeight.bold),
                            ),
                            TextSpan(
                              text: 'as you level up — each league gets a unique avatar, ring colour, and glow that appears everywhere on the app including your posts and chat bubbles.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // All Ranks Subtitle
            Padding(
              padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
              child: Text(
                'ALL RANKS · 12 LEVELS',
                style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.bold, color: _R.textSecondary, letterSpacing: 0.5),
              ),
            ),

            // Ranks List
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20).copyWith(bottom: 40),
              itemCount: RankHelper.getAllLeagues().length,
              itemBuilder: (context, index) {
                final rank = RankHelper.getAllLeagues()[index];
                
                // Check if user has reached this rank
                bool isUnlocked = _currentXp >= rank['minXp'];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _R.card,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: _R.badgeBg,
                          radius: 32,
                          child: Image.asset(
                            rank['image'],
                            height: 36,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.diamond_rounded, 
                              color: rank['color'],
                              size: 32,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rank['name'],
                              style: GoogleFonts.syne(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: _R.textPrimary,
                              ),
                            ),
                            Text(
                              rank['title'],
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                color: _R.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (isUnlocked)
                          Container(
                            decoration: BoxDecoration(
                              color: _R.badgeBg,
                              border: Border.all(color: _R.border, width: 1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                            child: Row(
                              children: [
                                Icon(Icons.check, size: 14, color: _R.textPrimary),
                                const SizedBox(width: 4),
                                Text('done', style: GoogleFonts.dmSans(fontSize: 12, color: _R.textPrimary)),
                              ],
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: _R.bg,
                              border: Border.all(color: _R.border, width: 1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                            child: Row(
                              children: [
                                Icon(Icons.lock_rounded, size: 14, color: _R.textSecondary),
                                const SizedBox(width: 4),
                                Text('${rank['minXp']} XP', style: GoogleFonts.dmSans(fontSize: 12, color: _R.textSecondary)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

