import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../services/like_service.dart';
import '../../services/logs_service.dart';
import '../../services/notification_service.dart';
import '../../services/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/sdui_renderer.dart';
import 'post_card.dart';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Design tokens
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

/// Home Feed — Neo-Brutalist redesign
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseService _db = DatabaseService();
  final List<PostModel> _posts = [];
  bool _isLoading = true;
  bool _hasMore = false;
  String? _lastKey;
  bool _isLoadingMore = false;
  int _activeTab = 0; // Default to 0: All Posts (No filter)
  Set<String> _reportedPostIds = {};
  UserModel? _currentUser;
  final Map<String, UserModel> _authors = {};
  static List<PostModel>? _cachedFeedPosts;

  @override
  void initState() {
    super.initState();
    LogsService().startTracking('feed');
    if (_cachedFeedPosts != null && _cachedFeedPosts!.isNotEmpty) {
      _posts.addAll(_cachedFeedPosts!);
      _isLoading = false;
    }
    _initData();
    _incrementDailyFeedXp();
  }

  @override
  void dispose() {
    LogsService().stopTracking('feed');
    super.dispose();
  }

  Future<void> _initData() async {
    // Run all initial feed queries in parallel for instant responsiveness
    await Future.wait([
      _loadInitialPosts(),
      _loadReportedPostIds(),
      _loadCurrentUser(),
      _db.fetchAndCacheColleges(),
    ]);
  }

  void _incrementDailyFeedXp() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      _db.incrementUserXP(uid, 2).catchError((e) {
      });
    }
  }

  Future<void> _loadCurrentUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await LikeService().init(uid);
      final user = await _db.fetchUser(uid);
      if (mounted) setState(() => _currentUser = user);
    }
  }

  /// Fetch post IDs the user has reported so we can hide them.
  Future<void> _loadReportedPostIds() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      _reportedPostIds = await _db.fetchUserReportedPostIds(uid);
    } catch (_) {}
  }

  void _loadBatchAuthors() {
    final ids = _posts.map((p) => p.senderId).whereType<String>().toSet();
    ids.removeWhere(_authors.containsKey);
    if (ids.isEmpty) return;
    Future.wait(ids.map((id) => _db.fetchUser(id))).then((users) {
      for (int i = 0; i < ids.length; i++) {
        final u = users[i];
        if (u != null) _authors[ids.elementAt(i)] = u;
      }
      if (mounted) setState(() {});
    });
  }

  /// Filters and adds posts to the list.
  /// Sorting is chronological (newest first) by default.
  void _processAndAddPosts(List<PostModel> incoming, {bool clear = false}) {
    // Filter reported posts first
    final filtered = incoming
        .where((p) => p.postId == null || !_reportedPostIds.contains(p.postId))
        .toList();

    if (clear) _posts.clear();

    final existingIds = _posts.map((p) => p.postId).whereType<String>().toSet();
    // Firebase returns oldest first in result.posts.
    // We reverse the incoming batch to put newest at the top without duplicating.
    for (final p in filtered.reversed) {
      if (p.postId == null || !existingIds.contains(p.postId)) {
        _posts.add(p);
        if (p.postId != null) existingIds.add(p.postId!);
      }
    }
  }

  Future<void> _loadInitialPosts() async {
    if (!mounted) return;
    if (_posts.isEmpty) {
      setState(() => _isLoading = true);
    }
    try {
      final result = await _db.fetchInitialPosts();
      if (mounted) {
        setState(() {
          _processAndAddPosts(result.posts, clear: true);
          _hasMore = result.hasMore;
          _lastKey = result.lastKey;
          _isLoading = false;
        });
        _cachedFeedPosts = List.from(_posts);
        _loadBatchAuthors();
      }
    } catch (e) {
      debugPrint('Error loading feed: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        final errStr = e.toString().toLowerCase();
        final msg = errStr.contains('permission-denied') || errStr.contains('permission denied')
            ? 'Failed to load feed: Permission denied (Check Firebase Rules)'
            : 'Failed to load feed';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoadingMore || !_hasMore || _lastKey == null) return;
    setState(() => _isLoadingMore = true);
    try {
      final result = await _db.fetchMorePosts(_lastKey!);
      if (mounted) {
        setState(() {
          _processAndAddPosts(result.posts, clear: false);
          _hasMore = result.hasMore;
          _lastKey = result.lastKey;
          _isLoadingMore = false;
        });
        _loadBatchAuthors();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load more posts')),
        );
      }
    }
  }

  // â”€â”€ Open search overlay â”€â”€
  void _openSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SearchOverlay(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity != null && details.primaryVelocity! > 300) {
          context.push('/session-history');
        }
      },
      child: Container(
        color: NB.bg,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              const SduiSlot(placement: 'home_top'),
              _buildHeroBanner(),
              _buildFilterTabs(),
              Expanded(child: _buildFeed()),
            ],
          ),
        ),
      ),
    );
  }

  String _collegeBadgeCode() {
    final name = _currentUser?.collegeName?.trim();
    if (name == null || name.isEmpty) return 'CAMPUS';
    final words =
        name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 2) {
      return words.take(6).map((w) => w[0].toUpperCase()).join();
    }
    return name.length > 8
        ? name.substring(0, 8).toUpperCase()
        : name.toUpperCase();
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // HEADER
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildHeader() {
    final collegeCode = _collegeBadgeCode();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(
        color: NB.surfaceLowest,
        border: Border(
          bottom: BorderSide(color: NB.surfaceHigh, width: 1.5),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 1.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.asset(
                'assets/images/app_logo.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'GREYOUT',
                      style: NB.title(size: 16, color: NB.textPrimary),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: NB.hotPinkContainer,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.borderBlack, width: 1.5),
                      ),
                      child: Text(
                        collegeCode,
                        style: NB.mono(
                          size: 9,
                          color: Colors.white,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  'Confessions Vent',
                  style: NB.mono(
                    size: 10,
                    color: NB.textHint,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          NBPressable(
            onTap: _openSearch,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: NB.surfaceContainer,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.outlineVariant, width: 1.5),
              ),
              child: Icon(
                Icons.search_rounded,
                size: 19,
                color: NB.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const _UnreadBadge(),
        ],
      ),
    );
  }

  Widget _buildHeroBanner() {
    final heroTitle = _activeTab == 1 ? 'NEARBY FEED' : 'ALL CAMPUSES';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heroTitle,
                  style: NB.display(size: 28, color: NB.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              NBPressable(
                onTap: () => context.push('/session-history'),
                child: Container(
                  width: 38,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: NB.acidLime,
                    borderRadius: NB.radiusPill,
                    border: Border.all(color: NB.borderBlack, width: 2),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    size: 14,
                    color: NB.deepBlack,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: NB.acidLime,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                child: Text(
                  '100% ANONYMOUS • TAP TO REACT',
                  style: NB.mono(
                    size: 9,
                    color: NB.deepBlack,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${_collegeBadgeCode()} NODE // ${_posts.length} LIVE',
                  style: NB.mono(size: 10, color: NB.textHint),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // FILTER TABS
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildFilterTabs() {
    final tabs = ['all posts', 'nearby 📍'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = i == _activeTab;
          return Padding(
            padding: EdgeInsets.only(right: i < tabs.length - 1 ? 8 : 0),
            child: GestureDetector(
              onTap: () {
                if (_activeTab != i) {
                  setState(() {
                    _activeTab = i;
                    _posts.clear();
                  });
                  _loadInitialPosts();
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: active ? NB.electricPurple : NB.surfaceLow,
                  borderRadius: NB.radiusPill,
                  border: Border.all(
                    color: active ? NB.borderBlack : NB.outlineVariant,
                    width: active ? 2.5 : 1.5,
                  ),
                  boxShadow: active ? NB.shadowSm : null,
                ),
                child: Text(
                  tabs[i].toUpperCase(),
                  style: NB.mono(
                    size: 11,
                    color: active ? Colors.white : NB.textSecondary,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // FEED
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildFeed() {
    if (_isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: 3,
        itemBuilder: (_, __) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: NBCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    NBSkeleton(width: 40, height: 40, radius: NB.radiusPill),
                    const SizedBox(width: 12),
                    const NBSkeleton(width: 120, height: 16),
                    const Spacer(),
                    const NBSkeleton(width: 60, height: 22),
                  ],
                ),
                const SizedBox(height: 16),
                const NBSkeleton(width: double.infinity, height: 14),
                const SizedBox(height: 8),
                const NBSkeleton(width: 240, height: 14),
                const SizedBox(height: 18),
                Row(
                  children: [
                    NBSkeleton(width: 64, height: 32, radius: NB.radiusPill),
                    const SizedBox(width: 8),
                    NBSkeleton(width: 64, height: 32, radius: NB.radiusPill),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_posts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '¯\\_(ツ)_/¯',
                style: NB.display(size: 42, color: NB.textHint),
              ),
              const SizedBox(height: 16),
              Text(
                'Nothing here yet',
                style: NB.heading(size: 22, color: NB.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Be the first to share something!',
                textAlign: TextAlign.center,
                style: NB.body(size: 14),
              ),
              const SizedBox(height: 24),
              NBButton(
                label: 'Post Anonymously',
                bg: NB.acidYellow,
                textColor: NB.deepBlack,
                width: 210,
                onTap: () => context.push('/add-post'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitialPosts,
      color: NB.electricPurple,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        cacheExtent: 800,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        itemCount: _posts.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _posts.length && _hasMore) {
            if (!_isLoadingMore) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                _loadMorePosts();
              });
            }
            return const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: NB.electricPurple,
                ),
              ),
            );
          }

          final post = _posts[index];
          return _PostCardEntry(
            key: ValueKey(post.postId ?? 'post_$index'),
            post: post,
            viewerCollege: _currentUser?.collegeName,
            authorMap: _authors,
            index: index,
            onDeleted: () {
              setState(() {
                if (post.postId != null) {
                  _posts.removeWhere((p) => p.postId == post.postId);
                } else if (index < _posts.length) {
                  _posts.removeAt(index);
                }
                _cachedFeedPosts = List.from(_posts);
              });
            },
          );
        },
      ),
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// SEARCH OVERLAY (full-screen bottom sheet)
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

class _SearchOverlay extends StatefulWidget {
  const _SearchOverlay();
  @override
  State<_SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends State<_SearchOverlay> {
  final DatabaseService _db = DatabaseService();
  final SessionManager _sessionManager = SessionManager();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<UserModel> _results = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  Timer? _debounce;

  // Track which users have been sent a connect request (local UI state)
  final Set<String> _connectedIds = {};
  final Set<String> _sendingIds = {};

  @override
  void initState() {
    super.initState();
    // Auto-focus the search field
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() {
        _results = [];
        _hasSearched = false;
        _isSearching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    if (!mounted) return;
    setState(() => _isSearching = true);
    try {
      final results = await _db.searchUsersByAnonymousName(query);
      if (mounted) {
        setState(() {
          _results = results;
          _isSearching = false;
          _hasSearched = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSearching = false;
          _hasSearched = true;
        });
      }
    }
  }

  Future<void> _handleConnect(UserModel user) async {
    final receiverId = user.userId;
    final myUserId = FirebaseAuth.instance.currentUser?.uid;
    if (receiverId == null || myUserId == null) return;
    if (receiverId == myUserId) {
      _showSnack('You cannot send a request to yourself');
      return;
    }
    if (_sendingIds.contains(receiverId) ||
        _connectedIds.contains(receiverId)) {
      return;
    }

    setState(() => _sendingIds.add(receiverId));

    try {
      final me = await _db.fetchUser(myUserId);
      await _sessionManager.sendConnectionRequest(
        senderId: myUserId,
        senderAnonymousName: me?.anonymousName ?? 'Anonymous',
        senderGender: me?.gender ?? 'NA',
        receiverId: receiverId,
        receiverAnonymousName: user.anonymousName ?? 'Anonymous',
        category: 'Search',
        fragmentType: 'VENTOUT',
      );

      if (!mounted) return;
      setState(() {
        _sendingIds.remove(receiverId);
        _connectedIds.add(receiverId);
      });
      _showSnack('Connect request sent to ${user.anonymousName ?? 'user'}');
    } on ConnectionRequestBlockedException catch (error) {
      if (!mounted) return;
      switch (error.reason) {
        case ConnectionRequestBlockReason.incomingRequestExists:
          setState(() => _sendingIds.remove(receiverId));
          _showSnack(
            'This user already sent you a request. Accept it from Notifications.',
          );
          break;
        case ConnectionRequestBlockReason.outgoingRequestExists:
          setState(() {
            _sendingIds.remove(receiverId);
            _connectedIds.add(receiverId);
          });
          _showSnack('Request already pending. Reminder sent.');
          break;
        case ConnectionRequestBlockReason.sessionExists:
          setState(() {
            _sendingIds.remove(receiverId);
            _connectedIds.add(receiverId);
          });
          _showSnack(
            'A session already exists with this user. Use Ping to reconnect.',
          );
          break;
        case ConnectionRequestBlockReason.userBanned:
          setState(() => _sendingIds.remove(receiverId));
          _showSnack(
            error.customMessage ??
                'Your account is currently banned from connecting with new people.',
          );
          break;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _sendingIds.remove(receiverId));
      _showSnack('Failed to send request');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDarkMode;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.92,
      decoration: BoxDecoration(
        color: NB.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(
          top: BorderSide(color: NB.borderBlack, width: 3),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: NB.borderBlack,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Row(
              children: [
                Text(
                  'Search',
                  style: NB.display(size: 26, color: NB.textPrimary),
                ),
                const Spacer(),
                NBPressable(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: NB.cardDecoration(
                      bg: NB.card,
                      radius: NB.radiusSm,
                      boxShadow: NB.shadowSm,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: NB.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              decoration: NB.cardDecoration(
                bg: NB.card,
                borderColor: _focusNode.hasFocus ? NB.electricPurple : NB.borderBlack,
                borderWidth: 2,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: TextField(
                controller: _searchCtrl,
                focusNode: _focusNode,
                onChanged: _onSearchChanged,
                style: NB.body(size: 15, color: NB.textPrimary, weight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'Search by anonymous ID...',
                  hintStyle: NB.body(size: 15, color: NB.textHint),
                  prefixIcon: Padding(
                    padding: const EdgeInsets.only(left: 14, right: 10),
                    child: Icon(
                      Icons.search_rounded,
                      size: 22,
                      color: _focusNode.hasFocus ? NB.electricPurple : NB.textHint,
                    ),
                  ),
                  prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Icon(Icons.cancel_rounded, size: 20, color: NB.textHint),
                          ),
                        )
                      : null,
                  suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: _buildResultsBody(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsBody(bool isDark) {
    // Loading state
    if (_isSearching) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 36,
              height: 36,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primaryLight,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Searching...',
              style: GoogleFonts.dmSans(
                fontSize: 14,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      );
    }

    // Empty state â€” no search yet
    if (!_hasSearched) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_search_rounded,
                size: 40,
                color: AppColors.primaryLight.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Find people',
              style: GoogleFonts.dmSans(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 60),
              child: Text(
                'Search by anonymous ID to discover and connect with others',
                textAlign: TextAlign.center,
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: AppColors.textHint,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // No results
    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.textHint.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.search_off_rounded,
                size: 36,
                color: AppColors.textHint.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No results found',
              style: GoogleFonts.dmSans(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try a different anonymous ID',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: AppColors.textHint,
              ),
            ),
          ],
        ),
      );
    }

    // Results list
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () {
            if (_results[index].userId != null) {
              context.push('/public-profile/${_results[index].userId}');
            }
          },
          child: _SearchResultCard(
            user: _results[index],
            isConnected: _connectedIds.contains(_results[index].userId),
            isSending: _sendingIds.contains(_results[index].userId),
            onConnect: () => _handleConnect(_results[index]),
            isDark: isDark,
            index: index,
          ),
        );
      },
    );
  }
}

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// Individual search result card
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

class _SearchResultCard extends StatelessWidget {
  final UserModel user;
  final bool isConnected;
  final bool isSending;
  final VoidCallback onConnect;
  final bool isDark;
  final int index;

  const _SearchResultCard({
    required this.user,
    required this.isConnected,
    required this.isSending,
    required this.onConnect,
    required this.isDark,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final anonymousName = user.anonymousName ?? 'Anonymous';
    final college = user.collegeName ?? '';
    final initials = anonymousName.isNotEmpty
        ? anonymousName[0].toUpperCase()
        : '?';

    return NBCard(
      padding: const EdgeInsets.all(14),
      shadow: NB.shadowSm,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: NB.electricPurple,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: NB.heading(size: 20, color: Colors.white, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  anonymousName,
                  style: NB.heading(size: 15, color: NB.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (college.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    college,
                    style: NB.caption(size: 12, color: NB.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (user.behaviourRating?.isEstablished == true) ...[
            NBChip(
              label: '★ ${user.behaviourRating!.displayScore}',
              bg: NB.acidYellow,
              textColor: NB.deepBlack,
              borderColor: NB.borderBlack,
            ),
            const SizedBox(width: 8),
          ],
          NBButton(
            label: isSending ? '...' : isConnected ? 'Sent ✓' : 'Connect',
            bg: isConnected ? NB.mintGreen : NB.electricPurple,
            textColor: isConnected ? NB.deepBlack : Colors.white,
            height: 36,
            width: 88,
            shadow: NB.shadowSm,
            onTap: (isConnected || isSending) ? null : onConnect,
          ),
        ],
      ),
    ).animate().fadeIn(
          delay: Duration(milliseconds: 40 * index),
          duration: 240.ms,
        );
  }
}

// ── Post card wrapper with one-time fade-in animation ──
class _PostCardEntry extends StatefulWidget {
  final PostModel post;
  final String? viewerCollege;
  final Map<String, UserModel> authorMap;
  final int index;
  final VoidCallback? onDeleted;
  const _PostCardEntry({
    super.key,
    required this.post,
    this.viewerCollege,
    required this.authorMap,
    required this.index,
    this.onDeleted,
  });

  @override
  State<_PostCardEntry> createState() => _PostCardEntryState();
}

class _PostCardEntryState extends State<_PostCardEntry> {
  static final Set<String> _animatedPostIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final card = PostCard(
      post: widget.post,
      viewerCollege: widget.viewerCollege,
      authorMap: widget.authorMap,
      isHighlighted: widget.index == 0,
      onDeleted: widget.onDeleted,
    );
    final pid = widget.post.postId;
    if (pid != null && _animatedPostIds.contains(pid)) {
      return card;
    }
    if (pid != null) {
      if (_animatedPostIds.length > 300) _animatedPostIds.clear();
      _animatedPostIds.add(pid);
    }
    return card.animate().fadeIn(
      delay: Duration(milliseconds: 30 * (widget.index % 4)),
      duration: 220.ms,
    );
  }
}

// ── Self-contained notification badge with blinking dot ──
class _UnreadBadge extends StatefulWidget {
  const _UnreadBadge();
  @override
  State<_UnreadBadge> createState() => _UnreadBadgeState();
}

class _UnreadBadgeState extends State<_UnreadBadge>
    with SingleTickerProviderStateMixin {
  int _count = 0;
  late AnimationController _blinkCtrl;
  late Animation<double> _blinkAnim;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _blinkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _blinkAnim = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _blinkCtrl, curve: Curves.easeInOut));
    _listen();
  }

  void _listen() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _sub = NotificationService().watchUnreadCount(uid).listen((count) {
      if (mounted) {
        setState(() => _count = count);
        if (count > 0) {
          _blinkCtrl.repeat(reverse: true);
        } else {
          _blinkCtrl.stop();
          _blinkCtrl.value = 1.0;
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _blinkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NBPressable(
      onTap: () => context.push('/notifications'),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: NB.surfaceContainer,
              borderRadius: NB.radiusSm,
              border: Border.all(
                color: _count > 0 ? NB.acidLime : NB.outlineVariant,
                width: 1.5,
              ),
            ),
            child: Icon(
              _count > 0
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              size: 19,
              color: NB.textPrimary,
            ),
          ),
          if (_count > 0)
            Positioned(
              top: -2,
              right: -2,
              child: FadeTransition(
                opacity: _blinkAnim,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: NB.acidLime,
                    shape: BoxShape.circle,
                    border: Border.all(color: NB.borderBlack, width: 1.5),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
