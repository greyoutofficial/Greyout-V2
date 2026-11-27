import 'package:flutter/material.dart';

class RankHelper {
  static const List<Map<String, dynamic>> _ranks = [
    {'name': 'Oblivion', 'minXp': 15000, 'color': Color(0xFF000000), 'gradient': [Color(0xFF1a1a1a), Color(0xFF000000)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195923-removebg-preview (1).png', 'title': 'Oblivion', 'subtitle': 'end of all things'},
    {'name': 'Void', 'minXp': 10000, 'color': Color(0xFF2C003E), 'gradient': [Color(0xFF4A0070), Color(0xFF2C003E)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195919-removebg-preview.png', 'title': 'Void', 'subtitle': 'into the abyss'},
    {'name': 'Blackout', 'minXp': 7000, 'color': Color(0xFF1A1A2E), 'gradient': [Color(0xFF2A2A4A), Color(0xFF1A1A2E)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195906-removebg-preview.png', 'title': 'Blackout', 'subtitle': 'lights out'},
    {'name': 'Phantom', 'minXp': 5000, 'color': Color(0xFF7000FF), 'gradient': [Color(0xFF9D4EDD), Color(0xFF7000FF)], 'image': 'assets/rankimages/Screenshot 2026-04-24 195857.png', 'title': 'Phantom', 'subtitle': 'the beginning of grey'},
    {'name': 'Anomaly', 'minXp': 3400, 'color': Color(0xFFF72585), 'gradient': [Color(0xFFFF5C8A), Color(0xFFF72585)], 'image': 'assets/rankimages/Screenshot 2026-04-24 195843.png', 'title': 'Anomaly', 'subtitle': 'glitch in the system'},
    {'name': 'Distortion', 'minXp': 2400, 'color': Color(0xFF4361EE), 'gradient': [Color(0xFF4CC9F0), Color(0xFF4361EE)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195841-removebg-preview.png', 'title': 'Distortion', 'subtitle': 'bending reality'},
    {'name': 'Veil', 'minXp': 1600, 'color': Color(0xFF3A0CA3), 'gradient': [Color(0xFF7209B7), Color(0xFF3A0CA3)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195838-removebg-preview.png', 'title': 'Veil', 'subtitle': 'hidden layers'},
    {'name': 'Presence', 'minXp': 1000, 'color': Color(0xFFFF9E00), 'gradient': [Color(0xFFFFD000), Color(0xFFFF9E00)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195834-removebg-preview.png', 'title': 'Presence', 'subtitle': 'making a mark'},
    {'name': 'Echo', 'minXp': 600, 'color': Color(0xFF48CAE4), 'gradient': [Color(0xFF90E0EF), Color(0xFF48CAE4)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195829-removebg-preview.png', 'title': 'Echo', 'subtitle': 'sound waves'},
    {'name': 'Signal', 'minXp': 300, 'color': Color(0xFF95D5B2), 'gradient': [Color(0xFFD8F3DC), Color(0xFF95D5B2)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195825-removebg-preview.png', 'title': 'Signal', 'subtitle': 'finding your frequency'},
    {'name': 'Mark', 'minXp': 100, 'color': Color(0xFFBDB2FF), 'gradient': [Color(0xFFE8E8E8), Color(0xFFBDB2FF)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195821-removebg-preview.png', 'title': 'Mark', 'subtitle': 'leaving a trace'},
    {'name': 'Trace', 'minXp': 0, 'color': Color(0xFF8D99AE), 'gradient': [Color(0xFFEDF2F4), Color(0xFF8D99AE)], 'image': 'assets/rankimages/Screenshot_2026-04-24_195821-removebg-preview.png', 'title': 'Trace', 'subtitle': 'the beginning'},
  ];

  static Map<String, dynamic> getRankData(int xp) {
    for (var rank in _ranks) {
      if (xp >= (rank['minXp'] as int)) {
        return rank;
      }
    }
    return _ranks.last; // Fallback to Trace
  }

  static String getRankName(int xp) {
    return getRankData(xp)['name'] as String;
  }

  static Color getRankColor(int xp) {
    return getRankData(xp)['color'] as Color;
  }

  static List<Color> getRankGradient(int xp) {
    return getRankData(xp)['gradient'] as List<Color>;
  }

  static int getNextRankMinXp(int xp) {
    for (int i = _ranks.length - 1; i >= 0; i--) {
      if (xp < (_ranks[i]['minXp'] as int)) {
        return _ranks[i]['minXp'] as int;
      }
    }
    return _ranks.first['minXp'] as int; // Max rank reached
  }

  static int getCurrentRankMinXp(int xp) {
    return getRankData(xp)['minXp'] as int;
  }

  static Map<String, dynamic>? getNextRankData(int xp) {
    for (int i = _ranks.length - 1; i >= 0; i--) {
      if (xp < (_ranks[i]['minXp'] as int)) {
        return _ranks[i];
      }
    }
    return null; // Max rank reached
  }

  static List<Map<String, dynamic>> getAllLeagues() {
    return _ranks.reversed.toList();
  }
}
