import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_service.dart';

class LikeService {
  static final LikeService _instance = LikeService._();
  factory LikeService() => _instance;
  LikeService._();

  final Set<String> _likedPostIds = {};
  final Map<String, int> _likeCounts = {};
  final List<VoidCallback> _listeners = [];
  SharedPreferences? _prefs;
  String? _uid;
  int _version = 0;

  void addListener(VoidCallback cb) => _listeners.add(cb);
  void removeListener(VoidCallback cb) => _listeners.remove(cb);

  Future<void> init(String uid) async {
    _uid = uid;
    _prefs = await SharedPreferences.getInstance();
    final stored = _prefs?.getString('liked_posts_$uid') ?? '';
    if (stored.isNotEmpty) {
      _likedPostIds.addAll(stored.split(','));
    }
  }

  bool isLiked(String postId) => _likedPostIds.contains(postId);

  int getCount(String postId) => _likeCounts[postId] ?? 0;

  int get version => _version;

  Future<({bool isLiked, int count})> toggle(String postId) async {
    final uid = _uid;
    if (uid == null) return (isLiked: false, count: 0);
    final db = DatabaseService();
    final result = await db.toggleLike(postId, uid);
    if (result.isLiked) {
      _likedPostIds.add(postId);
    } else {
      _likedPostIds.remove(postId);
    }
    _likeCounts[postId] = result.count;
    _version++;
    for (final cb in _listeners) { cb(); }
    await _persist();
    return result;
  }

  Future<void> _persist() async {
    await _prefs?.setString('liked_posts_$_uid', _likedPostIds.join(','));
  }
}
