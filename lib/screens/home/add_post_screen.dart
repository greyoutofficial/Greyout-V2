import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/nb_design_system.dart';
import 'dart:typed_data';

/// Mirrors: AddPostFragment.java / AddPostActivity
class AddPostScreen extends StatefulWidget {
  const AddPostScreen({super.key});

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  final _textController = TextEditingController();
  final _db = DatabaseService();
  final _cloudinary = CloudinaryService();
  final _picker = ImagePicker();
  final List<XFile> _images = [];
  final List<Uint8List> _imageBytesList = [];
  bool _isPosting = false;

  UserModel? _currentUser;
  final List<String> _selectedTags = [];
  final List<String> _commonTags = [
    'General',
    'Confession',
    'Question',
    'Help',
    'Discussion',
    'Event',
    'Alert'
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final user = await _db.fetchUser(uid);
      if (mounted) {
        setState(() => _currentUser = user);
      }
    }
  }

  Future<void> _pickImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _images.add(image);
        _imageBytesList.add(bytes);
      });
    }
  }

  Future<void> _submitPost() async {
    final text = _textController.text.trim();
    if (text.isEmpty && _images.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Write something or add an image')),
      );
      return;
    }

    setState(() => _isPosting = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final banStatus = await _db.checkBanStatus(uid);
        if (banStatus.isBanned) {
          if (mounted) {
            _showBanDialog(context, banStatus.formattedMessage);
          }
          return;
        }
      }

      // Upload images if any
      final imageUrls = <String>[];
      for (final img in _images) {
        final url = await _cloudinary.uploadImage(img);
        if (url != null) imageUrls.add(url);
      }

      final post = PostModel(
        senderId: uid,
        textContent: text.isNotEmpty ? text : null,
        contentList: imageUrls.isNotEmpty ? imageUrls : null,
        timeOfPublish: DateTime.now().toIso8601String(),
        username: _currentUser?.anonymousName ?? 'Anonymous',
        authorProfilePic: _currentUser?.profileImage,
        noOfLikes: 0,
        tags: _selectedTags.isNotEmpty ? _selectedTags : null,
      );

      await _db.createPost(post);
      if (uid != null) {
        await _db.incrementUserXP(uid, 50); // +50 XP for creating a post
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post published!')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
    });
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
              'Banned users are restricted from publishing posts, replying, or connecting with peers.',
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

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anonName = _currentUser?.anonymousName ?? 'Anonymous';
    final initial = anonName.isNotEmpty ? anonName[0].toUpperCase() : 'A';

    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Custom Neo-Brutalist Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  NBPressable(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: NB.cardDecoration(
                        bg: NB.card,
                        radius: NB.radiusSm,
                        boxShadow: NB.shadowSm,
                      ),
                      child: Icon(Icons.close_rounded, color: NB.textPrimary, size: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text('new post', style: NB.display(size: 24, color: NB.textPrimary)),
                  const Spacer(),
                  NBButton(
                    label: 'Post →',
                    bg: NB.electricPurple,
                    textColor: Colors.white,
                    height: 40,
                    width: 96,
                    shadow: NB.shadowSm,
                    isLoading: _isPosting,
                    onTap: _isPosting ? null : _submitPost,
                  ),
                ],
              ),
            ),
            Container(height: 1.5, color: NB.borderBlack),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Posting as preview
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: NB.acidYellow,
                            shape: BoxShape.circle,
                            border: Border.all(color: NB.borderBlack, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: NB.heading(size: 16, color: NB.deepBlack, weight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Posting as $anonName',
                              style: NB.label(size: 14, color: NB.textPrimary),
                            ),
                            Text(
                              '100% Anonymous Identity',
                              style: NB.caption(size: 11, color: NB.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Brutalist Text Input Container
                    NBCard(
                      padding: const EdgeInsets.all(14),
                      shadow: NB.shadowSm,
                      child: TextField(
                        controller: _textController,
                        maxLines: 7,
                        minLines: 5,
                        style: NB.body(size: 15, color: NB.textPrimary),
                        decoration: InputDecoration(
                          hintText: "What's on your mind? Confession, rant, thought...",
                          hintStyle: NB.body(size: 15, color: NB.textHint),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Add Image Action or Image Preview
                    if (_images.isEmpty)
                      NBPressable(
                        onTap: _pickImage,
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          decoration: BoxDecoration(
                            color: NB.cardSecondary,
                            borderRadius: NB.radiusMd,
                            border: Border.all(color: NB.borderBlack, width: 2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add_photo_alternate_rounded, color: NB.electricPurple, size: 22),
                              const SizedBox(width: 8),
                              Text(
                                'Add Image (optional)',
                                style: NB.label(size: 14, color: NB.textPrimary),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: 160,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _images.length,
                              itemBuilder: (context, index) {
                                return Stack(
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(right: 12),
                                      width: 150,
                                      decoration: BoxDecoration(
                                        borderRadius: NB.radiusMd,
                                        border: Border.all(color: NB.borderBlack, width: 2.5),
                                        boxShadow: NB.shadowSm,
                                        image: DecorationImage(
                                          image: MemoryImage(_imageBytesList[index]),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 18,
                                      child: GestureDetector(
                                        onTap: () => setState(() {
                                          _images.removeAt(index);
                                          if (index < _imageBytesList.length) {
                                            _imageBytesList.removeAt(index);
                                          }
                                        }),
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: NB.deepBlack,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 1.5),
                                          ),
                                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: _pickImage,
                            icon: const Icon(Icons.add_photo_alternate_outlined, size: 18, color: NB.electricPurple),
                            label: Text('Add Another Image', style: NB.label(size: 13, color: NB.electricPurple)),
                          ),
                        ],
                      ),

                    const SizedBox(height: 22),

                    Text(
                      'CHOOSE TAGS',
                      style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w800)
                          .copyWith(letterSpacing: 1.5),
                    ),
                    const SizedBox(height: 10),

                    // Common tags as Neo-Brutalist NBChips
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _commonTags.map((tag) {
                        final isSelected = _selectedTags.contains(tag);
                        return NBChip(
                          label: tag,
                          bg: isSelected ? NB.acidYellow : NB.card,
                          textColor: isSelected ? NB.deepBlack : NB.textSecondary,
                          borderColor: isSelected ? NB.borderBlack : NB.borderSubtle,
                          selected: isSelected,
                          onTap: () => _toggleTag(tag),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
