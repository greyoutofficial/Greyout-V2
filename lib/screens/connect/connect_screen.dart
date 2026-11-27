import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/nb_design_system.dart';
import '../../services/logs_service.dart';
import 'filtered_users_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design tokens  (theme-aware via AppColors)
// ─────────────────────────────────────────────────────────────────────────────

class _S {
  _S._();
  static Color get card => AppColors.card;
  static Color get borderSubtle => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textHint => AppColors.textHint;
  static Color get primaryLight => AppColors.primaryLight;
  static Color get iconBgBase => AppColors.isDarkMode
      ? const Color(0xFF2A2D3E)
      : const Color(0xFFEDE6FF);
  static Color get refreshBg => AppColors.isDarkMode
      ? const Color(0xFF161626)
      : Colors.white;
}

/// Spaces screen — premium UI matching Grey Out design language
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen>
    with TickerProviderStateMixin {
  final _db = DatabaseService();
  List<GroupModel> _allGroups = [];
  List<GroupModel> _groups = [];
  bool _isLoading = true;
  String? _myCollegeName;
  String? _myUserId;
  UserModel? _currentUser;
  Set<String> _memberGroupIds = {};
  Set<String> _mutedGroupIds = {};
  final _searchController = TextEditingController();
  String _searchQuery = '';

  late AnimationController _headerCtrl;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  @override
  void initState() {
    super.initState();
    LogsService().startTracking('spaces');

    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _headerFade = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut));

    _loadGroups();
  }

  @override
  void dispose() {
    LogsService().stopTracking('spaces');
    _headerCtrl.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadGroups() async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId != null) {
        _myUserId = userId;
        final user = await _db.fetchUser(userId);
        _currentUser = user;
        _myCollegeName = user?.collegeName;
      }

      final groups = await _db.fetchGroups();
      final memberIds = <String>{};
      Set<String> mutedIds = {};
      if (_myUserId != null) {
        mutedIds = await _db.fetchMutedGroups(_myUserId!);
      }
      for (final g in groups) {
        if (g.members != null && _myUserId != null && g.members!.contains(_myUserId)) {
          memberIds.add(g.groupName ?? '');
        }
      }

      if (mounted) {
        setState(() {
          _allGroups = groups;
          _memberGroupIds = memberIds;
          _mutedGroupIds = mutedIds;
          _applyFilters();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    _groups = _allGroups.where((group) {
      // Show groups matching user's college OR global (collegeName = "Others")
      final isMyCollege = group.collegeName == _myCollegeName;
      final isGlobal = (group.collegeName ?? '').toLowerCase() == 'others';
      if (!isMyCollege && !isGlobal) return false;
      // Search filter
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = (group.groupName ?? '').toLowerCase();
        if (!name.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  // Derive a consistent emoji from the group name
  String _groupEmoji(String? name) {
    if (name == null || name.isEmpty) return '🌐';
    const emojis = ['🏛️', '🎮', '📚', '🏳️‍🌈', '💼', '🎵', '☕', '🔬', '🎨', '🌿', '💫', '🌙'];
    int idx = 0;
    for (var c in name.codeUnits) {
      idx += c;
    }
    return emojis[idx % emojis.length];
  }

  // Derive a consistent accent color from the group name
  Color _groupIconBg(String? name) {
    if (name == null || name.isEmpty) return _S.iconBgBase;
    final darkColors = [
      const Color(0xFF2A2D3E),
      const Color(0xFF1E2133),
      const Color(0xFF1A2535),
      const Color(0xFF2A1A1A),
      const Color(0xFF2A2010),
      const Color(0xFF1A2A2A),
    ];
    final lightColors = [
      const Color(0xFFEDE6FF),
      const Color(0xFFE3F2FD),
      const Color(0xFFE8F5E9),
      const Color(0xFFFCE4EC),
      const Color(0xFFFFF3E0),
      const Color(0xFFE0F7FA),
    ];
    int idx = 0;
    for (var c in name.codeUnits) {
      idx += c;
    }
    final colors = AppColors.isDarkMode ? darkColors : lightColors;
    return colors[idx % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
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
    return FadeTransition(
      opacity: _headerFade,
      child: SlideTransition(
        position: _headerSlide,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      NBPressable(
                        onTap: () => context.canPop() ? context.pop() : context.go('/'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: NB.cardDecoration(
                            bg: NB.card,
                            radius: NB.radiusSm,
                            boxShadow: NB.shadowSm,
                          ),
                          child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('spaces', style: NB.display(size: 26, color: NB.cobaltBlue)),
                      const SizedBox(width: 6),
                      const Text('🌐', style: TextStyle(fontSize: 20)),
                      const Spacer(),
                      NBPressable(
                        onTap: () => context.push('/create-community'),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: NB.cardDecoration(
                            bg: NB.acidYellow,
                            radius: NB.radiusSm,
                            boxShadow: NB.shadowSm,
                          ),
                          child: const Icon(Icons.add_rounded, size: 22, color: NB.deepBlack),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'tap any college space to chat anonymously with peers',
                    style: NB.caption(size: 12, color: NB.textSecondary, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Container(height: 1.5, color: NB.borderBlack),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchByNameButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: NBCard(
        bg: NB.cobaltBlue.withValues(alpha: 0.08),
        borderColor: NB.borderBlack,
        shadow: NB.shadowSm,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => context.push('/search-by-name'),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: NB.cobaltBlue,
                borderRadius: NB.radiusXs,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: const Icon(Icons.person_search_rounded, size: 18, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Search by Name', style: NB.heading(size: 14, color: NB.textPrimary)),
                  Text('Find & ping someone by their anonymous ID', style: NB.caption(size: 11)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: NB.textPrimary),
          ],
        ),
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
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  _S.primaryLight.withOpacity(0.7),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'loading spaces...',
              style: AppTextStyles.bodySmall.copyWith(
                color: _S.textHint,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadGroups,
      color: _S.primaryLight,
      backgroundColor: _S.refreshBg,
      child: ListView(
        children: [
          _buildSearchByNameButton(),
          _buildSearchBar(),
          _buildCreateSpaceButton(),
          if (_groups.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(
                        color: _S.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _S.borderSubtle),
                      ),
                      child: const Center(child: Text('🌐', style: TextStyle(fontSize: 36))),
                    ),
                    const SizedBox(height: 16),
                    Text('no spaces found', style: AppTextStyles.h4.copyWith(color: _S.textSecondary)),
                    const SizedBox(height: 6),
                    Text('try a different search', style: AppTextStyles.bodySmall.copyWith(color: _S.textHint)),
                  ],
                ),
              ),
            )
          else
            ..._groups.map((group) => _buildGroupTile(group)),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        height: 46,
        decoration: NB.cardDecoration(
          bg: NB.card,
          radius: NB.radiusSm,
          boxShadow: NB.shadowSm,
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) {
            setState(() => _searchQuery = v);
            _applyFilters();
          },
          style: NB.body(size: 14, color: NB.textPrimary, weight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: 'search spaces...',
            hintStyle: NB.body(size: 14, color: NB.textHint),
            prefixIcon: Icon(Icons.search_rounded, color: NB.textPrimary, size: 20),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Future<void> _joinAndNavigate(GroupModel group) async {
    if (_myUserId == null || group.groupName == null) return;
    await _db.joinGroup(group.groupName!, _myUserId!);
    if (mounted) {
      setState(() => _memberGroupIds.add(group.groupName!));
      context.push('/group-chat/${group.groupName}');
    }
  }

  Widget _buildCreateSpaceButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: NBCard(
        bg: NB.card,
        borderColor: NB.borderBlack,
        shadow: NB.shadowSm,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: () => context.push('/create-community'),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: NB.acidYellow,
                borderRadius: NB.radiusXs,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: const Icon(Icons.add_rounded, size: 18, color: NB.deepBlack),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Create Space', style: NB.heading(size: 14, color: NB.textPrimary)),
                  Text('Build a new community with custom filters', style: NB.caption(size: 11)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: NB.textPrimary),
          ],
        ),
      ),
    );
  }

  bool _userPassesFilters(GroupModel group) {
    if (group.filters == null || group.filters!.isEmpty) return true;
    if (_currentUser == null) return false;
    return DatabaseService.filterUsersForCommunity([_currentUser!], group.filters!).isNotEmpty;
  }

  Future<void> _deleteGroup(GroupModel group) async {
    if (group.groupName == null || _myUserId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _S.card,
        title: Text('Delete Space?', style: AppTextStyles.h4.copyWith(color: _S.textPrimary)),
        content: Text('This cannot be undone.', style: GoogleFonts.dmSans(color: _S.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text('Cancel', style: GoogleFonts.dmSans(color: _S.textSecondary))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text('Delete', style: GoogleFonts.dmSans(color: AppColors.error, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _db.deleteGroup(group.groupName!, _myUserId!);
      setState(() => _allGroups.removeWhere((g) => g.groupName == group.groupName));
      _applyFilters();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Widget _buildGroupTile(GroupModel group) {
    final isMember = group.groupName != null && _memberGroupIds.contains(group.groupName);
    final isMuted = group.groupName != null && _mutedGroupIds.contains(group.groupName);
    final isOwner = group.ownerId == _myUserId;
    final passesFilters = _userPassesFilters(group);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: _SpaceCard(
        group: group,
        emoji: _groupEmoji(group.groupName),
        iconBg: _groupIconBg(group.groupName),
        isMember: isMember,
        isMuted: isMuted,
        isOwner: isOwner,
        passesFilters: passesFilters,
        onEnter: (isMember || !passesFilters) ? null : () => _joinAndNavigate(group),
        onChat: isMember && group.groupName != null ? () => context.push('/group-chat/${group.groupName}') : null,
        onToggleMute: isMember && group.groupName != null ? () => _toggleMute(group.groupName!) : null,
        onDelete: isOwner ? () => _deleteGroup(group) : null,
        onShowMembers: group.filters != null && group.filters!.isNotEmpty ? () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (_) => FilteredUsersSheet(filters: group.filters!, collegeName: group.collegeName),
          );
        } : null,
      ),
    );
  }

  Future<void> _toggleMute(String groupName) async {
    if (_myUserId == null) return;
    await _db.toggleMutedGroup(_myUserId!, groupName);
    final updated = await _db.fetchMutedGroups(_myUserId!);
    if (mounted) setState(() => _mutedGroupIds = updated);
  }
}

/// Premium space card matching the Grey Out design language
class _SpaceCard extends StatelessWidget {
  final GroupModel group;
  final String emoji;
  final Color iconBg;
  final bool isMember;
  final bool isMuted;
  final bool isOwner;
  final bool passesFilters;
  final VoidCallback? onEnter;
  final VoidCallback? onChat;
  final VoidCallback? onToggleMute;
  final VoidCallback? onDelete;
  final VoidCallback? onShowMembers;

  const _SpaceCard({
    required this.group,
    required this.emoji,
    required this.iconBg,
    this.isMember = false,
    this.isMuted = false,
    this.isOwner = false,
    this.passesFilters = true,
    this.onEnter,
    this.onChat,
    this.onToggleMute,
    this.onDelete,
    this.onShowMembers,
  });

  @override
  Widget build(BuildContext context) {
    final hasFilters = group.filters != null && group.filters!.isNotEmpty;
    return NBCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      borderColor: NB.borderBlack,
      shadow: isMember
          ? const [BoxShadow(color: NB.cobaltBlue, offset: Offset(3, 3), blurRadius: 0)]
          : NB.shadowSm,
      onTap: isMember ? onChat : (passesFilters ? onEnter : null),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: onShowMembers,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        group.groupName ?? 'Group',
                        style: NB.heading(size: 15, color: NB.textPrimary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isOwner) ...[
                      const SizedBox(width: 6),
                      NBChip(
                        label: 'Owner',
                        bg: NB.acidYellow,
                        textColor: NB.deepBlack,
                        borderColor: NB.borderBlack,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onShowMembers,
                  child: Text(
                    '${group.noOfMembers} members · ${group.collegeName ?? 'all colleges'}${hasFilters ? ' · filtered' : ''}',
                    style: NB.caption(
                      size: 12,
                      color: hasFilters ? NB.cobaltBlue : NB.textSecondary,
                      weight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isOwner) ...[
                GestureDetector(
                  onTap: onDelete,
                  child: Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.error),
                ),
                const SizedBox(width: 8),
              ],
              if (isMember) ...[
                GestureDetector(
                  onTap: onToggleMute,
                  child: Icon(
                    isMuted ? Icons.notifications_off_rounded : Icons.notifications_rounded,
                    size: 19,
                    color: isMuted ? NB.textHint : NB.cobaltBlue,
                  ),
                ),
                const SizedBox(width: 8),
                NBChip(
                  label: 'chat →',
                  bg: NB.acidYellow,
                  textColor: NB.deepBlack,
                  borderColor: NB.borderBlack,
                  onTap: onChat,
                ),
              ] else if (!passesFilters)
                NBChip(
                  label: 'Filtered',
                  bg: NB.cardSecondary,
                  textColor: NB.textHint,
                  borderColor: NB.borderSubtle,
                )
              else
                NBButton(
                  label: 'Join',
                  bg: NB.cobaltBlue,
                  textColor: Colors.white,
                  height: 34,
                  width: 68,
                  shadow: NB.shadowSm,
                  onTap: onEnter,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
