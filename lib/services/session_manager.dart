import 'package:firebase_database/firebase_database.dart';
import 'package:uuid/uuid.dart';
import '../models/search_request_model.dart';
import '../models/session_model.dart';
import 'fcm_sender_service.dart';
import 'database_service.dart';

enum ConnectionRequestBlockReason {
  incomingRequestExists,
  outgoingRequestExists,
  sessionExists,
  userBanned,
}

class ConnectionRequestBlockedException implements Exception {
  final ConnectionRequestBlockReason reason;
  final SearchRequestModel? request;
  final SessionModel? session;
  final String? customMessage;

  ConnectionRequestBlockedException({
    required this.reason,
    this.request,
    this.session,
    this.customMessage,
  });

  @override
  String toString() => 'ConnectionRequestBlockedException($reason, $customMessage)';
}

/// Mirrors: com.greyout.app.Helper.SessionManager
/// Handles session lifecycle and state transitions.
///
/// Session States:
/// - created: Initial state when connection request is accepted
/// - start: Session actively starts, users can chat
/// - resume: Session resumes from pause
/// - paused: One user quit (can resume)
/// - ended: Both users quit or session explicitly ended
class SessionManager {
  static const _uuid = Uuid();
  static const int staleSessionMillis = 2 * 60 * 1000;
  final FirebaseDatabase _db = FirebaseDatabase.instance;

  static String connectionPairKey(String firstUserId, String secondUserId) {
    final members = [firstUserId, secondUserId]..sort();
    return '${members[0]}_${members[1]}';
  }

  static List<String> connectionMembers(
    String firstUserId,
    String secondUserId,
  ) {
    return [firstUserId, secondUserId]..sort();
  }

  /// Create a new session from accepted connection request
  SessionModel createSessionFromRequest(
    SearchRequestModel request,
    String receiverId,
    String receiverAnonymousName,
  ) {
    final prefix = request.fragmentType == 'HEART' ? 'heart_' : 'vent_';
    final sessionId = '$prefix${_uuid.v4()}';

    return SessionModel(
      sessionId: sessionId,
      sessionInitiatorId: request.senderId,
      sessionInitiatorAnonymousName: request.senderAnonymousName,
      receiverId: receiverId,
      receiverAnonymousName: receiverAnonymousName,
      category: request.category,
      sessionState: 'created',
      stateTimestamp: DateTime.now().millisecondsSinceEpoch,
      sessionStartTime: DateTime.now().millisecondsSinceEpoch,
      isConnectionRequest: true,
      members: [request.senderId!, receiverId],
      membersToCharacterMap: {
        request.senderId!: request.senderAnonymousName ?? '',
        receiverId: receiverAnonymousName,
      },
      usersInChat: {request.senderId!: true, receiverId: true},
      isActive: true,
    );
  }

  /// Create a session directly between two users (simplified flow)
  SessionModel createDirectSession({
    required String myUserId,
    required String myAnonymousName,
    required String peerUserId,
    required String peerAnonymousName,
    required String category,
    required String fragmentType,
  }) {
    final prefix = fragmentType == 'HEART' ? 'heart_' : 'vent_';
    final sessionId = '$prefix${_uuid.v4()}';

    return SessionModel(
      sessionId: sessionId,
      sessionInitiatorId: myUserId,
      sessionInitiatorAnonymousName: myAnonymousName,
      receiverId: peerUserId,
      receiverAnonymousName: peerAnonymousName,
      category: category,
      sessionState: 'start',
      stateTimestamp: DateTime.now().millisecondsSinceEpoch,
      sessionStartTime: DateTime.now().millisecondsSinceEpoch,
      isConnectionRequest: false,
      members: [myUserId, peerUserId],
      membersToCharacterMap: {
        myUserId: myAnonymousName,
        peerUserId: peerAnonymousName,
      },
      usersInChat: {myUserId: true, peerUserId: true},
      isActive: true,
    );
  }

  /// Transition session from "created" to "start"
  Future<void> transitionToStart(String sessionId) async {
    final sessionRef = _db.ref('Sessions').child(sessionId);
    await sessionRef.update({
      'sessionState': 'start',
      'isActive': true,
      'whoWantsToConnect': null,
      'restartRequestMessage': null,
      'stateTimestamp': ServerValue.timestamp,
    });
  }

  /// Transition session from "paused" to "resume"
  Future<void> transitionToResume(String sessionId) async {
    final sessionRef = _db.ref('Sessions').child(sessionId);
    final snapshot = await sessionRef.get();
    final updates = <String, dynamic>{
      'sessionState': 'resume',
      'isActive': true,
      'whoWantsToConnect': null,
      'restartRequestMessage': null,
      'stateTimestamp': ServerValue.timestamp,
    };
    if (snapshot.exists && snapshot.value != null) {
      final session = SessionModel.fromJson(
        Map<dynamic, dynamic>.from(snapshot.value as Map),
      );
      for (final member in session.members ?? <String>[]) {
        updates['usersInChat/$member'] = true;
        updates['lastLeftAt/$member'] = null;
      }
    }
    await sessionRef.update(updates);
  }

  Future<void> markUserInChat(String sessionId, String userId) async {
    final sessionRef = _db.ref('Sessions').child(sessionId);
    await sessionRef.update({
      'usersInChat/$userId': true,
      'lastLeftAt/$userId': null,
      'stateTimestamp': ServerValue.timestamp,
    });
  }

  /// Transition session to "paused" when one user temporarily leaves.
  Future<void> transitionToPaused(
    String sessionId,
    String userId, {
    bool explicitQuit = false,
  }) async {
    if (explicitQuit) {
      await transitionToEnded(sessionId);
      return;
    }
    final sessionRef = _db.ref('Sessions').child(sessionId);
    final stateSnapshot = await sessionRef.child('sessionState').get();
    final currentState = stateSnapshot.value as String?;
    if (currentState == 'start' || currentState == 'resume') {
      await sessionRef.update({
        'usersInChat/$userId': false,
        'lastLeftAt/$userId': ServerValue.timestamp,
        'sessionState': 'paused',
        'stateTimestamp': ServerValue.timestamp,
      });
    }
  }

  /// Transition session to "ended"
  Future<void> transitionToEnded(String sessionId) async {
    final sessionRef = _db.ref('Sessions').child(sessionId);
    await sessionRef.update({
      'sessionState': 'ended',
      'isActive': false,
      'whoWantsToConnect': null,
      'endTime': ServerValue.timestamp,
      'stateTimestamp': ServerValue.timestamp,
    });
  }

  Future<void> endIfStaleParticipant(String sessionId) async {
    final sessionRef = _db.ref('Sessions').child(sessionId);
    final snapshot = await sessionRef.get();
    if (!snapshot.exists || snapshot.value == null) return;
    final session = SessionModel.fromJson(
      Map<dynamic, dynamic>.from(snapshot.value as Map),
    );
    if (!session.isActive || session.sessionState == 'ended') return;

    final now = DateTime.now().millisecondsSinceEpoch;
    for (final entry in (session.lastLeftAt ?? <String, int>{}).entries) {
      final leftAt = entry.value;
      final inChat = session.usersInChat?[entry.key] ?? true;
      if (!inChat && now - leftAt >= staleSessionMillis) {
        await transitionToEnded(sessionId);
        return;
      }
    }
  }

  Future<SessionModel?> findExistingSessionBetween({
    required String firstUserId,
    required String secondUserId,
    required String fragmentType,
  }) async {
    final merged = <String, Map<dynamic, dynamic>>{};
    try {
      final results = await Future.wait([
        _db.ref('Sessions').orderByChild('sessionInitiatorId').equalTo(firstUserId).get(),
        _db.ref('Sessions').orderByChild('receiverId').equalTo(firstUserId).get(),
        _db.ref('Sessions').orderByChild('members/0').equalTo(firstUserId).get(),
        _db.ref('Sessions').orderByChild('members/1').equalTo(firstUserId).get(),
      ]);
      for (final snap in results) {
        if (snap.exists && snap.value != null) {
          final map = Map<dynamic, dynamic>.from(snap.value as Map);
          for (final entry in map.entries) {
            if (entry.value is Map) {
              merged[entry.key.toString()] =
                  Map<dynamic, dynamic>.from(entry.value as Map);
            }
          }
        }
      }
    } catch (_) {}

    if (merged.isEmpty) return null;

    SessionModel? newest;
    for (final entry in merged.entries) {
      try {
        final session = SessionModel.fromJson(entry.value);
        final members = session.members ?? <String>[];
        final hasBoth = (members.contains(firstUserId) && members.contains(secondUserId)) ||
            ((session.sessionInitiatorId == firstUserId && session.receiverId == secondUserId) ||
                (session.sessionInitiatorId == secondUserId && session.receiverId == firstUserId));
        if (session.sessionId == null || !hasBoth) {
          continue;
        }
        final newestTime =
            newest?.stateTimestamp ?? newest?.sessionStartTime ?? 0;
        final sessionTime =
            session.stateTimestamp ?? session.sessionStartTime ?? 0;
        if (newest == null || sessionTime > newestTime) {
          newest = session;
        }
      } catch (_) {}
    }
    return newest;
  }

  Future<SearchRequestModel?> findExistingConnectionRequestBetween({
    required String firstUserId,
    required String secondUserId,
  }) async {
    final pairKey = connectionPairKey(firstUserId, secondUserId);
    final snapshot = await _db.ref('ConnectionRequests').child(pairKey).get();
    if (!snapshot.exists || snapshot.value == null) return null;

    final request = SearchRequestModel.fromJson(
      Map<dynamic, dynamic>.from(snapshot.value as Map),
    );
    request.requestId ??= pairKey;
    request.memberPairKey ??= pairKey;
    request.members ??= connectionMembers(firstUserId, secondUserId);
    return request;
  }

  /// Send a connection request to another user
  Future<String> sendConnectionRequest({
    required String senderId,
    required String senderAnonymousName,
    required String senderGender,
    required String receiverId,
    required String receiverAnonymousName,
    required String category,
    required String fragmentType,
    String? requestMessage,
  }) async {
    final banStatus = await DatabaseService().checkBanStatus(senderId);
    if (banStatus.isBanned) {
      throw ConnectionRequestBlockedException(
        reason: ConnectionRequestBlockReason.userBanned,
        customMessage: banStatus.formattedMessage,
      );
    }

    final existingSession = await findExistingSessionBetween(
      firstUserId: senderId,
      secondUserId: receiverId,
      fragmentType: fragmentType,
    );

    if (existingSession?.sessionId != null) {
      throw ConnectionRequestBlockedException(
        reason: ConnectionRequestBlockReason.sessionExists,
        session: existingSession,
      );
    }

    final pairKey = connectionPairKey(senderId, receiverId);
    final members = connectionMembers(senderId, receiverId);
    final existingRequest = await findExistingConnectionRequestBetween(
      firstUserId: senderId,
      secondUserId: receiverId,
    );
    if (existingRequest != null && existingRequest.requestStatus == 'pending') {
      if (existingRequest.senderId == senderId) {
        FcmSenderService().sendConnectRequestNotification(
          senderId: senderId,
          senderName: senderAnonymousName,
          receiverId: receiverId,
          requestId: existingRequest.requestId ?? pairKey,
        );

        await _saveConnectRequestNotification(
          senderId: senderId,
          senderName: senderAnonymousName,
          receiverAnonymousName: receiverAnonymousName,
          receiverId: receiverId,
          requestId: existingRequest.requestId ?? pairKey,
          fragmentType: existingRequest.fragmentType ?? fragmentType,
        );

        throw ConnectionRequestBlockedException(
          reason: ConnectionRequestBlockReason.outgoingRequestExists,
          request: existingRequest,
        );
      }

      throw ConnectionRequestBlockedException(
        reason: ConnectionRequestBlockReason.incomingRequestExists,
        request: existingRequest,
      );
    }

    final request = SearchRequestModel(
      requestId: pairKey,
      memberPairKey: pairKey,
      members: members,
      senderId: senderId,
      senderAnonymousName: senderAnonymousName,
      senderGender: senderGender,
      receiverId: receiverId,
      receiverAnonymousName: receiverAnonymousName,
      category: category,
      fragmentType: fragmentType,
      requestStatus: 'pending',
      timestamp: DateTime.now().millisecondsSinceEpoch,
      statusTimestamp: DateTime.now().millisecondsSinceEpoch,
      sessionId: null,
      requestMessage: requestMessage?.trim().isEmpty == true
          ? null
          : requestMessage?.trim(),
      isActive: true,
    );

    final json = request.toJson();

    await _db.ref('ConnectionRequests').child(pairKey).set(json);

    // Send push notification to the receiver (non-blocking)
    FcmSenderService().sendConnectRequestNotification(
      senderId: senderId,
      senderName: senderAnonymousName,
      receiverId: receiverId,
      requestId: pairKey,
    );

    // Save notification to database for the receiver
    await _saveConnectRequestNotification(
      senderId: senderId,
      senderName: senderAnonymousName,
      receiverAnonymousName: receiverAnonymousName,
      receiverId: receiverId,
      requestId: pairKey,
      fragmentType: fragmentType,
    );

    return pairKey;
  }

  /// Save connect request notification to Firebase RTDB.
  ///
  /// Uses [receiverId] as `intendedFor` so the notifications screen can
  /// query notifications for the current Firebase user.
  Future<void> _saveConnectRequestNotification({
    required String senderId,
    required String senderName,
    required String receiverAnonymousName,
    required String receiverId,
    required String requestId,
    required String fragmentType,
  }) async {
    final notifRef = _db.ref('Notifications').child(receiverId).push();
    final notifId = notifRef.key;

    final notification = {
      'notificationId': notifId,
      'type': 'connect_request',
      'title': 'New Connection Request',
      'body': '$senderName wants to connect with you!',
      'intendedFor': receiverId,
      'senderId': senderId,
      'senderName': senderName,
      'requestId': requestId,
      'fragmentType': fragmentType,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'isRead': false,
    };

    await notifRef.set(notification);
  }

  /// Watch incoming requests for a user.
  Stream<List<SearchRequestModel>> watchIncomingRequests(String userId) {
    return _db
        .ref('ConnectionRequests')
        .orderByChild('receiverId')
        .equalTo(userId)
        .limitToLast(60)
        .onValue
        .map((event) {
          final list = <SearchRequestModel>[];
          if (event.snapshot.exists && event.snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            for (final entry in map.entries) {
              try {
                final request = SearchRequestModel.fromJson(
                  Map<dynamic, dynamic>.from(entry.value as Map),
                );
                request.requestId ??= entry.key.toString();
                request.memberPairKey ??= entry.key.toString();
                list.add(request);
              } catch (_) {}
            }
          }
          list.sort((a, b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0));
          return list;
        });
  }

  /// Watch sent requests for a user.
  Stream<List<SearchRequestModel>> watchSentRequests(String userId) {
    return _db
        .ref('ConnectionRequests')
        .orderByChild('senderId')
        .equalTo(userId)
        .limitToLast(60)
        .onValue
        .map((event) {
          final list = <SearchRequestModel>[];
          if (event.snapshot.exists && event.snapshot.value != null) {
            final map = Map<dynamic, dynamic>.from(event.snapshot.value as Map);
            for (final entry in map.entries) {
              try {
                final request = SearchRequestModel.fromJson(
                  Map<dynamic, dynamic>.from(entry.value as Map),
                );
                request.requestId ??= entry.key.toString();
                request.memberPairKey ??= entry.key.toString();
                list.add(request);
              } catch (_) {}
            }
          }
          list.sort((a, b) => (b.timestamp ?? 0).compareTo(a.timestamp ?? 0));
          return list;
        });
  }

  /// Get status display text for a session state
  static String getSessionStateDisplayText(String? sessionState) {
    switch (sessionState) {
      case 'created':
        return 'Connecting...';
      case 'start':
        return 'Connected';
      case 'resume':
        return 'Resumed';
      case 'paused':
        return 'Paused';
      case 'ended':
        return 'Ended';
      default:
        return 'Connecting...';
    }
  }
}
