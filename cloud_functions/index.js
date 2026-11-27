// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// CLOUD FUNCTIONS â€” PLACEHOLDER SCAFFOLD
//
// These Cloud Functions need to be deployed to Firebase when you
// upgrade to the Blaze (pay-as-you-go) plan.
//
// SETUP INSTRUCTIONS:
//   1. Install Firebase CLI: npm install -g firebase-tools
//   2. Login: firebase login
//   3. Init functions: firebase init functions (choose JavaScript/TypeScript)
//   4. Copy this logic into functions/index.js
//   5. Deploy: firebase deploy --only functions
//
// REQUIRED ENVIRONMENT:
//   - Node.js 18+
//   - Firebase Blaze plan
//   - firebase-admin & firebase-functions packages
//
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

const db = admin.database();

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 1. SEND NOTIFICATION ON NEW CONNECT REQUEST
//
// Triggers when a new request is written to ConnectionRequests/{requestId}
// Sends a push notification to the receiver's device.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

exports.onNewConnectRequest = functions.database
  .ref("ConnectionRequests/{requestId}")
  .onCreate(async (snapshot, context) => {
    const { requestId } = context.params;
    const request = snapshot.val();
    const receiverId = request.receiverId;
    if (!receiverId) return null;

    // Get receiver's FCM token
    const tokenSnap = await db.ref(`Users/${receiverId}/fcmToken`).once("value");
    const fcmToken = tokenSnap.val();
    if (!fcmToken) {
      return null;
    }

    // Build notification
    const senderName = request.senderAnonymousName || "Someone";
    const message = {
      token: fcmToken,
      notification: {
        title: "New Connect Request",
        body: `${senderName} wants to connect with you!`,
      },
      data: {
        type: "connect_request",
        senderId: request.senderId || "",
        senderName: senderName,
        requestId: requestId,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    // Send push notification
    try {
      await admin.messaging().send(message);
    } catch (err) {
    }

    // Also save to Notifications node for in-app display
    const notifRef = db.ref(`Notifications/${receiverId}`).push();
    await notifRef.set({
      notificationId: notifRef.key,
      type: "connect_request",
      title: "New Connect Request",
      body: `${senderName} wants to connect with you!`,
      senderId: request.senderId || null,
      senderName: senderName,
      requestId: requestId,
      timestamp: admin.database.ServerValue.TIMESTAMP,
      isRead: false,
    });

    return null;
  });

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 2. SEND NOTIFICATION ON CONNECT REQUEST ACCEPTED
//
// Triggers when requestStatus changes to "accepted" in ConnectionRequests
// Notifies the original sender that their request was accepted.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

exports.onConnectRequestAccepted = functions.database
  .ref("ConnectionRequests/{requestId}/requestStatus")
  .onUpdate(async (change, context) => {
    const newStatus = change.after.val();
    if (newStatus !== "accepted") return null;

    const { requestId } = context.params;

    // Get the full request to find the receiver name
    const reqSnap = await db.ref(`ConnectionRequests/${requestId}`).once("value");
    const request = reqSnap.val();
    if (!request) return null;
    const senderId = request.senderId;
    if (!senderId) return null;

    // Get sender's FCM token
    const tokenSnap = await db.ref(`Users/${senderId}/fcmToken`).once("value");
    const fcmToken = tokenSnap.val();
    if (!fcmToken) return null;

    const receiverName = request.receiverAnonymousName || "Someone";
    const sessionId = request.sessionId || "";

    const message = {
      token: fcmToken,
      notification: {
        title: "Request Accepted!",
        body: `${receiverName} accepted your connect request. Start chatting!`,
      },
      data: {
        type: "connect_accepted",
        sessionId: sessionId,
        senderId: request.receiverId || "",
        senderName: receiverName,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    try {
      await admin.messaging().send(message);
    } catch (err) {
    }

    // Save to Notifications node
    const notifRef = db.ref(`Notifications/${senderId}`).push();
    await notifRef.set({
      notificationId: notifRef.key,
      type: "connect_accepted",
      title: "Request Accepted!",
      body: `${receiverName} accepted your connect request.`,
      senderId: request.receiverId || null,
      senderName: receiverName,
      sessionId: sessionId,
      timestamp: admin.database.ServerValue.TIMESTAMP,
      isRead: false,
    });

    return null;
  });

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 3. SEND NOTIFICATION ON NEW MESSAGE
//
// Triggers when a new message is added to Sessions/{sessionId}/messages
// Sends push to the OTHER user in the session.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

exports.onNewMessage = functions.database
  .ref("Sessions/{sessionId}/messages/{messageId}")
  .onCreate(async (snapshot, context) => {
    const { sessionId, messageId } = context.params;
    const message = snapshot.val();
    const senderId = message.senderId;

    // Get session to find the other user
    const sessionSnap = await db.ref(`Sessions/${sessionId}`).once("value");
    const session = sessionSnap.val();
    if (!session || !session.members) return null;

    // Find the other user
    const members = Array.isArray(session.members)
      ? session.members
      : Object.values(session.members);
    const receiverId = members.find((m) => m !== senderId);
    if (!receiverId) return null;

    // Check if receiver is currently in chat (don't send if they're active)
    const inChat = session.usersInChat?.[receiverId];
    if (inChat === true) return null; // User is looking at the chat already

    // Get receiver's FCM token
    const tokenSnap = await db.ref(`Users/${receiverId}/fcmToken`).once("value");
    const fcmToken = tokenSnap.val();
    if (!fcmToken) return null;

    // Get sender's name from session
    const senderName =
      session.membersToCharacterMap?.[senderId] || "Someone";
    const msgBody = message.textContent || "Sent a message";

    const notification = {
      token: fcmToken,
      notification: {
        title: senderName,
        body: msgBody.length > 100 ? msgBody.substring(0, 100) + "..." : msgBody,
      },
      data: {
        type: "message",
        sessionId: sessionId,
        senderId: senderId,
        senderName: senderName,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    try {
      await admin.messaging().send(notification);
    } catch (err) {
    }

    // Save to Notifications node
    const notifRef = db.ref(`Notifications/${receiverId}`).push();
    await notifRef.set({
      notificationId: notifRef.key,
      type: "message",
      title: senderName,
      body: msgBody.length > 80 ? msgBody.substring(0, 80) + "..." : msgBody,
      senderId: senderId,
      senderName: senderName,
      sessionId: sessionId,
      timestamp: admin.database.ServerValue.TIMESTAMP,
      isRead: false,
    });

    return null;
  });

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 4. SEND NOTIFICATION ON VERIFICATION STATUS CHANGE
//
// Triggers when verificationStatus changes in Users/{userId}
// Notifies the user when they're approved or rejected.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

exports.onVerificationStatusChange = functions.database
  .ref("Users/{userId}/verificationStatus")
  .onUpdate(async (change, context) => {
    const { userId } = context.params;
    const oldStatus = change.before.val();
    const newStatus = change.after.val();

    // Only notify on transitions to "approved" or "rejected"
    if (newStatus !== "approved" && newStatus !== "rejected") return null;
    if (oldStatus === newStatus) return null;

    // Get user's FCM token
    const tokenSnap = await db.ref(`Users/${userId}/fcmToken`).once("value");
    const fcmToken = tokenSnap.val();
    if (!fcmToken) return null;

    const isApproved = newStatus === "approved";
    const title = isApproved
      ? "Verification Approved! ðŸŽ‰"
      : "Verification Update";
    const body = isApproved
      ? "Your account has been verified. Welcome to the community!"
      : "Your verification was not approved. Please re-submit your documents.";
    const type = isApproved ? "verification_approved" : "verification_rejected";

    const message = {
      token: fcmToken,
      notification: { title, body },
      data: {
        type: type,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    try {
      await admin.messaging().send(message);
    } catch (err) {
    }

    // Save to Notifications node
    const notifRef = db.ref(`Notifications/${userId}`).push();
    await notifRef.set({
      notificationId: notifRef.key,
      type: type,
      title: title,
      body: body,
      timestamp: admin.database.ServerValue.TIMESTAMP,
      isRead: false,
    });

    return null;
  });
