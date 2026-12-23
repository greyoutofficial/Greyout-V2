import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/post_model.dart';
import '../models/comment_model.dart';
import '../models/reply_model.dart';
import '../models/group_model.dart';
import '../models/session_model.dart';
import '../models/message_model.dart';
import '../models/report_model.dart';
import '../models/user_model.dart';
import '../models/behaviour_rating_model.dart';
import '../models/fcm_token_model.dart';
import '../utils/rank_helper.dart';
import 'fcm_sender_service.dart';
import 'presence_service.dart';
import 'simple_cache.dart';

/// Details of a user's ban status, supporting automatic expiration.
class BanStatus {
  final bool isBanned;
  final int? bannedUntil;
  final String reason;

  BanStatus({
    required this.isBanned,
    this.bannedUntil,
    this.reason = 'Violation of community guidelines',
  });

  bool get isPermanent => isBanned && (bannedUntil == null || bannedUntil! <= 0);

  String get formattedMessage {
    if (!isBanned) return '';
    if (isPermanent) {
      return 'Your account has been permanently suspended by administration.\nReason: $reason';
    }
    final expiry = DateTime.fromMillisecondsSinceEpoch(bannedUntil!);
    return 'Your account is suspended until ${expiry.toLocal().toString().split('.').first}.\nReason: $reason';
  }
}

/// Mirrors: com.greyout.app.Helper.AccessDatabase
/// CRUD operations for all Firebase nodes.
class DatabaseService {
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final _userCache = SimpleCache<UserModel>(ttl: Duration(seconds: 40));
  final _postsCache = SimpleCache<List<PostModel>>(ttl: Duration(seconds: 40));
  final _initialPageCache = SimpleCache<({List<PostModel> posts, String? lastKey, bool hasMore})>(
    ttl: Duration(seconds: 40),
  );

  DatabaseReference get ref => _db.ref();

  // â”€â”€â”€ FCM Tokens â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Save FCM token data to a dedicated 'fcm' node for identification
  Future<void> saveFcmData(FcmTokenModel fcmData) async {
    if (fcmData.userId == null) return;
    try {
      await _db.ref('fcm').child(fcmData.userId!).set(fcmData.toJson());
    } catch (e) {
    }
  }

  // â”€â”€â”€ Colleges â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch all colleges from Firebase and cache them locally
  Future<List<String>> fetchAndCacheColleges() async {
    try {
      final snapshot = await _db.ref('Colleges').get();
      if (snapshot.exists && snapshot.value != null) {
        final List<String> colleges = [];
        if (snapshot.value is Map) {
          final map = snapshot.value as Map;
          map.forEach((key, value) {
            if (value is Map && value['name'] != null) {
              colleges.add(value['name'].toString());
            } else if (value is String) {
              colleges.add(value);
            }
          });
        } else if (snapshot.value is List) {
          final list = snapshot.value as List;
          for (var item in list) {
            if (item != null) colleges.add(item.toString());
          }
        }

        if (colleges.isNotEmpty) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setStringList('cached_colleges', colleges);
          return colleges;
        }
      }
    } catch (e) {
    }

    // Fallback to cache if network fails
    return getCachedColleges();
  }

  /// Get colleges from local cache
  static const List<String> defaultColleges = [
    'Open Community',
    'IIT Bombay',
    'IIT Delhi',
    'IIT Madras',
    'BITS Pilani',
    'VNIT Nagpur',
    'NIT Trichy',
    'DTU Delhi',
    'AIIMS New Delhi',
  ];

  Future<List<String>> getCachedColleges() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getStringList('cached_colleges');
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    return defaultColleges;
  }

  // â”€â”€â”€ Posts â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch initial page of posts (latest PAGE_SIZE), returns posts + whether there's more data
  Future<({List<PostModel> posts, String? lastKey, bool hasMore})>
  fetchInitialPosts({int pageSize = 30}) async {
    final cacheKey = 'initial_$pageSize';
    final cached = _initialPageCache.get(cacheKey);
    if (cached != null) {
      return cached;
    }
    final query = _db.ref('Posts').orderByKey().limitToLast(pageSize + 1);
    final snapshot = await query.get();

    final posts = <PostModel>[];

    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      // Firebase returns in ascending order of key, so first = oldest
      final sortedKeys = map.keys.toList()
        ..sort((a, b) => a.toString().compareTo(b.toString()));

      for (final key in sortedKeys) {
        try {
          final post = PostModel.fromJson(
            Map<dynamic, dynamic>.from(map[key] as Map),
          );
          post.postId ??= key.toString();
          if (post.hasContent) {
            posts.add(post);
          }
        } catch (_) {}
      }
    }

    bool hasMore = false;
    String? lastKey;
    if (posts.length > pageSize) {
      hasMore = true;
      posts.removeAt(0);
      lastKey = posts.isNotEmpty ? posts.first.postId : null;
    }

    final result = (posts: posts, lastKey: lastKey, hasMore: hasMore);
    _initialPageCache.set(cacheKey, result);
    return result;
  }

  /// Fetch next page of posts before the given key
  Future<({List<PostModel> posts, String? lastKey, bool hasMore})>
  fetchMorePosts(String beforeKey, {int pageSize = 20}) async {
    final query = _db
        .ref('Posts')
        .orderByKey()
        .endBefore(beforeKey)
        .limitToLast(pageSize + 1);
    final snapshot = await query.get();

    final posts = <PostModel>[];

    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final sortedKeys = map.keys.toList()
        ..sort((a, b) => a.toString().compareTo(b.toString()));

      for (final key in sortedKeys) {
        try {
          final post = PostModel.fromJson(
            Map<dynamic, dynamic>.from(map[key] as Map),
          );
          post.postId ??= key.toString();
          if (post.hasContent) {
            posts.add(post);
          }
        } catch (_) {}
      }
    }

    bool hasMore = false;
    String? lastKey;
    if (posts.length > pageSize) {
      hasMore = true;
      posts.removeAt(0);
      lastKey = posts.isNotEmpty ? posts.first.postId : null;
    }

    return (posts: posts, lastKey: lastKey, hasMore: hasMore);
  }

  /// Create a new post
  Future<void> createPost(PostModel post) async {
    if (post.senderId != null) {
      final banStatus = await checkBanStatus(post.senderId!);
      if (banStatus.isBanned) {
        throw Exception(banStatus.formattedMessage);
      }
    }
    final newRef = _db.ref('Posts').push();
    post.postId = newRef.key;
    await newRef.set(post.toJson());
    if (post.senderId != null) _postsCache.invalidate(post.senderId!);
    _postsCache.invalidateAll();
    _initialPageCache.invalidateAll();
  }

  /// Fetch all posts authored by a specific user (for My Posts screen).
  Future<List<PostModel>> fetchUserPosts(String userId) async {
    final cached = _postsCache.get(userId);
    if (cached != null) return cached;
    try {
      final query = _db.ref('Posts').orderByChild('senderId').equalTo(userId);
      final snapshot = await query.get();

      if (snapshot.exists && snapshot.value != null) {
        final posts = _parsePostsFromSnapshot(snapshot, userId);
        if (posts.isNotEmpty) {
          final result = posts.reversed.toList();
          _postsCache.set(userId, result);
          return result;
        }
      }
    } catch (_) {}

    try {
      final snapshot = await _db.ref('Posts').get();
      if (snapshot.exists && snapshot.value != null) {
        final posts = _parsePostsFromSnapshot(snapshot, userId);
        final result = posts.reversed.toList();
        _postsCache.set(userId, result);
        return result;
      }
    } catch (_) {}

    return [];
  }

  /// Parse posts from a snapshot, optionally filtering by [filterUserId].
  List<PostModel> _parsePostsFromSnapshot(
    DataSnapshot snapshot,
    String? filterUserId,
  ) {
    final posts = <PostModel>[];
    if (!snapshot.exists || snapshot.value == null) return posts;

    final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
    for (final entry in map.entries) {
      try {
        final post = PostModel.fromJson(
          Map<dynamic, dynamic>.from(entry.value as Map),
        );
        post.postId ??= entry.key.toString();
        if (!post.hasContent) continue;
        if (filterUserId != null && post.senderId != filterUserId) continue;
        posts.add(post);
      } catch (_) {}
    }
    return posts;
  }

  /// Delete a post
  /// Get the count of posts by a user (reads keys only)
  Future<int> countUserPosts(String userId) async {
    final snapshot = await _db
        .ref('Posts')
        .orderByChild('senderId')
        .equalTo(userId)
        .get();
    if (!snapshot.exists || snapshot.value == null) return 0;
    final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
    return map.keys.length;
  }

  Future<void> deletePost(String postId) async {
    await _db.ref('Posts').child(postId).remove();
    _postsCache.invalidateAll();
    _initialPageCache.invalidateAll();
  }

  /// Update a post's text content
  Future<void> updatePost(String postId, String newContent) async {
    await _db.ref('Posts').child(postId).child('textContent').set(newContent);
    _postsCache.invalidateAll();
    _initialPageCache.invalidateAll();
  }

  /// Toggle a like for a post. Returns the new like state and updated count.
  Future<({bool isLiked, int count})> toggleLike(String postId, String userId) async {
    final likeRef = _db.ref('Posts').child(postId).child('likes').child(userId);
    final likesCountRef = _db.ref('Posts').child(postId).child('no_of_likes');

    final snap = await likeRef.get();
    final wasLiked = snap.exists && snap.value == true;

    if (wasLiked) {
      await likeRef.remove();
      final result = await likesCountRef.runTransaction((currentData) {
        int current = (currentData is int) ? currentData : 0;
        return Transaction.success(current > 0 ? current - 1 : 0);
      });
      final newCount = (result.snapshot.value is int) ? result.snapshot.value as int : 0;
      return (isLiked: false, count: newCount);
    } else {
      await likeRef.set(true);
      final result = await likesCountRef.runTransaction((currentData) {
        int current = (currentData is int) ? currentData : 0;
        return Transaction.success(current + 1);
      });
      final newCount = (result.snapshot.value is int) ? result.snapshot.value as int : 0;
      return (isLiked: true, count: newCount);
    }
  }

  /// Check whether a user has already liked a post.
  Future<bool> hasUserLiked(String postId, String userId) async {
    final snap = await _db
        .ref('Posts')
        .child(postId)
        .child('likes')
        .child(userId)
        .get();
    return snap.exists && snap.value == true;
  }

  // â”€â”€â”€ Comments â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch comments for a specific post
  Stream<List<CommentModel>> watchComments(String postId) {
    return _db
        .ref('Comments')
        .orderByChild('postId')
        .equalTo(postId)
        .onValue
        .map((event) {
          final list = <CommentModel>[];
          if (event.snapshot.exists && event.snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            for (final entry in map.entries) {
              try {
                list.add(
                  CommentModel.fromJson(
                    Map<dynamic, dynamic>.from(entry.value as Map),
                  ),
                );
              } catch (_) {}
            }
          }
          list.sort((a, b) => (a.dateTime ?? 0).compareTo(b.dateTime ?? 0));
          return list;
        });
  }

  /// Fetch comment count for a post (one-time read from the first stream event)
  Future<int> fetchCommentCount(String postId) async {
    try {
      final comments = await watchComments(postId).first;
      return comments.length;
    } catch (e) {
      return 0;
    }
  }

  /// Add a comment
  Future<void> addComment(CommentModel comment) async {
    if (comment.userId != null) {
      final banStatus = await checkBanStatus(comment.userId!);
      if (banStatus.isBanned) {
        throw Exception(banStatus.formattedMessage);
      }
    }
    final newRef = _db.ref('Comments').push();
    comment.commentId = newRef.key;
    await newRef.set(comment.toJson());
  }

  // â”€â”€â”€ Replies â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch replies for a specific comment
  Stream<List<ReplyModel>> watchReplies(String commentId) {
    return _db
        .ref('Replys')
        .orderByChild('commentId')
        .equalTo(commentId)
        .onValue
        .map((event) {
          final list = <ReplyModel>[];
          if (event.snapshot.exists && event.snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            for (final entry in map.entries) {
              try {
                list.add(
                  ReplyModel.fromJson(
                    Map<dynamic, dynamic>.from(entry.value as Map),
                  ),
                );
              } catch (_) {}
            }
          }
          list.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
          return list;
        });
  }

  /// Add a reply
  Future<void> addReply(ReplyModel reply) async {
    if (reply.userId != null) {
      final banStatus = await checkBanStatus(reply.userId!);
      if (banStatus.isBanned) {
        throw Exception(banStatus.formattedMessage);
      }
    }
    final newRef = _db.ref('Replys').push();
    reply.replyId = newRef.key;
    await newRef.set(reply.toJson());
  }

  // â”€â”€â”€ Groups â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch all groups (numeric keys: 1, 2, 3...)
  Future<List<GroupModel>> fetchGroups() async {
    final snapshot = await _db.ref('Groups').get();
    final list = <GroupModel>[];
    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      for (final entry in map.entries) {
        try {
          list.add(
            GroupModel.fromJson(
              Map<dynamic, dynamic>.from(entry.value as Map),
              key: entry.key.toString(),
            ),
          );
        } catch (_) {}
      }
    }
    if (list.isEmpty) {
      return [
        GroupModel(
          groupId: 'all_campuses',
          groupName: 'All Campuses Lounge',
          collegeName: 'Open Community',
          noOfMembers: 1,
        ),
        GroupModel(
          groupId: 'venting_space',
          groupName: 'Late Night Venting',
          collegeName: 'Open Community',
          noOfMembers: 1,
        ),
        GroupModel(
          groupId: 'academic_talk',
          groupName: 'Academic & Career Pressure',
          collegeName: 'Open Community',
          noOfMembers: 1,
        ),
      ];
    }
    return list;
  }

  /// Add a user to a group's members list (no-op if already a member)
  /// [groupName] is the node key in Groups (e.g. "global chat")
  Future<void> joinGroup(String groupName, String userId) async {
    final groupRef = _db.ref('Groups').child(groupName);
    final snap = await groupRef.child('members').get();
    final members = <String>[];
    if (snap.exists && snap.value != null) {
      final val = snap.value;
      if (val is List) {
        for (final m in val) {
          if (m is String) members.add(m);
        }
      } else if (val is Map) {
        members.addAll(val.keys.cast<String>());
      }
    }
    if (members.contains(userId)) return;
    members.add(userId);
    await groupRef.update({
      'members': members,
      'noOfMembers': members.length,
    });
  }

  // â”€â”€â”€ Sessions â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Watch a specific session
  Stream<SessionModel?> watchSession(String sessionId) {
    return _db.ref('Sessions').child(sessionId).onValue.map((event) {
      if (event.snapshot.exists && event.snapshot.value != null) {
        return SessionModel.fromJson(
          Map<dynamic, dynamic>.from(event.snapshot.value as Map),
        );
      }
      return null;
    });
  }

  /// Save session
  Future<void> saveSession(SessionModel session) async {
    await _db.ref('Sessions').child(session.sessionId!).set(session.toJson());
  }

  // â”€â”€â”€ Messages â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Get the messages DatabaseReference for a session
  DatabaseReference messagesRef(String sessionId) =>
      _db.ref('Sessions').child(sessionId).child('messages');

  /// Watch new messages for a session (real-time via onChildAdded)
  Stream<MessageModel> watchNewMessages(String sessionId) {
    return messagesRef(sessionId).limitToLast(1).onChildAdded.map((event) {
      final msg = MessageModel.fromJson(
        Map<dynamic, dynamic>.from(event.snapshot.value as Map),
      );
      msg.messageId = event.snapshot.key;
      return msg;
    });
  }

  /// Fetch paginated messages for a session (ordered by time)
  Future<List<MessageModel>> fetchMessages(
    String sessionId, {
    int limit = 150,
  }) async {
    final snapshot = await messagesRef(
      sessionId,
    ).orderByChild('time').limitToLast(limit).get();

    final list = <MessageModel>[];
    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      for (final entry in map.entries) {
        try {
          final msg = MessageModel.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
          msg.messageId = entry.key.toString();
          list.add(msg);
        } catch (_) {}
      }
    }
    list.sort((a, b) => (a.time ?? 0).compareTo(b.time ?? 0));
    return list;
  }

  /// Send a message to a session
  Future<void> sendMessage(String sessionId, MessageModel message) async {
    final ref = messagesRef(sessionId);
    final newRef = ref.push();
    message.messageId = newRef.key;
    await newRef.set(message.toJson());
  }

  // â”€â”€â”€ Users â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Fetch a single user
  Future<UserModel?> fetchUser(String userId) async {
    final cached = _userCache.get(userId);
    if (cached != null) return cached;
    final snapshot = await _db.ref('Users').child(userId).get();
    if (snapshot.exists && snapshot.value != null) {
      final user = UserModel.fromJson(
        Map<dynamic, dynamic>.from(snapshot.value as Map),
      );
      user.userId ??= userId;
      _userCache.set(userId, user);
      return user;
    }
    return null;
  }

  /// Delete user account, public profile, queue, logs, and username reservation
  Future<void> deleteUserAccount(String userId) async {
    try {
      final nameSnap = await _db.ref('Users').child(userId).child('anonymousName').get();
      final anonName = nameSnap.value?.toString().trim().toLowerCase();
      if (anonName != null && anonName.isNotEmpty) {
        final ownerSnap = await _db.ref('Usernames').child(anonName).get();
        if (ownerSnap.value?.toString() == userId) {
          await _db.ref('Usernames').child(anonName).remove().catchError((_) {});
        }
      }
    } catch (_) {}

    await Future.wait([
      _db.ref('Users').child(userId).remove(),
      _db.ref('PublicProfiles').child(userId).remove().catchError((_) {}),
      _db.ref('Activities').child(userId).remove().catchError((_) {}),
      _db.ref('Logs').child(userId).remove().catchError((_) {}),
      _db.ref('fcm').child(userId).remove().catchError((_) {}),
      _db.ref('AtriumQueue').child(userId).remove().catchError((_) {}),
      _db.ref('AtriumActiveSearches').child(userId).remove().catchError((_) {}),
    ]);
    _userCache.invalidate(userId);
  }

  /// Update user field
  Future<void> updateUserField(
    String userId,
    String field,
    dynamic value,
  ) async {
    await _db.ref('Users').child(userId).child(field).set(value);
    _userCache.invalidate(userId);
  }

  /// Increment User XP and detect rank-up
  Future<void> incrementUserXP(String userId, int amount) async {
    if (amount <= 0) return;

    final xpSnap = await _db.ref('Users').child(userId).child('xp').get();
    final int oldXp = (xpSnap.value as int?) ?? 0;

    final xpRef = _db.ref('Users').child(userId).child('xp');
    await xpRef.runTransaction((currentData) {
      int current = 0;
      if (currentData is int) {
        current = currentData;
      }
      return Transaction.success(current + amount);
    });

    final int newXp = oldXp + amount;
    final oldRank = RankHelper.getRankName(oldXp);
    final newRank = RankHelper.getRankName(newXp);

    if (oldRank != newRank) {
      FcmSenderService().sendLevelUpNotification(
        userId: userId,
        newRank: newRank,
        oldRank: oldRank,
      );
    }
  }

  // â”€â”€â”€ Block / Unblock â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Block a user â€” adds to blockedUsers map under current user's node
  Future<void> blockUser(String myUserId, String blockedUserId) async {
    await _db.ref('Users').child(myUserId).child('blockedUsers').child(blockedUserId).set(true);
  }

  /// Unblock a user
  Future<void> unblockUser(String myUserId, String blockedUserId) async {
    await _db.ref('Users').child(myUserId).child('blockedUsers').child(blockedUserId).remove();
  }

  /// Get set of blocked user IDs for a user
  Future<Set<String>> getBlockedUsers(String userId) async {
    final snap = await _db.ref('Users').child(userId).child('blockedUsers').get();
    if (!snap.exists || snap.value == null) return {};
    final map = Map<dynamic, dynamic>.from(snap.value as Map);
    return map.keys.map((k) => k.toString()).toSet();
  }

  /// Check if user1 has blocked user2
  Future<bool> isUserBlocked(String userId, String targetUserId) async {
    final snap = await _db.ref('Users').child(userId).child('blockedUsers').child(targetUserId).get();
    return snap.exists && snap.value == true;
  }

  // ─── Ban Enforcement & Auto-Revocation ──────────────────────

  /// Check whether the specified user is actively banned.
  /// If a timed ban's expiration timestamp has passed, this automatically revokes the ban in the database.
  Future<BanStatus> checkBanStatus(String userId) async {
    try {
      final snap = await _db.ref('Users').child(userId).get();
      if (!snap.exists || snap.value == null) {
        return BanStatus(isBanned: false);
      }
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      final isBanned = (data['isBanned'] == true) || (data['banned'] == true);
      if (!isBanned) return BanStatus(isBanned: false);

      final bannedUntilRaw = data['bannedUntil'];
      final bannedUntil = bannedUntilRaw is int
          ? bannedUntilRaw
          : int.tryParse(bannedUntilRaw?.toString() ?? '');
      final banReason = data['banReason']?.toString() ?? 'Violation of community guidelines';

      final now = DateTime.now().millisecondsSinceEpoch;
      if (bannedUntil != null && bannedUntil > 0 && now >= bannedUntil) {
        // Ban expired! Auto-revoke in database
        await autoRevokeBan(userId);
        return BanStatus(isBanned: false);
      }

      return BanStatus(
        isBanned: true,
        bannedUntil: bannedUntil,
        reason: banReason,
      );
    } catch (_) {
      return BanStatus(isBanned: false);
    }
  }

  /// Automatically clear ban status when a timed ban expires
  Future<void> autoRevokeBan(String userId) async {
    try {
      await _db.ref('Users').child(userId).update({
        'isBanned': false,
        'banned': false,
        'bannedUntil': null,
        'banRevokedAt': DateTime.now().millisecondsSinceEpoch,
      });
      _userCache.invalidate(userId);
    } catch (_) {}
  }

  // â”€â”€â”€ Muted Groups â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Toggle mute state of a group for a user
  Future<void> toggleMutedGroup(String userId, String groupName) async {
    final ref = _db.ref('Users').child(userId).child('mutedGroups').child(groupName);
    final snap = await ref.get();
    if (snap.exists && snap.value == true) {
      await ref.remove();
    } else {
      await ref.set(true);
    }
  }

  /// Get set of muted group names for a user
  Future<Set<String>> fetchMutedGroups(String userId) async {
    final snap = await _db.ref('Users').child(userId).child('mutedGroups').get();
    if (!snap.exists || snap.value == null) return {};
    final map = Map<dynamic, dynamic>.from(snap.value as Map);
    return map.keys.map((k) => k.toString()).toSet();
  }

  /// Check if a group is muted for a user
  Future<bool> isGroupMuted(String userId, String groupName) async {
    final snap = await _db.ref('Users').child(userId).child('mutedGroups').child(groupName).get();
    return snap.exists && snap.value == true;
  }

  /// Fetch active users (for HeartConnect/VentOut)
  Future<List<UserModel>> fetchActiveUsers() async {
    final snapshot = await _db
        .ref('Users')
        .orderByChild('isActive')
        .equalTo(true)
        .get();

    final list = <UserModel>[];
    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      for (final entry in map.entries) {
        try {
          final user = UserModel.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
          user.userId ??= entry.key.toString();
          if (PresenceService.isUserOnline(
            isActive: user.isActive,
            lastSeen: user.lastSeen,
          )) {
            list.add(user);
          }
        } catch (_) {}
      }
    }
    return list;
  }

  // â”€â”€â”€ Activities / Streaks â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Record daily login to keep the streak going
  Future<void> recordDailyActivity(String userId) async {
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      await _db.ref('Users').child(userId).child('activity').child(dateStr).set(true);
    } catch (e) {
    }
  }

  /// Count total distinct activity days for a user
  Future<int> fetchActivityDayCount(String userId) async {
    try {
      final snapshot = await _db.ref('Users').child(userId).child('activity').get();
      if (!snapshot.exists || snapshot.value == null) return 0;
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      return map.keys.length;
    } catch (e) {
      return 0;
    }
  }

  /// Calculate the user's current streak
  Future<int> fetchUserStreak(String userId) async {
    try {
      final snapshot = await _db.ref('Users').child(userId).child('activity').get();
      if (!snapshot.exists || snapshot.value == null) {
        return 0; // No activity yet
      }

      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final Set<String> activeDates = map.keys.map((e) => e.toString()).toSet();

      if (activeDates.isEmpty) return 0;

      int streak = 0;
      DateTime current = DateTime.now();

      String todayStr =
          '${current.year}-${current.month.toString().padLeft(2, '0')}-${current.day.toString().padLeft(2, '0')}';

      DateTime yesterdayDt = current.subtract(const Duration(days: 1));
      String yesterdayStr =
          '${yesterdayDt.year}-${yesterdayDt.month.toString().padLeft(2, '0')}-${yesterdayDt.day.toString().padLeft(2, '0')}';

      if (!activeDates.contains(todayStr) &&
          !activeDates.contains(yesterdayStr)) {
        return 0;
      }

      DateTime loopDt = activeDates.contains(todayStr) ? current : yesterdayDt;

      while (true) {
        String checkStr =
            '${loopDt.year}-${loopDt.month.toString().padLeft(2, '0')}-${loopDt.day.toString().padLeft(2, '0')}';
        if (activeDates.contains(checkStr)) {
          streak++;
          loopDt = loopDt.subtract(const Duration(days: 1));
        } else {
          break; // Missing a day, stop traversing
        }
      }

      return streak;
    } catch (e) {
      return 0;
    }
  }

  // â”€â”€â”€ Search â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  /// Search users by anonymous name (case-insensitive prefix match)
  Future<List<UserModel>> searchUsersByAnonymousName(String query) async {
    if (query.trim().isEmpty) return [];

    final snapshot = await _db.ref('Users').get();
    final list = <UserModel>[];

    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      final lowerQuery = query.toLowerCase();

      for (final entry in map.entries) {
        try {
          final user = UserModel.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
          user.userId ??= entry.key.toString();
          final anonName = user.anonymousName?.toLowerCase() ?? '';
          if (PresenceService.isUserOnline(
                isActive: user.isActive,
                lastSeen: user.lastSeen,
              ) &&
              anonName.contains(lowerQuery)) {
            list.add(user);
          }
        } catch (_) {}
      }
    }
    return list;
  }

  /// Create a new community group with optional filters
  Future<void> createGroup(GroupModel group) async {
    if (group.groupName == null) throw Exception('Group name required');
    try {
      await _db.ref('Groups').child(group.groupName!).set(group.toJson());
    } catch (e) {
      rethrow;
    }
  }

  /// Delete a group (only if caller is the owner)
  Future<void> deleteGroup(String groupName, String userId) async {
    try {
      final snap = await _db.ref('Groups').child(groupName).get();
      if (!snap.exists) throw Exception('Group not found');
      final data = Map<dynamic, dynamic>.from(snap.value as Map);
      if (data['ownerId'] != userId) throw Exception('Not authorized');
      await _db.ref('Groups').child(groupName).remove();
    } catch (e) {
      rethrow;
    }
  }

  /// Filter users client-side based on community filters
  static List<UserModel> filterUsersForCommunity(
    List<UserModel> users,
    Map<String, dynamic> filters,
  ) {
    return users.where((u) {
      if (filters.containsKey('gender') && filters['gender'] is List) {
        final genders = filters['gender'] as List;
        if (genders.isNotEmpty && u.gender != null && !genders.contains(u.gender)) return false;
      }
      if (filters.containsKey('batch') && filters['batch'] is List) {
        final batches = filters['batch'] as List;
        if (batches.isNotEmpty && u.batchYear != null && !batches.contains(u.batchYear)) return false;
      }
      if (filters.containsKey('year') && filters['year'] is List) {
        final years = filters['year'] as List;
        if (years.isNotEmpty && u.currentYear != null && !years.contains(u.currentYear)) return false;
      }
      if (filters.containsKey('college') && filters['college'] is String) {
        final college = filters['college'] as String;
        if (college.isNotEmpty && u.collegeName != college) return false;
      }
      return true;
    }).toList();
  }

  // â”€â”€â”€ Reports â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> submitReport(ReportModel report) async {
    final reportsRef = _db.ref('Reports').child('Posts');
    final pushId = reportsRef.push().key;
    if (pushId == null) throw Exception('Failed to generate report ID');

    report.reportId = pushId;
    report.timeOfReport = DateTime.now().toIso8601String();
    if (report.status.isEmpty) report.status = 'pending';

    await reportsRef.child(pushId).set(report.toJson());
  }

  /// Report a user (stored under Reports/Users/)
  Future<void> submitUserReport({
    required String reportedBy,
    required String reportedUserId,
    required String reason,
    String? sessionId,
    String? reportedUserName,
    String? chatSessionId,
  }) async {
    final ref = _db.ref('Reports').child('Users').push();
    final reportId = ref.key;
    if (reportId == null) throw Exception('Failed to generate report ID');

    await ref.set({
      'reportId': reportId,
      'reportedBy': reportedBy,
      'reported': reportedUserId,
      'reportType': 'user',
      'text': reason,
      'sessionId': sessionId,
      'chatSessionId': chatSessionId,
      'reportedUserName': reportedUserName,
      'timeOfReport': DateTime.now().toIso8601String(),
      'status': 'pending',
    });
  }

  /// Fetch all post IDs that a user has reported.
  Future<Set<String>> fetchUserReportedPostIds(String userId) async {
    final snapshot = await _db.ref('Reports').child('Posts').get();
    final reportedIds = <String>{};

    if (snapshot.exists && snapshot.value != null) {
      final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
      for (final entry in map.entries) {
        try {
          final report = Map<dynamic, dynamic>.from(entry.value as Map);
          if (report['reportedBy'] == userId && report['postId'] != null) {
            reportedIds.add(report['postId'] as String);
          }
        } catch (_) {}
      }
    }

    return reportedIds;
  }

  /// Check whether a user has already rated a specific conversation session
  Future<bool> hasRatedSession({
    required String raterUserId,
    required String targetUserId,
    required String sessionId,
  }) async {
    final ratingKey = '${raterUserId}_$sessionId';
    final snap = await _db
        .ref('BehaviourRatings')
        .child(targetUserId)
        .child(ratingKey)
        .get();
    return snap.exists && snap.value != null;
  }

  /// Fetch behaviour rating for a user
  Future<BehaviourRatingModel> fetchBehaviourRating(String userId) async {
    try {
      final snap =
          await _db.ref('Users').child(userId).child('behaviourRating').get();
      if (snap.exists && snap.value != null) {
        return BehaviourRatingModel.fromJson(snap.value);
      }
    } catch (_) {}
    return const BehaviourRatingModel();
  }

  /// Submit behaviour feedback for a conversation peer.
  /// Prevents self-rating and duplicate submissions for the same session.
  Future<bool> submitBehaviourFeedback({
    required String raterUserId,
    required String targetUserId,
    required String sessionId,
    required double score, // 1.0 to 5.0
    required String tag, // 'respectful', 'engaging', 'neutral', 'disrespectful'
    String? feedback,
  }) async {
    if (raterUserId == targetUserId) {
      throw ArgumentError('Users cannot rate themselves');
    }

    final ratingKey = '${raterUserId}_$sessionId';
    final existingSnap = await _db
        .ref('BehaviourRatings')
        .child(targetUserId)
        .child(ratingKey)
        .get();

    if (existingSnap.exists && existingSnap.value != null) {
      return false; // Already rated this session
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    // 1. Save individual feedback record
    await _db
        .ref('BehaviourRatings')
        .child(targetUserId)
        .child(ratingKey)
        .set({
      'ratingId': ratingKey,
      'raterUserId': raterUserId,
      'targetUserId': targetUserId,
      'sessionId': sessionId,
      'score': score,
      'tag': tag,
      'feedback': feedback,
      'timestamp': now,
    });

    // 2. Atomically update aggregate rating on User object
    final userRatingRef =
        _db.ref('Users').child(targetUserId).child('behaviourRating');

    await userRatingRef.runTransaction((currentData) {
      if (currentData == null) {
        final newModel = BehaviourRatingModel(
          averageScore: score,
          totalRatings: 1,
          positiveRatings: score >= 4.0 ? 1 : 0,
          neutralRatings: (score >= 2.5 && score < 4.0) ? 1 : 0,
          negativeRatings: score < 2.5 ? 1 : 0,
          status: 'establishing',
          lastUpdated: now,
        );
        return Transaction.success(newModel.toJson());
      }

      final map = Map<dynamic, dynamic>.from(currentData as Map);
      final currentTotal = map['totalRatings'] as int? ?? 0;
      final currentAvg = (map['averageScore'] as num?)?.toDouble() ?? 5.0;
      final currentPos = map['positiveRatings'] as int? ?? 0;
      final currentNeu = map['neutralRatings'] as int? ?? 0;
      final currentNeg = map['negativeRatings'] as int? ?? 0;

      final newTotal = currentTotal + 1;
      final newAvg = ((currentAvg * currentTotal) + score) / newTotal;

      final updatedModel = BehaviourRatingModel(
        averageScore: double.parse(newAvg.toStringAsFixed(2)),
        totalRatings: newTotal,
        positiveRatings: currentPos + (score >= 4.0 ? 1 : 0),
        neutralRatings: currentNeu + ((score >= 2.5 && score < 4.0) ? 1 : 0),
        negativeRatings: currentNeg + (score < 2.5 ? 1 : 0),
        status: newTotal >= 3 ? 'active' : 'establishing',
        lastUpdated: now,
      );

      return Transaction.success(updatedModel.toJson());
    });

    return true;
  }
}
