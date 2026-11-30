import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../utils/sound_utils.dart';

class SoundPickerSheet extends StatefulWidget {
  final List<Map<String, String>> sounds;
  final Color textPrimary;
  final Color rowColor;
  final Color iconColor;
  final void Function(String soundPath) onSend;

  const SoundPickerSheet({
    super.key,
    required this.sounds,
    required this.textPrimary,
    required this.rowColor,
    required this.iconColor,
    required this.onSend,
  });

  @override
  State<SoundPickerSheet> createState() => _SoundPickerSheetState();
}

class _SoundPickerSheetState extends State<SoundPickerSheet> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<void>? _completeSub;
  String? _previewPath;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _isPlaying = state == PlayerState.playing);
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _previewPath = null;
        _isPlaying = false;
      });
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _completeSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePreview(String path) async {
    if (_previewPath == path && _isPlaying) {
      await _player.pause();
      return;
    }

    if (_previewPath == path) {
      await _player.resume();
      return;
    }

    setState(() {
      _previewPath = path;
      _isPlaying = true;
    });
    await _player.stop();
    if (path.startsWith('http://') || path.startsWith('https://') || path.startsWith('data:')) {
      await _player.play(UrlSource(path));
    } else {
      await _player.play(AssetSource(path.replaceFirst('assets/', '')));
    }
  }

  Future<void> _send(String path) async {
    await _player.stop();
    if (mounted) Navigator.pop(context);
    widget.onSend(path);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      height: MediaQuery.of(context).size.height * 0.4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Send a Sound',
            style: GoogleFonts.syne(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: widget.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: SoundUtils.soundsVersion,
              builder: (context, version, child) {
                final liveSounds = SoundUtils.allSounds.isNotEmpty
                    ? SoundUtils.allSounds
                    : widget.sounds;
                return ListView.builder(
                  itemCount: liveSounds.length,
                  itemBuilder: (context, index) {
                    final soundName = liveSounds[index]['name']!;
                    final soundPath = liveSounds[index]['path']!;
                    final isThisPreview =
                        _previewPath == soundPath && _isPlaying;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: widget.rowColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: Icon(Icons.music_note, color: widget.iconColor),
                        title: Text(
                          soundName,
                          style: GoogleFonts.dmSans(
                            color: widget.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        trailing: IconButton(
                          icon: Icon(
                            isThisPreview
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_fill,
                            color: widget.iconColor,
                          ),
                          onPressed: () => _togglePreview(soundPath),
                        ),
                        onTap: () => _send(soundPath),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
