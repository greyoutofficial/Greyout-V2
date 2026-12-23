import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/message_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/nb_design_system.dart';
import '../../utils/sound_utils.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Design tokens
// ─────────────────────────────────────────────────────────────────────────────

class _B {
  _B._();
  static Color get textBody => NB.textPrimary;
  static Color get textMeta => NB.textSecondary;
  static const avatarColors = [
    NB.electricPurple,
    NB.hotPink,
    NB.mintGreen,
    NB.cobaltBlue,
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
  ];
}

bool _isAudioAsset(String path) {
  final lower = path.toLowerCase();
  return SoundUtils.isAudioPath(path) ||
      lower.contains('/sounds/') ||
      lower.contains('/video/upload/') ||
      SoundUtils.dynamicSounds.any((s) => s['path'] == path);
}

bool _isNetworkImageOrGif(String? str) {
  if (str == null || !str.startsWith('http')) return false;
  if (_isAudioAsset(str)) return false;
  final lower = str.toLowerCase();
  return lower.contains('.gif') ||
      lower.contains('giphy.com') ||
      lower.contains('tenor.com') ||
      lower.contains('cloudinary.com') ||
      lower.contains('.png') ||
      lower.contains('.jpg') ||
      lower.contains('.jpeg') ||
      lower.contains('.webp');
}

Widget _buildChatImageOrGif(String url) {
  final lower = url.toLowerCase();
  final isGifOrAnim = lower.contains('.gif') ||
      lower.contains('giphy.com') ||
      lower.contains('tenor.com') ||
      lower.contains('.webp') ||
      kIsWeb;

  if (isGifOrAnim) {
    return Image.network(
      url,
      width: 220,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          width: 220,
          height: 140,
          color: NB.surfaceHigh,
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: NB.mintGreen,
              ),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => const Padding(
        padding: EdgeInsets.all(8.0),
        child: Text('GIF not found ⚠️', style: TextStyle(fontSize: 12)),
      ),
    );
  }

  return CachedNetworkImage(
    imageUrl: url,
    width: 220,
    fit: BoxFit.contain,
    placeholder: (context, url) => Container(
      width: 220,
      height: 140,
      color: NB.surfaceHigh,
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: NB.mintGreen,
          ),
        ),
      ),
    ),
    errorWidget: (context, url, error) => const Padding(
      padding: EdgeInsets.all(8.0),
      child: Text('Image not found ⚠️', style: TextStyle(fontSize: 12)),
    ),
  );
}

/// Redesigned chat bubble with avatar, username, and timestamp
class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMine;
  final String? username;
  final int colorIndex;
  final VoidCallback? onDelete;
  final VoidCallback? onLongPress;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMine,
    this.username,
    this.colorIndex = 0,
    this.onDelete,
    this.onLongPress,
  });

  String get _initials {
    final raw = (username ?? '').trim().replaceFirst(RegExp(r'^@+'), '');
    if (raw.isEmpty) return 'AN';
    final parts = raw
        .split(RegExp(r'[^a-zA-Z0-9]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (parts.isNotEmpty) {
      final word = parts[0];
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return raw.substring(0, raw.length >= 2 ? 2 : 1).toUpperCase();
  }

  Widget _buildReplyQuote() {
    if (message.replyToSender == null || message.replyToContent == null) {
      return const SizedBox.shrink();
    }

    final replyText = message.replyToContent!;
    final isAsset = replyText.startsWith('assets/');
    final isRemoteImage = replyText.startsWith('http');

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: AppColors.isDarkMode ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: AppColors.isDarkMode ? const Color(0xFF4CAF50) : const Color(0xFF2F855A),
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message.replyToSender!,
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.isDarkMode ? const Color(0xFF4CAF50) : const Color(0xFF2F855A),
            ),
          ),
          const SizedBox(height: 2),
          if (isAsset && !_isAudioAsset(replyText))
            SizedBox(
              height: 40,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.asset(replyText, width: 40, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            )
          else if (isAsset && _isAudioAsset(replyText))
            Text('🎵 Audio', style: GoogleFonts.dmSans(fontSize: 12, color: _B.textMeta))
          else if (!isRemoteImage)
            Text(replyText, style: GoogleFonts.dmSans(fontSize: 12, color: _B.textMeta), maxLines: 2, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatarColor = _B.avatarColors[colorIndex % _B.avatarColors.length];

    if (isMine) {
      // ── MY MESSAGE: green-tinted, right-aligned (WhatsApp style) ──
      return GestureDetector(
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.only(left: 60, right: 16, top: 3, bottom: 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 4, bottom: 3),
                child: Text(
                  'You',
                  style: GoogleFonts.dmSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.isDarkMode ? const Color(0xFF4CAF50) : const Color(0xFF2F855A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: NB.electricPurple,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(4),
                    bottomLeft: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                  border: Border.all(color: NB.borderBlack, width: 1.8),
                  boxShadow: NB.shadowSm,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    _buildReplyQuote(),
                    if (message.messageString != null &&
                        _isAudioAsset(message.messageString!))
                      _AudioBubble(assetPath: message.messageString!)
                    else if (message.messageString?.startsWith('assets/') == true)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            message.messageString!,
                            width: 220,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Text('Image not found ⚠️'),
                          ),
                        ),
                      )
                    else if (_isNetworkImageOrGif(message.messageString))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _buildChatImageOrGif(message.messageString!),
                        ),
                      )
                    else if (message.messageString?.startsWith('[POST_SHARE]') == true)
                      _PostShareBubble(rawPayload: message.messageString!, isMine: true)
                    else
                      Text(
                        message.messageString ?? '',
                        style: NB.body(size: 15, color: Colors.white, weight: FontWeight.w500),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Text(
                        _formatTime(message.time),
                        style: NB.caption(
                          size: 10,
                          color: Colors.white.withValues(alpha: 0.78),
                          weight: FontWeight.w600,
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

    // ── OTHER'S MESSAGE: left-aligned with avatar ──
    return GestureDetector(
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 60, top: 3, bottom: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Avatar
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: avatarColor,
                border: Border.all(color: NB.borderBlack, width: 1.8),
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: NB.label(size: 13, color: Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (username != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3, left: 4),
                      child: Text(
                        username!,
                        style: NB.caption(
                          size: 11,
                          color: avatarColor,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: NB.card,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(4),
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                      border: Border.all(color: NB.borderBlack, width: 1.8),
                      boxShadow: NB.shadowSm,
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        _buildReplyQuote(),
                        if (message.messageString != null &&
                            _isAudioAsset(message.messageString!))
                          _AudioBubble(assetPath: message.messageString!)
                        else if (message.messageString?.startsWith('assets/') == true)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.asset(
                                message.messageString!,
                                width: 220,
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Text('Image not found ⚠️'),
                              ),
                            ),
                          )
                        else if (_isNetworkImageOrGif(message.messageString))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: _buildChatImageOrGif(message.messageString!),
                            ),
                          )
                        else if (message.messageString?.startsWith('[POST_SHARE]') == true)
                          _PostShareBubble(rawPayload: message.messageString!, isMine: false)
                        else
                          Text(
                            message.messageString ?? '',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: _B.textBody,
                              height: 1.4,
                            ),
                          ),
                        Padding(
                          padding: const EdgeInsets.only(left: 8, top: 4),
                          child: Text(
                            _formatTime(message.time),
                            style: GoogleFonts.dmSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: _B.textMeta,
                            ),
                          ),
                        ),
                      ],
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

  String _formatTime(int? timestamp) {
    if (timestamp == null) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:${dt.minute.toString().padLeft(2, '0')} $amPm';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Audio Bubble Widget
// ─────────────────────────────────────────────────────────────────────────────

class _AudioBubble extends StatefulWidget {
  final String assetPath;
  const _AudioBubble({required this.assetPath});

  @override
  State<_AudioBubble> createState() => _AudioBubbleState();
}

class _AudioBubbleState extends State<_AudioBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.assetPath.startsWith('https://') ||
        widget.assetPath.startsWith('data:')) {
      _player.setSource(UrlSource(widget.assetPath));
    } else {
      _player.setSource(AssetSource(widget.assetPath.replaceFirst('assets/', '')));
    }
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
    _player.onDurationChanged.listen((newDuration) {
      if (mounted) setState(() => _duration = newDuration);
    });
    _player.onPositionChanged.listen((newPosition) {
      if (mounted) setState(() => _position = newPosition);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _togglePlay() async {
    if (_isPlaying) {
      await _player.pause();
    } else {
      await _player.resume();
    }
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2538),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              width: 36, height: 36,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF9D7BFF),
              ),
              child: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                LinearProgressIndicator(
                  value: _duration.inMilliseconds > 0 ? _position.inMilliseconds / _duration.inMilliseconds : 0.0,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFA3E635)),
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_formatDuration(_position), style: GoogleFonts.dmSans(fontSize: 10, color: Colors.white70)),
                    Text(_formatDuration(_duration), style: GoogleFonts.dmSans(fontSize: 10, color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostShareBubble extends StatelessWidget {
  final String rawPayload;
  final bool isMine;

  const _PostShareBubble({required this.rawPayload, this.isMine = false});

  @override
  Widget build(BuildContext context) {
    String postId = '';
    String title = '';
    String imageUrl = '';
    String username = 'Anonymous';

    try {
      final jsonStr = rawPayload.replaceFirst('[POST_SHARE]', '').trim();
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;
      postId = data['postId']?.toString() ?? '';
      title = data['title']?.toString() ?? '';
      imageUrl = data['imageUrl']?.toString() ?? '';
      username = data['username']?.toString() ?? 'Anonymous';
    } catch (_) {}

    return GestureDetector(
      onTap: () {
        if (postId.isNotEmpty) {
          context.push('/post/$postId');
        }
      },
      child: Container(
        width: 230,
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMine ? NB.deepBlack.withValues(alpha: 0.45) : NB.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: NB.acidLime, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.share_rounded, size: 12, color: NB.acidLime),
                const SizedBox(width: 5),
                Text(
                  'SHARED POST',
                  style: NB.mono(size: 8.5, color: NB.acidLime, weight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (imageUrl.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  width: double.infinity,
                  height: 110,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 6),
            ],
            Text(
              title.isNotEmpty ? title : 'Shared a post by $username',
              style: NB.heading(size: 13, color: Colors.white),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              'by $username • Tap to view →',
              style: NB.caption(size: 9.5, color: NB.acidLime),
            ),
          ],
        ),
      ),
    );
  }
}
