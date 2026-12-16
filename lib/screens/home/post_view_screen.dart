import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/comment_model.dart';
import '../../models/reply_model.dart';
import '../../services/database_service.dart';
import '../../services/like_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../widgets/custom_avatar.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design tokens — now fully theme-aware for dark & light mode
// ─────────────────────────────────────────────────────────────────────────────

class _T {
  _T._();

  static Color get textSecondary => AppColors.textSecondary;
  static Color get textBody => AppColors.isDarkMode
      ? const Color(0xFFE0DEEB)
      : AppColors.textSecondary;
  static Color get purple => AppColors.primaryLight;
}

/// Full-screen post view with comments and replies — supports dark & light
class PostViewScreen extends StatefulWidget {
  final String postId;
  const PostViewScreen({super.key, required this.postId});
  @override
  State<PostViewScreen> createState() => _PostViewScreenState();
}

class _PostViewScreenState extends State<PostViewScreen> {
  final _db = DatabaseService();
  final _commentController = TextEditingController();
  final _replyController = TextEditingController();
  final _scrollController = ScrollController();

  PostModel? _post;
  bool _isLiked = false;
  bool _isLoading = true;
  bool _isToggling = false;
  int _lastLikeVersion = -1;
  StreamSubscription? _commentsSub;
  List<CommentModel> _comments = [];
  String? _replyingToCommentId;
  String? _replyingToUserName;
  String? _parentReplyId;
  String _myAnonymousName = 'Anonymous';

  @override
  void initState() {
    super.initState();
    _loadPost();
    _loadUserInfo();
    _watchComments();
    _checkIfLiked();
  }

  Future<void> _loadPost() async {
    try {
      final snapshot = await FirebaseDatabase.instance.ref('Posts').child(widget.postId).get();
      if (snapshot.exists && snapshot.value != null) {
        final post = PostModel.fromJson(Map<dynamic, dynamic>.from(snapshot.value as Map));
        post.postId = widget.postId;
        if (mounted) setState(() { _post = post; _isLoading = false; });
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadUserInfo() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final user = await _db.fetchUser(uid);
    if (user != null && mounted) {
      setState(() => _myAnonymousName = user.anonymousName ?? 'Anonymous');
    }
  }

  void _watchComments() {
    _commentsSub = _db.watchComments(widget.postId).listen((comments) {
      if (mounted) setState(() => _comments = comments);
    });
  }

  Future<void> _checkIfLiked() async {
    final liked = LikeService().isLiked(widget.postId);
    final cachedCount = LikeService().getCount(widget.postId);
    if (liked != _isLiked) {
      _isLiked = liked;
    }
    if (cachedCount > 0 && _post != null) {
      _post!.noOfLikes = cachedCount;
    }
    if (mounted) setState(() {});
  }

  void _syncFromCache() {
    if (_isToggling) return;
    final liked = LikeService().isLiked(widget.postId);
    final cachedCount = LikeService().getCount(widget.postId);
    if (liked != _isLiked || (cachedCount > 0 && _post != null && cachedCount != _post!.noOfLikes)) {
      _isLiked = liked;
      if (cachedCount > 0 && _post != null) _post!.noOfLikes = cachedCount;
      if (mounted) setState(() {});
    }
  }

  Future<void> _toggleLike() async {
    if (_post == null || _isToggling) return;

    _isToggling = true;

    final alreadyLiked = LikeService().isLiked(widget.postId);
    setState(() {
      _isLiked = !alreadyLiked;
      _post!.noOfLikes += _isLiked ? 1 : -1;
      if (_post!.noOfLikes < 0) _post!.noOfLikes = 0;
    });

    final result = await LikeService().toggle(widget.postId);

    _isToggling = false;

    if (!mounted) return;
    _isLiked = result.isLiked;
    _post!.noOfLikes = result.count;
    setState(() {});
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to comment')),
        );
        context.go('/auth');
      }
      return;
    }
    final banStatus = await _db.checkBanStatus(uid);
    if (banStatus.isBanned) {
      if (mounted) _showBanDialog(context, banStatus.formattedMessage);
      return;
    }
    final comment = CommentModel(
      authorName: _myAnonymousName,
      text: text,
      dateTime: DateTime.now().millisecondsSinceEpoch,
      postId: widget.postId,
      userId: uid,
    );
    _commentController.clear();
    // Optimistic UI: append immediately
    setState(() => _comments.add(comment));
    _db.addComment(comment).catchError((e) {
      debugPrint('Failed to add comment: $e');
    });
  }

  Future<void> _addReply(String commentId) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to reply')),
        );
        context.go('/auth');
      }
      return;
    }
    final banStatus = await _db.checkBanStatus(uid);
    if (banStatus.isBanned) {
      if (mounted) _showBanDialog(context, banStatus.formattedMessage);
      return;
    }
    final reply = ReplyModel(
      authorName: _myAnonymousName,
      text: text,
      time: DateTime.now().millisecondsSinceEpoch,
      commentId: commentId,
      userId: uid,
      parentReplyId: _parentReplyId,
    );
    _replyController.clear();
    setState(() { _replyingToCommentId = null; _replyingToUserName = null; _parentReplyId = null; });
    await _db.addReply(reply);
  }

  void _showBanDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NB.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFEF4444), width: 2),
        ),
        title: Row(
          children: [
            const Icon(Icons.block_rounded, color: Color(0xFFEF4444), size: 24),
            const SizedBox(width: 10),
            Text(
              'ACCOUNT SUSPENDED',
              style: NB.heading(size: 15, color: const Color(0xFFEF4444), weight: FontWeight.w800),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: NB.body(size: 13, color: NB.textPrimary)),
            const SizedBox(height: 10),
            Text(
              'Banned users are restricted from commenting or creating posts.',
              style: NB.caption(size: 11.5, color: NB.textSecondary),
            ),
          ],
        ),
        actions: [
          NBButton(
            label: 'OK',
            bg: NB.warmCream,
            textColor: NB.deepBlack,
            height: 36,
            onTap: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  void _showShareOptions() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isAuthor = _post?.senderId != null && _post?.senderId == currentUserId;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            14,
            20,
            24 + MediaQuery.of(sheetContext).padding.bottom,
          ),
          decoration: BoxDecoration(
            color: NB.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: NB.borderBlack, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: NB.borderBlack,
                offset: Offset(0, -4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: NB.borderBlack,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NBTiltPill(
                    label: isAuthor ? 'POST OPTIONS' : 'SHARE POST',
                    bg: isAuthor ? NB.acidLime : NB.electricPurple,
                    textColor: isAuthor ? NB.deepBlack : Colors.white,
                    angleRadians: -0.015,
                  ),
                  Text(
                    isAuthor ? 'ACTIONS' : 'EXTERNAL',
                    style: NB.mono(size: 10, color: NB.textSecondary, weight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _shareOptionTile(
                icon: Icons.copy_rounded,
                label: 'COPY AS TEXT',
                subtitle: 'Copy post content to clipboard',
                badgeColor: NB.acidLime,
                iconColor: NB.deepBlack,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _copyPostAsText();
                },
              ),
              const SizedBox(height: 12),
              _shareOptionTile(
                icon: Icons.share_rounded,
                label: 'SHARE POST',
                subtitle: 'Share via WhatsApp, Instagram & other apps',
                badgeColor: NB.electricPurple,
                iconColor: Colors.white,
                onTap: () {
                  Navigator.pop(sheetContext);
                  _sharePostDirectly();
                },
              ),
              if (isAuthor) ...[
                const SizedBox(height: 12),
                _shareOptionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'DELETE POST',
                  subtitle: 'Permanently remove this post',
                  badgeColor: NB.hotPink,
                  iconColor: Colors.white,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDeletePost();
                  },
                ),
              ] else ...[
                const SizedBox(height: 12),
                _shareOptionTile(
                  icon: Icons.report_problem_rounded,
                  label: 'REPORT POST',
                  subtitle: 'Flag this post for review',
                  badgeColor: NB.hotPink,
                  iconColor: Colors.white,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showReportDialog();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeletePost() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: NB.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: NB.radiusMd,
          side: const BorderSide(color: NB.borderBlack, width: 2.5),
        ),
        title: Text(
          'DELETE POST?',
          style: NB.heading(size: 18, color: NB.textPrimary),
        ),
        content: Text(
          'This action cannot be undone. Your post and all comments will be permanently erased.',
          style: NB.body(size: 14, color: NB.textSecondary),
        ),
        actions: [
          NBPressable(
            onTap: () => Navigator.pop(dialogCtx),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: NB.surfaceHigh,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: Text(
                'CANCEL',
                style: NB.mono(size: 12, color: NB.textPrimary, weight: FontWeight.w700),
              ),
            ),
          ),
          NBPressable(
            onTap: () async {
              Navigator.pop(dialogCtx);
              try {
                if (_post?.postId != null) {
                  await _db.deletePost(_post!.postId!);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Post deleted', style: NB.mono(size: 12, color: Colors.white)),
                      backgroundColor: NB.deepBlack,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to delete post: $e', style: NB.mono(size: 12, color: Colors.white)),
                      backgroundColor: NB.hotPink,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: NB.hotPink,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: Text(
                'DELETE',
                style: NB.mono(size: 12, color: Colors.white, weight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shareOptionTile({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color badgeColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return NBPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: NB.surfaceContainer,
          borderRadius: NB.radiusSm,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: NB.borderBlack,
                    offset: Offset(2, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Icon(icon, size: 22, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: NB.heading(
                      size: 14,
                      color: NB.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: NB.mono(
                      size: 11,
                      color: NB.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: NB.surfaceHigh,
                shape: BoxShape.circle,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: NB.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyPostAsText() {
    if (_post == null) return;
    final buffer = StringBuffer();
    if (_post!.username != null) buffer.writeln('— ${_post!.username}');
    if (_post!.title != null && _post!.title!.isNotEmpty) buffer.writeln('\n${_post!.title}');
    if (_post!.textContent != null && _post!.textContent!.isNotEmpty) buffer.writeln('\n${_post!.textContent}');
    if (_post!.tags != null && _post!.tags!.isNotEmpty) buffer.writeln('\n${_post!.tags!.map((t) => '#$t').join(' ')}');
    buffer.writeln('\n— Shared from Greyout');

    Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Post copied to clipboard', style: GoogleFonts.dmSans(color: Colors.white)),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  Future<void> _sharePostDirectly() async {
    if (_post == null) return;
    final buffer = StringBuffer();
    if (_post!.title != null && _post!.title!.trim().isNotEmpty) {
      buffer.writeln(_post!.title!.trim());
      buffer.writeln();
    }
    if (_post!.textContent != null && _post!.textContent!.trim().isNotEmpty) {
      buffer.writeln(_post!.textContent!.trim());
      buffer.writeln();
    }
    if (_post!.tags != null && _post!.tags!.isNotEmpty) {
      buffer.writeln(_post!.tags!.map((t) => t.startsWith('#') ? t : '#$t').join(' '));
      buffer.writeln();
    }
    final author = _post!.username ?? 'Anonymous';
    buffer.writeln('— Posted by @$author on Greyout');
    buffer.write('👀 Check it out on Greyout: https://greyout.app');

    final textToShare = buffer.toString().trim();

    try {
      if (_post!.contentList != null && _post!.contentList!.isNotEmpty) {
        final imageUrl = _post!.contentList!.first;
        final file = await DefaultCacheManager().getSingleFile(imageUrl);
        if (await file.exists()) {
          await Share.shareXFiles(
            [XFile(file.path)],
            text: textToShare,
            subject: _post!.title ?? 'Greyout Post',
          );
          return;
        }
      }

      await Share.share(
        textToShare,
        subject: _post!.title ?? 'Greyout Post',
      );
    } catch (e) {
      debugPrint('[PostViewScreen] Native share failed, fallback to clipboard: $e');
      Clipboard.setData(ClipboardData(text: textToShare));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Post copied to clipboard!',
              style: GoogleFonts.dmSans(color: Colors.white),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
      }
    }
  }

  void _showReportDialog() {
    if (_post == null) return;
    String selectedReason = 'Spam';
    final reasons = [
      'Spam',
      'Harassment or Bullying',
      'Hate Speech',
      'Explicit / Sexual Content',
      'Violence or Threats',
      'Misinformation',
      'Self-Harm / Suicide',
      'Other',
    ];
    final customReasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.flag_rounded, size: 18, color: AppColors.error),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Report Post', style: GoogleFonts.syne(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary,
                )),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Why are you reporting this post? Your report is anonymous.',
                  style: GoogleFonts.dmSans(
                    color: AppColors.textSecondary, fontSize: 13, height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                ...reasons.map((reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: RadioListTile<String>(
                    title: Text(reason, style: GoogleFonts.dmSans(
                      color: AppColors.textPrimary, fontSize: 14,
                    )),
                    value: reason,
                    groupValue: selectedReason,
                    activeColor: AppColors.error,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    onChanged: (val) => setState(() => selectedReason = val!),
                  ),
                )),
                if (selectedReason == 'Other') ...[
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.3),
                      ),
                    ),
                    child: TextField(
                      controller: customReasonCtrl,
                      maxLines: 3,
                      maxLength: 300,
                      style: GoogleFonts.dmSans(
                        fontSize: 14, color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Describe the issue...',
                        hintStyle: GoogleFonts.dmSans(
                          fontSize: 14, color: AppColors.textHint,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(12),
                        counterStyle: GoogleFonts.dmSans(
                          fontSize: 11, color: AppColors.textHint,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                customReasonCtrl.dispose();
                Navigator.pop(context);
              },
              child: Text('Cancel', style: GoogleFonts.dmSans(color: AppColors.textHint)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                Navigator.pop(context);
                final currentUser = FirebaseAuth.instance.currentUser;
                if (currentUser != null && _post!.postId != null) {
                  final reasonText = selectedReason == 'Other'
                      ? (customReasonCtrl.text.trim().isNotEmpty
                          ? customReasonCtrl.text.trim()
                          : 'Other (no details)')
                      : selectedReason;

                  final report = ReportModel(
                    postId: _post!.postId,
                    reportedBy: currentUser.uid,
                    reported: _post!.senderId,
                    text: reasonText,
                    postTitle: _post!.title,
                    postAuthorName: _post!.username,
                    status: 'pending',
                  );
                  try {
                    await _db.submitReport(report);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Post reported. You won\'t see this post anymore.',
                            style: GoogleFonts.dmSans(color: Colors.white),
                          ),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to submit report. Please try again.', style: GoogleFonts.dmSans(color: Colors.white)),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                }
                customReasonCtrl.dispose();
              },
              child: Text('Submit Report', style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w600, color: Colors.white,
              )),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _commentsSub?.cancel();
    _commentController.dispose();
    _replyController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (LikeService().version != _lastLikeVersion) {
      _lastLikeVersion = LikeService().version;
      _syncFromCache();
    }
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: NB.electricPurple))
            : _post == null
                ? Center(child: Text('Post not found', style: NB.body()))
                : Column(children: [
                    _buildHeader(),
                    Expanded(
                      child: ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          _buildPostContent(),
                          _buildActions(),
                          _buildCommentsDivider(),
                          ..._comments.map((c) => _buildComment(c)),
                          if (_comments.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(32),
                              child: Center(
                                child: Text(
                                  'No replies yet. Start the thread!',
                                  style: NB.caption(size: 13),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    _buildInputArea(),
                  ]),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(children: [
          NBPressable(
            onTap: () => Navigator.pop(context),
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
          const SizedBox(width: 14),
          Text('post', style: NB.display(size: 24, color: NB.textPrimary)),
          const Spacer(),
          NBPressable(
            onTap: _showShareOptions,
            child: Container(
              width: 40,
              height: 40,
              decoration: NB.cardDecoration(
                bg: NB.card,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: Icon(Icons.share_outlined, size: 18, color: NB.textPrimary),
            ),
          ),
        ]),
      ),
      Container(height: 1.5, color: NB.borderBlack),
    ]);
  }

  Widget _buildPostContent() {
    final anonName = _post!.username ?? 'Anonymous';
    final initial = anonName.isNotEmpty ? anonName[0].toUpperCase() : 'A';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: NB.cardDecoration(
        bg: NB.card,
        borderWidth: 2.5,
        boxShadow: NB.shadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: NB.electricPurple,
              shape: BoxShape.circle,
              border: Border.all(color: NB.borderBlack, width: 2),
            ),
            alignment: Alignment.center,
            child: Text(initial, style: NB.heading(size: 18, color: Colors.white, weight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(anonName, style: NB.heading(size: 16, color: NB.textPrimary)),
              Text(_formatPostTime(_post!.timeOfPublish), style: NB.caption(size: 11)),
            ]),
          ),
        ]),
        if (_post!.title != null && _post!.title!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(_post!.title!, style: NB.heading(size: 19, color: NB.textPrimary)),
        ],
        if (_post!.textContent != null && _post!.textContent!.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(_post!.textContent!, style: NB.body(size: 15, color: NB.textPrimary)),
        ],
        if (_post!.contentList != null && _post!.contentList!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 2),
            ),
            child: ClipRRect(
              borderRadius: NB.radiusXs,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 380),
                color: NB.cardSecondary,
                child: CachedNetworkImage(
                  imageUrl: _post!.contentList!.first,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  placeholder: (context, url) => Container(
                    height: 200,
                    color: NB.cardSecondary,
                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: NB.electricPurple)),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 200,
                    color: NB.cardSecondary,
                    child: Icon(Icons.broken_image_outlined, color: NB.textHint),
                  ),
                ),
              ),
            ),
          ),
        ],
        if (_post!.tags != null && _post!.tags!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _post!.tags!.map((t) => NBChip(
              label: '#$t',
              bg: NB.acidYellow,
              textColor: NB.deepBlack,
              borderColor: NB.borderBlack,
            )).toList(),
          ),
        ],
      ]),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(children: [
        NBPressable(
          onTap: _toggleLike,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: NB.cardDecoration(
              bg: _isLiked ? NB.hotPink.withValues(alpha: 0.14) : NB.card,
              radius: NB.radiusPill,
              boxShadow: NB.shadowSm,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 18,
                color: _isLiked ? NB.hotPink : NB.textPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                '${_post?.noOfLikes ?? 0}',
                style: NB.label(size: 13, color: NB.textPrimary),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: NB.cardDecoration(
            bg: NB.card,
            radius: NB.radiusPill,
            boxShadow: NB.shadowSm,
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 16, color: NB.textPrimary),
            const SizedBox(width: 6),
            Text('${_comments.length}', style: NB.label(size: 13, color: NB.textPrimary)),
          ]),
        ),
        const Spacer(),
        NBPressable(
          onTap: _showShareOptions,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: NB.cardDecoration(
              bg: NB.card,
              radius: NB.radiusPill,
              boxShadow: NB.shadowSm,
            ),
            child: Icon(Icons.share_outlined, size: 16, color: NB.textPrimary),
          ),
        ),
      ]),
    );
  }

  Widget _buildCommentsDivider() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(children: [
        Text(
          'REPLIES (${_comments.length})',
          style: NB.heading(size: 13, color: NB.textPrimary).copyWith(letterSpacing: 1.5),
        ),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1.5, color: NB.borderBlack)),
      ]),
    );
  }

  Widget _buildComment(CommentModel comment) {
    final name = comment.authorName ?? 'Anonymous';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    void openCommenterProfile() {
      final uid = comment.userId;
      if (uid != null && uid.isNotEmpty) {
        context.push('/public-profile/$uid');
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: NBCard(
        padding: const EdgeInsets.all(12),
        shadow: NB.shadowSm,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openCommenterProfile,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: NB.mintGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(initial, style: NB.label(size: 13, color: NB.deepBlack)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: openCommenterProfile,
                    child: Text(
                      name,
                      style: NB.label(size: 13, color: NB.textPrimary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(_timeAgo(comment.dateTime), style: NB.caption(size: 11)),
                ]),
                const SizedBox(height: 4),
                Text(comment.text ?? '', style: NB.body(size: 14, color: NB.textPrimary)),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () => setState(() {
                    _replyingToCommentId = comment.commentId;
                    _replyingToUserName = comment.authorName;
                    _parentReplyId = null;
                  }),
                  child: Text('Reply →', style: NB.label(size: 12, color: NB.electricPurple)),
                ),
              ]),
            ),
          ]),
          _RepliesSection(
            commentId: comment.commentId!,
            db: _db,
            onReplyTap: (reply) {
              _replyController.clear();
              setState(() {
                _replyingToCommentId = comment.commentId;
                _replyingToUserName = reply.authorName;
                _parentReplyId = reply.replyId;
              });
            },
          ),
        ]),
      ),
    );
  }

  Widget _buildInputArea() {
    final isReplying = _replyingToCommentId != null;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (isReplying)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: NB.acidYellow,
            border: const Border(top: BorderSide(color: NB.borderBlack, width: 2)),
          ),
          child: Row(children: [
            Text('Replying to ', style: NB.caption(size: 12, color: NB.deepBlack)),
            Text(_replyingToUserName ?? '', style: NB.label(size: 12, color: NB.deepBlack)),
            const Spacer(),
            GestureDetector(
              onTap: () => setState(() {
                _replyingToCommentId = null;
                _replyingToUserName = null;
                _parentReplyId = null;
              }),
              child: const Icon(Icons.close, size: 16, color: NB.deepBlack),
            ),
          ]),
        ),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: NB.card,
          border: const Border(top: BorderSide(color: NB.borderBlack, width: 2.5)),
        ),
        child: Row(children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: NB.bg,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
              ),
              child: TextField(
                controller: isReplying ? _replyController : _commentController,
                style: NB.body(size: 14, color: NB.textPrimary),
                onSubmitted: (_) => isReplying ? _addReply(_replyingToCommentId!) : _addComment(),
                decoration: InputDecoration(
                  hintText: isReplying ? 'Write a reply...' : 'Add a reply...',
                  hintStyle: NB.body(size: 13, color: NB.textHint),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          NBPressable(
            onTap: () => isReplying ? _addReply(_replyingToCommentId!) : _addComment(),
            child: Container(
              width: 46,
              height: 46,
              decoration: NB.cardDecoration(
                bg: NB.electricPurple,
                radius: NB.radiusSm,
                boxShadow: NB.shadowSm,
              ),
              child: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
            ),
          ),
        ]),
      ),
    ]);
  }

  String _formatPostTime(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final trimmed = raw.trim();
    final epoch = int.tryParse(trimmed);
    if (epoch != null && epoch > 0) {
      return _timeAgo(epoch);
    }
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      return _timeAgo(parsed.millisecondsSinceEpoch);
    }
    return trimmed;
  }

  String _timeAgo(int? timestamp) {
    if (timestamp == null) return '';
    final diff = DateTime.now().millisecondsSinceEpoch - timestamp;
    final mins = diff ~/ 60000;
    if (mins < 1) return 'now';
    if (mins < 60) return '${mins}m';
    final hours = mins ~/ 60;
    if (hours < 24) return '${hours}h';
    return '${hours ~/ 24}d';
  }
}

/// Replies section for a comment — loads from Firebase, renders collapsible nested tree
class _RepliesSection extends StatefulWidget {
  final String commentId;
  final DatabaseService db;
  final void Function(ReplyModel reply) onReplyTap;

  const _RepliesSection({
    required this.commentId,
    required this.db,
    required this.onReplyTap,
  });

  @override
  State<_RepliesSection> createState() => _RepliesSectionState();
}

class _RepliesSectionState extends State<_RepliesSection> {
  final Set<String> _expandedIds = {};

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ReplyModel>>(
      stream: widget.db.watchReplies(widget.commentId),
      builder: (context, snapshot) {
        final replies = snapshot.data ?? [];
        if (replies.isEmpty) return const SizedBox.shrink();

        final byId = {for (final r in replies) r.replyId: r};
        final childrenOf = <String?, List<ReplyModel>>{};
        for (final r in replies) {
          (childrenOf[r.parentReplyId] ??= []).add(r);
        }
        for (final list in childrenOf.values) {
          list.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
        }

        final roots = <ReplyModel>[];
        for (final r in (childrenOf[null] ?? [])) {
          roots.add(r);
        }
        for (final entry in childrenOf.entries) {
          if (entry.key != null && byId[entry.key] == null) {
            roots.addAll(entry.value);
          }
        }

        return Padding(
          padding: const EdgeInsets.only(left: 42, top: 8),
          child: Column(
            children: _renderNodes(roots, childrenOf, 0),
          ),
        );
      },
    );
  }

  List<Widget> _renderNodes(
    List<ReplyModel> nodes,
    Map<String?, List<ReplyModel>> childrenOf,
    int depth,
  ) {
    final widgets = <Widget>[];
    for (final r in nodes) {
      widgets.add(_buildReplyItem(r, depth, childrenOf));
      final childList = childrenOf[r.replyId] ?? [];
      if (childList.isNotEmpty && _expandedIds.contains(r.replyId)) {
        widgets.addAll(_renderNodes(childList, childrenOf, depth + 1));
      }
    }
    return widgets;
  }

  Widget _buildReplyItem(
    ReplyModel r,
    int depth,
    Map<String?, List<ReplyModel>> childrenOf,
  ) {
    final leftPad = depth.clamp(0, 4) * 20.0;
    final hasChildren = (childrenOf[r.replyId] ?? []).isNotEmpty;
    final isExpanded = _expandedIds.contains(r.replyId ?? '');
    final childCount = childrenOf[r.replyId]?.length ?? 0;

    void openReplierProfile() {
      final uid = r.userId;
      if (uid != null && uid.isNotEmpty) {
        context.push('/public-profile/$uid');
      }
    }

    void triggerReply() {
      if (r.replyId != null && r.replyId!.isNotEmpty) {
        setState(() => _expandedIds.add(r.replyId!));
      }
      widget.onReplyTap(r);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: leftPad, bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: openReplierProfile,
              child: CustomAvatar(
                imageUrl: r.authorProfilePic,
                fallbackStr: r.authorName ?? 'A',
                radius: 12,
                fontSize: 10,
                solidColor: AppColors.isDarkMode
                    ? const Color(0xFF455182)
                    : const Color(0xFF7C8ABF),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: openReplierProfile,
                    child: Text(
                      r.authorName ?? 'Anonymous',
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _T.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.text ?? '',
                    style: GoogleFonts.dmSans(fontSize: 13, color: _T.textBody),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: triggerReply,
                        child: Text(
                          'Reply →',
                          style: NB.label(size: 11.5, color: NB.electricPurple),
                        ),
                      ),
                      if (hasChildren) ...[
                        const SizedBox(width: 14),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() {
                            if (isExpanded) {
                              _expandedIds.remove(r.replyId ?? '');
                            } else {
                              _expandedIds.add(r.replyId ?? '');
                            }
                          }),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isExpanded ? Icons.expand_less : Icons.expand_more,
                                size: 15,
                                color: _T.purple,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                isExpanded
                                    ? 'Hide replies'
                                    : 'Show $childCount ${childCount == 1 ? 'reply' : 'replies'}',
                                style: GoogleFonts.dmSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: _T.purple,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ]),
        ),
      ],
    );
  }
}
