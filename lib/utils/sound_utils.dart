import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';

class SoundUtils {
  static const List<Map<String, String>> defaultSounds = [
    {'name': 'Faahhhhh', 'path': 'assets/sounds/faahhhhhh.mp3'},
    {'name': 'Aayein', 'path': 'assets/sounds/aayein-meme.mp3'},
    {'name': 'Vine Boom', 'path': 'assets/sounds/vine-boom.mp3'},
    {'name': 'Chalo', 'path': 'assets/sounds/chalo.mp3'},
    {'name': 'Baby Laughing', 'path': 'assets/sounds/baby-laughing-meme.mp3'},
    {'name': 'Ab Tu Gaya', 'path': 'assets/sounds/ab-tu-gaya-beta-ab-dekh-tu-puneet.mp3'},
    {'name': 'Abhi Maza Ayegga', 'path': 'assets/sounds/abhi-maza-ayagga.mp3'},
    {'name': 'Among Us Reveal', 'path': 'assets/sounds/among-us-role-reveal-sound.mp3'},
    {'name': 'Bone Crack', 'path': 'assets/sounds/bone-crack.mp3'},
    {'name': 'Chicken Scream', 'path': 'assets/sounds/chicken-on-tree-screaming.mp3'},
    {'name': 'CID Le MDC', 'path': 'assets/sounds/cid-le-mdc.mp3'},
    {'name': 'Dun Dun Dun', 'path': 'assets/sounds/dun-dun-dun-sound-effect-brass_8nFBccR.mp3'},
    {'name': 'Eh Eh Ehhhh', 'path': 'assets/sounds/eh-eh-ehhhh.mp3'},
    {'name': 'Gop Gop Gop', 'path': 'assets/sounds/gopgopgop.mp3'},
    {'name': 'MKA Ladle', 'path': 'assets/sounds/mka-ladle-meow-gop.mp3'},
    {'name': 'TF Nemesis', 'path': 'assets/sounds/tf_nemesis.mp3'},
    {'name': 'Matlab Woh Alag', 'path': 'assets/sounds/matlab-wo-alag-hi-level-ka-banda-tha.mp3'},
    {'name': 'Meri Jung', 'path': 'assets/sounds/meri-jung-emotional.mp3'},
    {'name': 'WhatsApp Audio 1', 'path': 'assets/sounds/WhatsApp Audio 2026-04-23 at 23.19.48 (2).mpeg'},
    {'name': 'WhatsApp Audio 2', 'path': 'assets/sounds/WhatsApp Audio 2026-04-23 at 23.19.49.mpeg'},
  ];

  static final ValueNotifier<int> soundsVersion = ValueNotifier<int>(0);
  static List<Map<String, String>> dynamicSounds = [];
  static Set<String> deletedDefaultSoundPaths = {};

  static StreamSubscription<DatabaseEvent>? _soundsSub;
  static StreamSubscription<DatabaseEvent>? _deletedSoundsSub;

  static List<Map<String, String>> get allSounds => [
        ...defaultSounds.where(
          (s) => !deletedDefaultSoundPaths.contains(s['path']),
        ),
        ...dynamicSounds,
      ];

  static bool isAudioPath(String path) {
    final lower = path.trim().toLowerCase();
    if (lower.isEmpty) return false;
    if (lower.startsWith('data:audio/')) return true;
    final cleanPath = Uri.tryParse(lower)?.path ?? lower;
    return cleanPath.endsWith('.mp3') ||
        cleanPath.endsWith('.wav') ||
        cleanPath.endsWith('.mpeg') ||
        cleanPath.endsWith('.m4a') ||
        cleanPath.endsWith('.aac') ||
        cleanPath.endsWith('.ogg');
  }

  /// Initialize real-time listeners for sounds added or deleted via admin panel.
  static void initDynamicSounds() {
    try {
      _soundsSub?.cancel();
      _soundsSub = FirebaseDatabase.instance
          .ref('Assets/sounds')
          .onValue
          .listen((event) {
        if (!event.snapshot.exists || event.snapshot.value == null) {
          dynamicSounds = [];
          soundsVersion.value++;
          return;
        }
        final Map<dynamic, dynamic> map =
            Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        final List<Map<String, String>> loaded = [];
        map.forEach((key, val) {
          if (val is Map) {
            final name = val['name']?.toString() ?? 'Sound';
            final path = val['path']?.toString() ?? '';
            if (path.isNotEmpty) {
              loaded.add({'name': name, 'path': path});
            }
          }
        });
        dynamicSounds = loaded;
        soundsVersion.value++;
      }, onError: (_) {});

      _deletedSoundsSub?.cancel();
      _deletedSoundsSub = FirebaseDatabase.instance
          .ref('Assets/deletedDefaultSounds')
          .onValue
          .listen((event) {
        if (!event.snapshot.exists || event.snapshot.value == null) {
          deletedDefaultSoundPaths = {};
          soundsVersion.value++;
          return;
        }
        final Map<dynamic, dynamic> map =
            Map<dynamic, dynamic>.from(event.snapshot.value as Map);
        final Set<String> deleted = {};
        map.forEach((key, val) {
          if (val is Map && val['path'] != null) {
            deleted.add(val['path'].toString());
          } else if (val is String && val.isNotEmpty) {
            deleted.add(val);
          }
        });
        deletedDefaultSoundPaths = deleted;
        soundsVersion.value++;
      }, onError: (_) {});
    } catch (_) {}
  }
}
