import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../services/database_service.dart';
import '../../models/post_model.dart';
import '../../theme/nb_design_system.dart';
import '../home/post_card.dart';

class MyPostsScreen extends StatefulWidget {
  const MyPostsScreen({super.key});
  @override
  State<MyPostsScreen> createState() => _MyPostsScreenState();
}

class _MyPostsScreenState extends State<MyPostsScreen> {
  final DatabaseService _db = DatabaseService();
  List<PostModel> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMyPosts();
  }

  Future<void> _loadMyPosts() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final posts = await _db.fetchUserPosts(uid);
      if (mounted) {
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Neo-Brutalist Bottom sheet with Edit & Delete ──
  void _showPostOptions(PostModel post) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                // Header badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const NBTiltPill(
                      label: 'POST ACTIONS',
                      bg: NB.acidLime,
                      textColor: NB.deepBlack,
                      angleRadians: -0.015,
                    ),
                    Text(
                      '02 OPTIONS',
                      style: NB.mono(
                        size: 10,
                        color: NB.textSecondary,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Edit option
                _optionTile(
                  icon: Icons.edit_rounded,
                  label: 'EDIT POST',
                  subtitle: 'Modify your post content',
                  badgeColor: NB.electricPurple,
                  iconColor: Colors.white,
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditDialog(post);
                  },
                ),
                const SizedBox(height: 12),
                // Delete option
                _optionTile(
                  icon: Icons.delete_outline_rounded,
                  label: 'DELETE POST',
                  subtitle: 'Permanently remove this post',
                  badgeColor: NB.hotPink,
                  iconColor: Colors.white,
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDelete(post);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionTile({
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

  // ── Edit dialog ──
  void _showEditDialog(PostModel post) {
    if (post.postId == null) return;
    final ctrl = TextEditingController(text: post.textContent ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NB.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: NB.radiusMd,
          side: const BorderSide(color: NB.borderBlack, width: 2.5),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: NB.electricPurple,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: const Icon(Icons.edit_rounded, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(
              'EDIT POST',
              style: NB.heading(size: 16, color: NB.textPrimary),
            ),
          ],
        ),
        content: Container(
          decoration: BoxDecoration(
            color: NB.surfaceContainer,
            borderRadius: NB.radiusSm,
            border: Border.all(color: NB.borderBlack, width: 2),
          ),
          child: TextField(
            controller: ctrl,
            style: NB.body(size: 14, color: NB.textPrimary),
            maxLines: 5,
            decoration: InputDecoration(
              hintText: 'What\'s on your mind?...',
              hintStyle: NB.body(size: 14, color: NB.textHint),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
        ),
        actions: [
          NBPressable(
            onTap: () => Navigator.pop(ctx),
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
              final newText = ctrl.text.trim();
              if (newText.isEmpty) return;
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              await _db.updatePost(post.postId!, newText);
              _loadMyPosts();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: NB.acidLime,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: Text(
                'SAVE',
                style: NB.mono(size: 12, color: NB.deepBlack, weight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Delete confirmation ──
  void _confirmDelete(PostModel post) {
    if (post.postId == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NB.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: NB.radiusMd,
          side: const BorderSide(color: NB.borderBlack, width: 2.5),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: NB.hotPink,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 1.5),
              ),
              child: const Icon(Icons.delete_outline_rounded, size: 16, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Text(
              'DELETE POST?',
              style: NB.heading(size: 16, color: NB.textPrimary),
            ),
          ],
        ),
        content: Text(
          'This action cannot be undone. Your post and all associated activity will be permanently erased.',
          style: NB.body(size: 14, color: NB.textSecondary),
        ),
        actions: [
          NBPressable(
            onTap: () => Navigator.pop(ctx),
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
              Navigator.pop(ctx);
              setState(() => _isLoading = true);
              await _db.deletePost(post.postId!);
              _loadMyPosts();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      appBar: AppBar(
        backgroundColor: NB.surfaceCard,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        shape: const Border(
          bottom: BorderSide(color: NB.borderBlack, width: 2),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: NB.textPrimary,
            size: 18,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'MY POSTS',
          style: NB.heading(size: 16, color: NB.textPrimary),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: NB.acidLime,
                strokeWidth: 2.5,
              ),
            )
          : _posts.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadMyPosts,
                  color: NB.acidLime,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                    itemCount: _posts.length,
                    itemBuilder: (context, index) {
                      final post = _posts[index];
                      return PostCard(
                        post: post,
                        onMoreTap: () => _showPostOptions(post),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: NB.surfaceCard,
            borderRadius: NB.radiusMd,
            border: Border.all(color: NB.borderBlack, width: 2),
            boxShadow: NB.shadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.borderBlack, width: 2),
                  boxShadow: const [
                    BoxShadow(
                      color: NB.borderBlack,
                      offset: Offset(2, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.edit_note_rounded,
                  size: 32,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'NO POSTS YET',
                style: NB.heading(size: 18, color: NB.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Share your underground thoughts anonymously.',
                textAlign: TextAlign.center,
                style: NB.body(size: 13, color: NB.textSecondary),
              ),
              const SizedBox(height: 20),
              NBButton(
                label: 'START A POST',
                onTap: () => context.push('/add-post'),
                bg: NB.acidLime,
                textColor: NB.deepBlack,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
