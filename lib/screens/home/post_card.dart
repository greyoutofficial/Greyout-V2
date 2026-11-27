import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/post_model.dart';
import '../../models/report_model.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../services/like_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';

/// Redesigned post card with like toggle and share functionality
class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback? onLike;
  final VoidCallback? onMoreTap;
  final VoidCallback? onDeleted;
  final String? viewerCollege;
  final Map<String, UserModel>? authorMap;
  final bool isHighlighted;

  const PostCard({
    super.key, 
    required this.post, 
    this.onLike, 
    this.onMoreTap,
    this.onDeleted,
    this.viewerCollege,
    this.authorMap,
    this.isHighlighted = false,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  final DatabaseService _db = DatabaseService();
  bool _isLiked = false;
  late int _likeCount;
  bool _isToggling = false;
  int _commentCount = 0;
  bool _loadingCommentCount = true;
  UserModel? _author;

  PostModel get post => widget.post;

  @override
  void initState() {
    super.initState();
    _initLikes();
    _loadAuthor();
    _loadCommentCount();
    LikeService().addListener(_syncFromCache);
  }

  @override
  void dispose() {
    LikeService().removeListener(_syncFromCache);
    super.dispose();
  }

  void _initLikes() {
    if (post.postId == null) return;
    // 1. Check local cache first — instant, no Firebase call
    final cachedLiked = LikeService().isLiked(post.postId!);
    final cachedCount = LikeService().getCount(post.postId!);
    _isLiked = cachedLiked;
    _likeCount = cachedCount > 0 ? cachedCount : post.noOfLikes;
  }

  Future<void> _loadAuthor() async {
    if (post.senderId == null) return;
    if (widget.authorMap != null && widget.authorMap!.containsKey(post.senderId)) {
      if (mounted) setState(() => _author = widget.authorMap![post.senderId]);
      return;
    }
    final author = await _db.fetchUser(post.senderId!);
    if (mounted) setState(() => _author = author);
  }

  Future<void> _loadCommentCount() async {
    if (post.postId == null) return;
    final count = await _db.fetchCommentCount(post.postId!);
    if (mounted) setState(() { _commentCount = count; _loadingCommentCount = false; });
  }

  void _syncFromCache() {
    if (_isToggling || post.postId == null) return;
    final cachedLiked = LikeService().isLiked(post.postId!);
    final cachedCount = LikeService().getCount(post.postId!);
    if (cachedLiked != _isLiked || (cachedCount > 0 && cachedCount != _likeCount)) {
      _isLiked = cachedLiked;
      if (cachedCount > 0) _likeCount = cachedCount;
      if (mounted) setState(() {});
    }
  }

  Future<void> _handleLike() async {
    if (post.postId == null || _isToggling) return; // ← guard: no concurrent toggles

    _isToggling = true;

    // 2. Check local cache for current state
    final alreadyLiked = LikeService().isLiked(post.postId!);

    // 3. Optimistic UI
    setState(() {
      _isLiked = !alreadyLiked;
      _likeCount += _isLiked ? 1 : -1;
      if (_likeCount < 0) _likeCount = 0;
    });

    // 4. Toggle in Firebase — the server returns the authoritative state + count
    final result = await LikeService().toggle(post.postId!);

    _isToggling = false;

    if (!mounted) return;

    // 5. Update from Firebase result (count is authoritative)
    _likeCount = result.count;
    _isLiked = result.isLiked;
    setState(() {});
  }

  void _showShareOptions() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isAuthor = post.senderId != null && post.senderId == currentUserId;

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
              // Drag handle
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
              // Copy as Text
              _shareOption(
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
              // Share directly
              _shareOption(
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
                // Delete Post (Author only)
                _shareOption(
                  icon: Icons.delete_outline_rounded,
                  label: 'DELETE POST',
                  subtitle: 'Permanently remove this post from feed',
                  badgeColor: NB.hotPink,
                  iconColor: Colors.white,
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _confirmDeletePost();
                  },
                ),
              ] else ...[
                const SizedBox(height: 12),
                // Report Post
                _shareOption(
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
                if (post.postId != null) {
                  await _db.deletePost(post.postId!);
                }
                widget.onDeleted?.call();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Post deleted', style: NB.mono(size: 12, color: Colors.white)),
                      backgroundColor: NB.deepBlack,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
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

  void _showReportDialog() {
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
      builder: (context) => StatefulBuilder(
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
                // Custom reason text field when "Other" is selected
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
                if (currentUser != null && post.postId != null) {
                  final reasonText = selectedReason == 'Other'
                      ? (customReasonCtrl.text.trim().isNotEmpty
                          ? customReasonCtrl.text.trim()
                          : 'Other (no details)')
                      : selectedReason;

                  final report = ReportModel(
                    postId: post.postId,
                    reportedBy: currentUser.uid,
                    reported: post.senderId,
                    text: reasonText,
                    postTitle: post.title,
                    postAuthorName: post.username,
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
                  } catch (_) {}
                }
                customReasonCtrl.dispose();
              },
              child: Text('Submit Report', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shareOption({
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
    final buffer = StringBuffer();
    if (post.username != null) buffer.writeln('— ${post.username}');
    if (post.title != null && post.title!.isNotEmpty) {
      buffer.writeln('\n${post.title}');
    }
    if (post.textContent != null && post.textContent!.isNotEmpty) {
      buffer.writeln('\n${post.textContent}');
    }
    if (post.tags != null && post.tags!.isNotEmpty) {
      buffer.writeln('\n${post.tags!.map((t) => '#$t').join(' ')}');
    }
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
    final buffer = StringBuffer();
    if (post.title != null && post.title!.trim().isNotEmpty) {
      buffer.writeln(post.title!.trim());
      buffer.writeln();
    }
    if (post.textContent != null && post.textContent!.trim().isNotEmpty) {
      buffer.writeln(post.textContent!.trim());
      buffer.writeln();
    }
    if (post.tags != null && post.tags!.isNotEmpty) {
      buffer.writeln(post.tags!.map((t) => t.startsWith('#') ? t : '#$t').join(' '));
      buffer.writeln();
    }
    final author = post.username ?? 'Anonymous';
    buffer.writeln('— Posted by @$author on Greyout');
    buffer.write('👀 Check it out on Greyout: https://greyout.app');

    final textToShare = buffer.toString().trim();

    try {
      // If post has an image, download or get cached image so chat apps like WhatsApp
      // render the full image preview with text caption directly in the chat bubble!
      if (post.contentList != null && post.contentList!.isNotEmpty) {
        final imageUrl = post.contentList!.first;
        final file = await DefaultCacheManager().getSingleFile(imageUrl);
        if (await file.exists()) {
          await Share.shareXFiles(
            [XFile(file.path)],
            text: textToShare,
            subject: post.title ?? 'Greyout Post',
          );
          return;
        }
      }

      // Native share text dialog (WhatsApp, Telegram, etc.)
      await Share.share(
        textToShare,
        subject: post.title ?? 'Greyout Post',
      );
    } catch (e) {
      debugPrint('[PostCard] Native share failed, fallback to clipboard: $e');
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

  static const List<Color> _avatarColors = [
    NB.electricPurple,
    NB.hotPink,
    NB.acidYellow,
    NB.cobaltBlue,
    NB.mintGreen,
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
  ];

  Color get _avatarSolidColor {
    final hash = (post.senderId ?? post.username ?? post.postId ?? '').hashCode.abs();
    return _avatarColors[hash % _avatarColors.length];
  }

  (Color bg, Color fg) _tagStyle(String tag, bool isCollege) {
    if (isCollege) return (NB.acidYellow, NB.deepBlack);
    switch (tag.toLowerCase()) {
      case 'confession':
        return (NB.hotPink, NB.deepBlack);
      case 'general':
        return (NB.electricPurple, Colors.white);
      case 'question':
        return (NB.cobaltBlue, Colors.white);
      case 'help':
        return (NB.mintGreen, NB.deepBlack);
      case 'event':
        return (NB.acidYellow, NB.deepBlack);
      case 'alert':
        return (AppColors.error, Colors.white);
      case 'discussion':
        return (const Color(0xFF06B6D4), NB.deepBlack);
      default:
        return (NB.cardSecondary, NB.textPrimary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarBg = _avatarSolidColor;
    final avatarFg = (avatarBg == NB.acidYellow || avatarBg == NB.acidLime)
        ? NB.deepBlack
        : Colors.white;
    final initial =
        ((post.username?.isNotEmpty == true ? post.username! : 'A')[0])
            .toUpperCase();
    final isHot = widget.isHighlighted ||
        (post.tags?.any((t) => t.toLowerCase() == 'confession') ?? false);
    final firstTag =
        (post.tags != null && post.tags!.isNotEmpty) ? post.tags!.first.toUpperCase() : 'CAMPUS';
    final timeStr = post.timeOfPublish != null
        ? _formatTime(post.timeOfPublish!).toUpperCase()
        : 'LIVE';
    final stickerBg = isHot ? NB.hotPinkContainer : NB.acidLime;
    final stickerFg = isHot ? Colors.white : NB.deepBlack;
    final borderColor = isHot ? NB.hotPinkContainer : NB.borderBlack;
    final cardShadow = isHot
        ? const [
            BoxShadow(
              color: NB.hotPinkContainer,
              offset: Offset(4, 4),
              blurRadius: 0,
            ),
          ]
        : NB.shadow;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: NB.cardDecoration(
        bg: NB.card,
        borderColor: borderColor,
        borderWidth: 2.5,
        radius: NB.radiusMd,
        boxShadow: cardShadow,
      ),
      child: InkWell(
        onTap: () {
          if (post.postId != null) context.push('/post/${post.postId}');
        },
        borderRadius: NB.radiusMd,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Sticker Badge + More Action ──
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: stickerBg,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.borderBlack, width: 1.5),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isHot
                                ? Icons.local_fire_department_rounded
                                : Icons.bolt_rounded,
                            size: 12,
                            color: stickerFg,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${firstTag.toUpperCase()} • $timeStr',
                              style: NB.mono(
                                size: 10,
                                color: stickerFg,
                                weight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  NBPressable(
                    onTap: widget.onMoreTap ?? _showShareOptions,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: NB.surfaceContainer,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.outlineVariant, width: 1.5),
                      ),
                      child: Icon(
                        Icons.more_vert_rounded,
                        size: 16,
                        color: NB.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // ── Author Identity Row ──
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (post.senderId != null) {
                        context.push('/public-profile/${post.senderId}');
                      }
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: avatarBg,
                        shape: BoxShape.circle,
                        border: Border.all(color: NB.borderBlack, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: NB.title(size: 13, color: avatarFg),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (post.senderId != null) {
                          context.push('/public-profile/${post.senderId}');
                        }
                      },
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: post.username ?? 'Anonymous',
                              style: NB.label(
                                size: 13,
                                color: isHot
                                    ? NB.accentPurpleInk
                                    : NB.accentLimeInk,
                              ),
                            ),
                            if (_author?.behaviourRating?.isEstablished == true)
                              TextSpan(
                                text:
                                    '  •  ★ ${_author!.behaviourRating!.displayScore}',
                                style: NB.mono(size: 10, color: NB.textHint),
                              )
                            else if (_author?.collegeName != null)
                              TextSpan(
                                text: '  •  ${_author!.collegeName}',
                                style: NB.mono(size: 10, color: NB.textHint),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              // ── Quote / Text Content ──
              if (post.textContent != null && post.textContent!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    post.textContent!,
                    style: NB.body(
                      size: 15.5,
                      color: NB.textPrimary,
                      weight: FontWeight.w500,
                    ),
                    maxLines: 6,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              // ── Image Content with Geotag / Tag Strip Overlay ──
              if (post.contentList != null && post.contentList!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: ClipRRect(
                    borderRadius: NB.radiusSm,
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: NB.borderBlack, width: 2),
                            borderRadius: NB.radiusSm,
                          ),
                          child: CachedNetworkImage(
                            imageUrl: post.contentList!.first,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            memCacheWidth: 500,
                            placeholder: (context, url) => Container(
                              height: 220,
                              color: NB.cardSecondary,
                            ),
                            errorWidget: (context, url, error) => Container(
                              height: 220,
                              color: NB.cardSecondary,
                              child: Icon(Icons.broken_image_outlined,
                                  color: NB.textHint),
                            ),
                          ),
                        ),
                        if (post.tags != null && post.tags!.isNotEmpty)
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: NB.surfaceLowest.withValues(alpha: 0.88),
                                borderRadius: NB.radiusXs,
                                border: Border.all(
                                    color: NB.outlineVariant, width: 1),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.location_on_outlined,
                                      size: 13, color: NB.hotPinkTint),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      post.tags!.join(' • '),
                                      style: NB.mono(
                                          size: 10, color: NB.textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

              // ── Extra Tags if > 1 and no image overlay ──
              if ((post.contentList == null || post.contentList!.isEmpty) &&
                  post.tags != null &&
                  post.tags!.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: post.tags!.skip(1).map((tag) {
                      final isCollege = tag == widget.viewerCollege;
                      final style = _tagStyle(tag, isCollege);
                      return NBChip(
                        label: tag.toUpperCase(),
                        bg: style.$1,
                        textColor: style.$2,
                        borderColor: NB.borderBlack,
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 14),

              // ── Reactions Row ──
              Row(
                children: [
                  _reactionPill(
                    icon: _isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    iconColor: _isLiked ? NB.hotPink : NB.textPrimary,
                    bg: _isLiked
                        ? NB.hotPinkContainer.withValues(alpha: 0.25)
                        : NB.surfaceContainer,
                    borderColor: _isLiked ? NB.hotPink : NB.outlineVariant,
                    text: _likeCount.toString(),
                    onTap: _handleLike,
                  ),
                  const SizedBox(width: 8),
                  _reactionPill(
                    icon: Icons.chat_bubble_outline_rounded,
                    iconColor: NB.textPrimary,
                    bg: NB.surfaceContainer,
                    borderColor: NB.outlineVariant,
                    text: _loadingCommentCount ? '-' : _commentCount.toString(),
                    onTap: () => context.push('/post/${post.postId}'),
                  ),
                  const Spacer(),
                  NBPressable(
                    onTap: widget.onMoreTap ?? _showShareOptions,
                    child: Container(
                      width: 36,
                      height: 34,
                      decoration: BoxDecoration(
                        color: NB.electricPurple,
                        borderRadius: NB.radiusSm,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      child: const Icon(
                        Icons.share_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reactionPill({
    required IconData icon,
    required Color iconColor,
    required Color bg,
    Color? borderColor,
    required String text,
    VoidCallback? onTap,
  }) {
    return NBPressable(
      onTap: onTap,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: NB.radiusSm,
          border: Border.all(color: borderColor ?? NB.outlineVariant, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 6),
            Text(
              text,
              style: NB.mono(size: 11, color: NB.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(String timeStr) {
    try {
      DateTime? time = DateTime.tryParse(timeStr);
      // Handle numeric timestamp strings (millis since epoch)
      if (time == null) {
        final millis = int.tryParse(timeStr);
        if (millis != null) {
          time = DateTime.fromMillisecondsSinceEpoch(millis);
        }
      }
      if (time == null) return timeStr;
      final diff = DateTime.now().difference(time);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (e) {
      return timeStr;
    }
  }
}
