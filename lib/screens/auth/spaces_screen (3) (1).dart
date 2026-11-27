// ============================================================
//  SPACES SCREEN — Firebase-powered Groups List
//  Fetches groups from Firebase and navigates to group chat
// ============================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/group_model.dart';
import '../../services/database_service.dart';

// ── Design tokens ────────────────────────────────────────────
class _C {
  _C._();
  static const bg = Color(0xFF0D0D1A);
  static const card = Color(0xFF161626);
  static const borderSubtle = Color(0x0FFFFFFF);
  static const divider = Color(0x12FFFFFF);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF6B7280);
  static const textTertiary = Color(0xFF4B5563);
  static const green = Color(0xFF4CAF50);
  static const purple = Color(0xFF8B5CF6);
  static const purpleLight = Color(0xFF60A5FA);
  static const spacesGreen = Color(0xFF8BC34A);
  static const spacesGreenBg = Color(0xFF1E2D10);
  static const spacesGreenBorder = Color(0xFF4A7A20);
  static const goldText = Color(0xFFFFD700);
  static const goldBorder = Color(0xFFB8860B);
  static const goldBg = Color(0xFF2A1A05);
}

// ── Avatar helpers ───────────────────────────────────────────
String _groupEmoji(String? name) {
  if (name == null || name.isEmpty) {
    return '🌐';
  }
  const emojis = ['🏛️', '🎮', '📚', '🏳️‍🌈', '💼', '🎵', '☕', '🔬', '🎨', '🌿', '💫', '🌙'];
  int idx = 0;
  for (var c in name.codeUnits) {
    idx += c;
  }
  return emojis[idx % emojis.length];
}

Color _groupIconBg(String? name) {
  if (name == null || name.isEmpty) {
    return const Color(0xFF2A2D3E);
  }
  const colors = [
    Color(0xFF2A2D3E), Color(0xFF1E2133), Color(0xFF1A2535),
    Color(0xFF2A1A1A), Color(0xFF2A2010), Color(0xFF1A2A2A),
  ];
  int idx = 0;
  for (var c in name.codeUnits) {
    idx += c;
  }
  return colors[idx % colors.length];
}

// ── Spaces Screen ────────────────────────────────────────────
class SpacesScreen extends StatefulWidget {
  const SpacesScreen({super.key});
  @override
  State<SpacesScreen> createState() => _SpacesScreenState();
}

class _SpacesScreenState extends State<SpacesScreen> {
  final _db = DatabaseService();
  List<GroupModel> _groups = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchGroups();
  }

  /// Fetch groups from Firebase — mirrors Android's fetchGroups()
  Future<void> _fetchGroups() async {
    try {
      final groups = await _db.fetchGroups();
      if (mounted) {
        setState(() {
          _groups = groups;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Handle group tap — navigate to group chat screen
  void _onGroupTap(GroupModel group) {
    if (group.groupId == null) {
      return;
    }
    // Navigate to group chat using go_router
    context.push('/group-chat/${group.groupId}');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _C.bg,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "SPACES" badge
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              decoration: BoxDecoration(
                color: _C.spacesGreenBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _C.spacesGreenBorder),
              ),
              child: Text('SPACES', style: GoogleFonts.dmSans(
                color: _C.spacesGreen, fontSize: 13,
                fontWeight: FontWeight.w600, letterSpacing: 2.5,
              )),
            ),
          ),
          const SizedBox(height: 12),

          // Title row
          Row(
            children: [
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Colors.white, _C.purpleLight],
                  begin: Alignment.centerLeft, end: Alignment.centerRight,
                ).createShader(bounds),
                child: Text('spaces ', style: GoogleFonts.syne(
                  color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800,
                )),
              ),
              const Text('🌐', style: TextStyle(fontSize: 22)),
              const Spacer(),
              // Add group icon
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2D50),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 10),
              // Karma counter
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _C.goldBg, borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _C.goldBorder),
                ),
                child: Row(children: [
                  const Text('💜', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 5),
                  Text('162', style: GoogleFonts.dmSans(
                    color: _C.goldText, fontWeight: FontWeight.w700, fontSize: 15,
                  )),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'tap any space to chat anonymously with members',
            style: GoogleFonts.dmSans(color: _C.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Divider(color: _C.divider, height: 1),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 40, height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  _C.purpleLight.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('loading spaces...', style: GoogleFonts.dmSans(
              color: _C.textSecondary, fontSize: 13,
            )),
          ],
        ),
      );
    }

    if (_groups.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                color: _C.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _C.borderSubtle),
              ),
              child: const Center(
                child: Text('🌐', style: TextStyle(fontSize: 36)),
              ),
            ),
            const SizedBox(height: 16),
            Text('no spaces yet', style: GoogleFonts.syne(
              color: _C.textSecondary, fontSize: 18, fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 6),
            Text('spaces will show up here once created', style: GoogleFonts.dmSans(
              color: _C.textTertiary, fontSize: 13,
            )),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchGroups,
      color: _C.purpleLight,
      backgroundColor: _C.card,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _groups.length,
        itemBuilder: (context, index) {
          final group = _groups[index];
          return _buildSpaceCard(group, index);
        },
      ),
    );
  }

  Widget _buildSpaceCard(GroupModel group, int index) {
    final emoji = _groupEmoji(group.groupName);
    final iconBg = _groupIconBg(group.groupName);

    return GestureDetector(
      onTap: () => _onGroupTap(group),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _C.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _C.borderSubtle),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Emoji icon
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              ),
            ),
            const SizedBox(width: 12),

            // Group details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          group.groupName ?? 'Group',
                          style: GoogleFonts.dmSans(
                            color: _C.textPrimary, fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (group.noOfMembers > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                            color: _C.green, shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${group.noOfMembers} members · ${group.collegeName ?? 'all colleges'}',
                    style: GoogleFonts.dmSans(
                      color: _C.textSecondary, fontSize: 12,
                    ),
                    maxLines: 2, overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Action label
            Text('chat →', style: GoogleFonts.dmSans(
              color: _C.purple, fontWeight: FontWeight.w600, fontSize: 14,
            )),
          ],
        ),
      ),
    ).animate().fadeIn(
      delay: Duration(milliseconds: 60 * index),
      duration: 350.ms,
    ).slideY(begin: 0.05, end: 0, delay: Duration(milliseconds: 60 * index),
      duration: 350.ms, curve: Curves.easeOut,
    );
  }
}
