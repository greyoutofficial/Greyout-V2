// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// AMYGZ NOTIFICATION SERVER
//
// Express server that handles FCM push notification sending.
// Deploy to Railway, Render, or any Node.js hosting.
//
// Endpoints:
//   POST /api/notify/message        â€” New chat message notification
//   POST /api/notify/connect        â€” New connect request notification
//   POST /api/notify/accepted       â€” Connect request accepted notification
//   POST /api/notify/verification   â€” Verification status change notification
//   POST /api/notify/levelup        â€” Rank/level up notification
//   POST /api/notify/session-start  â€” Chat session started notification
//   POST /api/notify/custom         â€” Custom notification (generic)
//   POST /api/notify/broadcast      â€” Broadcast to all users
//   GET  /health                    â€” Health check
//
// Authentication: API key in x-api-key header
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

require("dotenv").config();

const express = require("express");
const cors = require("cors");
const helmet = require("helmet");
const rateLimit = require("express-rate-limit");
const admin = require("firebase-admin");
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// FIREBASE INITIALIZATION
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

function initializeFirebase() {
  const serviceAccountJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
  const databaseURL = process.env.FIREBASE_DATABASE_URL;

  if (!databaseURL) {
    process.exit(1);
  }

  let credential;
  if (serviceAccountJson) {
    // Option A: Service account JSON as environment variable
    try {
      const serviceAccount = JSON.parse(serviceAccountJson);
      credential = admin.credential.cert(serviceAccount);
    } catch (err) {
      process.exit(1);
    }
  } else if (process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    // Option B: Service account file path
    credential = admin.credential.applicationDefault();
  } else {
    process.exit(1);
  }

  admin.initializeApp({ credential, databaseURL });
}

initializeFirebase();

const db = admin.database();
const messaging = admin.messaging();

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// EXPRESS APP SETUP
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const app = express();
app.set('trust proxy' , 1);
// Security middleware
app.use(helmet());
app.use(cors());
app.use(express.json({ limit: "1mb" }));

// Rate limiting â€” 100 requests per minute per IP
const limiter = rateLimit({
  windowMs: 60 * 1000,
  max: 100,
  message: { success: false, error: "Too many requests, slow down" },
});
app.use("/api/", limiter);

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// API KEY AUTHENTICATION MIDDLEWARE
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const API_KEY = process.env.API_KEY;

function authenticateApiKey(req, res, next) {
  if (!API_KEY) {
    // If no API key is configured, skip auth (dev mode)
    return next();
  }

  const providedKey = req.headers["x-api-key"];
  if (!providedKey || providedKey !== API_KEY) {
    return res.status(401).json({ success: false, error: "Unauthorized: Invalid API key" });
  }
  next();
}

app.use("/api/", authenticateApiKey);

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// HELPER: Get user's FCM token from RTDB
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

async function getFcmToken(userId) {
  const snap = await db.ref(`Users/${userId}/fcmToken`).once("value");
  return snap.val();
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// HELPER: Resolve receiver userId from a session using sender's anonymous name
//
// The client sends sessionId + senderName (anonymous). The server looks up
// the session's membersToCharacterMap to find the OTHER participant's userId.
// This avoids leaking any user's Firebase UID to another user's device.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

async function resolveReceiverFromSession(sessionId, senderName) {
  const snap = await db.ref(`Sessions/${sessionId}`).once("value");
  if (!snap.exists()) return null;
  const session = snap.val();

  // membersToCharacterMap: { "uid1": "AnonName1", "uid2": "AnonName2" }
  const charMap = session.membersToCharacterMap;
  if (!charMap) return null;

  for (const [uid, anonName] of Object.entries(charMap)) {
    if (anonName !== senderName) {
      return { receiverId: uid, receiverName: anonName };
    }
  }
  return null;
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// HELPER: Resolve userId from anonymousName by scanning Users node
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

async function resolveUserIdByAnonymousName(anonymousName) {
  const snap = await db.ref("Users").orderByChild("anonymousName").equalTo(anonymousName).limitToFirst(1).once("value");
  if (!snap.exists()) return null;
  const users = snap.val();
  return Object.keys(users)[0] || null;
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// HELPER: Send FCM message + save to Notifications node
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

async function sendPushAndSave(userId, fcmPayload, notificationData) {
  // 1. Send FCM push
  let pushResult = null;
  try {
    pushResult = await messaging.send(fcmPayload);
  } catch (err) {
    // Token might be expired/invalid â€” log but don't fail

    // Clean up invalid token
    if (
      err.code === "messaging/invalid-registration-token" ||
      err.code === "messaging/registration-token-not-registered"
    ) {
      await db.ref(`Users/${userId}/fcmToken`).remove();
    }
  }

  // 2. Save notification for the recipient user id.
  const notifRef = db.ref("Notifications").push();
  await notifRef.set({
    notificationId: notifRef.key,
    intendedFor: userId,
    ...notificationData,
    timestamp: admin.database.ServerValue.TIMESTAMP,
    isRead: false,
  });

  return pushResult;
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// HEALTH CHECK
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.get("/health", (req, res) => {
  res.json({
    status: "ok",
    service: "amygz-notification-server",
    timestamp: new Date().toISOString(),
  });
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 1. NEW MESSAGE NOTIFICATION
//
// POST /api/notify/message
// Body: { senderId, senderName, receiverId, sessionId, messageBody }
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/message", async (req, res) => {
  try {
    const { senderName, sessionId, messageBody } = req.body;

    if (!senderName || !sessionId) {
      return res.status(400).json({ success: false, error: "Missing required fields: senderName, sessionId" });
    }

    // Resolve receiver from session (no UIDs from client)
    const peer = await resolveReceiverFromSession(sessionId, senderName);
    if (!peer) {
      return res.json({ success: true, skipped: true, reason: "Could not resolve receiver from session" });
    }
    const receiverId = peer.receiverId;

    // Check if receiver is currently in the chat (don't send if active)

    // Get receiver's FCM token
    const fcmToken = await getFcmToken(receiverId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const displayName = senderName || "Someone";
    const msgBody = messageBody || "Sent a message";
    const truncatedBody = msgBody.length > 100 ? msgBody.substring(0, 100) + "..." : msgBody;

    const fcmPayload = {
      token: fcmToken,
      notification: {
        title: displayName,
        body: truncatedBody,
      },
      data: {
        type: "message",
        sessionId: sessionId,
        senderName: displayName,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(receiverId, fcmPayload, {
      type: "message",
      title: displayName,
      body: truncatedBody,
      senderName: displayName,
      sessionId,
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 2. NEW CONNECT REQUEST NOTIFICATION
//
// POST /api/notify/connect
// Body: { senderId, senderName, receiverId, requestId }
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/connect", async (req, res) => {
  try {
    const { senderId, senderName, receiverId, requestId } = req.body;

    if (!senderId || !receiverId || !requestId) {
      return res.status(400).json({ success: false, error: "Missing required fields" });
    }

    const fcmToken = await getFcmToken(receiverId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const displayName = senderName || "Someone";

    const fcmPayload = {
      token: fcmToken,
      notification: {
        title: "New Connect Request",
        body: `${displayName} wants to connect with you!`,
      },
      data: {
        type: "connect_request",
        senderId: senderId,
        senderName: displayName,
        requestId: requestId,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(receiverId, fcmPayload, {
      type: "connect_request",
      title: "New Connect Request",
      body: `${displayName} wants to connect with you!`,
      senderId,
      senderName: displayName,
      requestId,
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 3. CONNECT REQUEST ACCEPTED NOTIFICATION
//
// POST /api/notify/accepted
// Body: { senderId, receiverName, receiverId, sessionId }
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/accepted", async (req, res) => {
  try {
    const { senderId, receiverName, receiverId, sessionId } = req.body;

    if (!senderId || !receiverId) {
      return res.status(400).json({ success: false, error: "Missing required fields" });
    }

    // Notify the ORIGINAL sender that their request was accepted
    const fcmToken = await getFcmToken(senderId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const displayName = receiverName || "Someone";

    const fcmPayload = {
      token: fcmToken,
      notification: {
        title: "Request Accepted!",
        body: `${displayName} accepted your connect request. Start chatting!`,
      },
      data: {
        type: "connect_accepted",
        sessionId: sessionId || "",
        senderId: receiverId,
        senderName: displayName,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(senderId, fcmPayload, {
      type: "connect_accepted",
      title: "Request Accepted!",
      body: `${displayName} accepted your connect request.`,
      senderId: receiverId,
      senderName: displayName,
      sessionId: sessionId || null,
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 4. VERIFICATION STATUS CHANGE NOTIFICATION
//
// POST /api/notify/verification
// Body: { userId, status } â€” status: "approved" or "rejected"
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/verification", async (req, res) => {
  try {
    const { userId, status } = req.body;

    if (!userId || !status) {
      return res.status(400).json({ success: false, error: "Missing required fields" });
    }

    const fcmToken = await getFcmToken(userId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const isApproved = status === "approved";
    const title = isApproved ? "Verification Approved! ðŸŽ‰" : "Verification Update";
    const body = isApproved
      ? "Your account has been verified. Welcome to the community!"
      : "Your verification was not approved. Please re-submit your documents.";
    const type = isApproved ? "verification_approved" : "verification_rejected";

    const fcmPayload = {
      token: fcmToken,
      notification: { title, body },
      data: {
        type,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(userId, fcmPayload, { type, title, body });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 5. LEVEL UP / RANK CHANGE NOTIFICATION
//
// POST /api/notify/levelup
// Body: { userId, newRank, oldRank }
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/levelup", async (req, res) => {
  try {
    const { userId, newRank, oldRank } = req.body;

    if (!userId || !newRank) {
      return res.status(400).json({ success: false, error: "Missing required fields: userId, newRank" });
    }

    const fcmToken = await getFcmToken(userId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const title = `ðŸŽ‰ Rank Up: ${newRank}!`;
    const body = oldRank
      ? `You've ascended from ${oldRank} to ${newRank}. Keep going!`
      : `You've reached the rank of ${newRank}. Keep going!`;

    const fcmPayload = {
      token: fcmToken,
      notification: { title, body },
      data: {
        type: "level_up",
        newRank: newRank,
        oldRank: oldRank || "",
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(userId, fcmPayload, {
      type: "level_up",
      title,
      body,
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 6. SESSION STARTED NOTIFICATION
//
// POST /api/notify/session-start
// Body: { userId, partnerName, sessionId }
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/session-start", async (req, res) => {
  try {
    const { userId, partnerName, sessionId } = req.body;

    if (!userId || !sessionId) {
      return res.status(400).json({ success: false, error: "Missing required fields: userId, sessionId" });
    }

    const fcmToken = await getFcmToken(userId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const displayName = partnerName || "Someone";

    const fcmPayload = {
      token: fcmToken,
      notification: {
        title: "Chat Session Started! ðŸ’¬",
        body: `Your session with ${displayName} has started. Jump in!`,
      },
      data: {
        type: "session_start",
        sessionId: sessionId,
        partnerName: displayName,
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(userId, fcmPayload, {
      type: "session_start",
      title: "Chat Session Started! ðŸ’¬",
      body: `Your session with ${displayName} has started.`,
      sessionId,
      senderName: displayName,
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post("/api/notify/custom", async (req, res) => {
  try {
    const { userId, title, body, data } = req.body;

    if (!userId || !title || !body) {
      return res.status(400).json({ success: false, error: "Missing required fields: userId, title, body" });
    }

    const fcmToken = await getFcmToken(userId);
    if (!fcmToken) {
      return res.json({ success: true, skipped: true, reason: "No FCM token" });
    }

    const fcmPayload = {
      token: fcmToken,
      notification: { title, body },
      data: {
        type: "custom",
        ...(data || {}),
        click_action: "FLUTTER_NOTIFICATION_CLICK",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "amygz_channel_v2",
          icon: "@mipmap/ic_launcher",
        },
      },
    };

    await sendPushAndSave(userId, fcmPayload, {
      type: "custom",
      title,
      body,
      ...(data || {}),
    });

    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post("/api/notify/group", async (req, res) => {
  try {
    const { groupId, title, body, data, excludeUserIds } = req.body;

    if (!groupId || !title || !body) {
      return res.status(400).json({ success: false, error: "Missing required fields: groupId, title, body" });
    }

    const groupSnap = await db.ref(`Groups/${groupId}`).get();
    if (!groupSnap.exists()) {
      return res.status(404).json({ success: false, error: "Group not found" });
    }

    const groupValue = groupSnap.val();
    let members = [];
    if (Array.isArray(groupValue.members)) {
      members = groupValue.members;
    } else if (groupValue.members && typeof groupValue.members === 'object') {
      members = Object.keys(groupValue.members);
    }

    const exclude = new Set(Array.isArray(excludeUserIds) ? excludeUserIds : []);
    const userIds = members.filter((userId) => userId && !exclude.has(userId));

    if (userIds.length === 0) {
      return res.json({ success: true, skipped: true, message: "No group members to notify" });
    }

    let sent = 0;
    let skipped = 0;
    let failed = 0;

    await Promise.all(userIds.map(async (userId) => {
      try {
        // Skip if user has muted this group
        const muteSnap = await db.ref(`Users/${userId}/mutedGroups/${groupId}`).once("value");
        if (muteSnap.exists() && muteSnap.val() === true) {
          skipped++;
          return;
        }
        const fcmToken = await getFcmToken(userId);
        if (!fcmToken) {
          skipped++;
          return;
        }

        const fcmPayload = {
          token: fcmToken,
          notification: { title, body },
          data: {
            type: "group_activity",
            groupId,
            ...(data || {}),
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
          android: {
            priority: "high",
            notification: {
              channelId: "amygz_channel_v2",
              icon: "@mipmap/ic_launcher",
            },
          },
        };

        await sendPushAndSave(userId, fcmPayload, {
          type: "group_activity",
          title,
          body,
          groupId,
          ...(data || {}),
        });
        sent++;
      } catch (err) {
        failed++;
      }
    }));

    res.json({
      success: true,
      groupId,
      totalMembers: userIds.length,
      sent,
      skipped,
      failed,
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 8. BROADCAST NOTIFICATION TO ALL USERS
//
// POST /api/notify/broadcast
// Body: { title, body, data? }
//
// Iterates over ALL users in the Users node, sends FCM push to each
// that has an fcmToken, and saves a notification record for every user
// so it appears in their in-app notifications list.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

app.post("/api/notify/broadcast", async (req, res) => {
  try {
    const { title, body, data } = req.body;

    if (!title || !body) {
      return res.status(400).json({ success: false, error: "Missing required fields: title, body" });
    }

    // fetch all users
    const usersSnap = await db.ref("Users").once("value");
    if (!usersSnap.exists()) {
      return res.json({ success: true, sent: 0, saved: 0, message: "No users found" });
    }

    const usersMap = usersSnap.val();
    const userIds = Object.keys(usersMap);

    let pushSent = 0;
    let pushFailed = 0;
    let saved = 0;

    // Process users in parallel batches of 20
    const BATCH_SIZE = 20;
    for (let i = 0; i < userIds.length; i += BATCH_SIZE) {
      const batch = userIds.slice(i, i + BATCH_SIZE);

      await Promise.all(
        batch.map(async (userId) => {
          const userData = usersMap[userId];
          const anonymousName = userData?.anonymousName || userId;
          const fcmToken = userData?.fcmToken;

          // Save notification to RTDB (every user gets one)
          try {
            const notifRef = db.ref("Notifications").push();
            await notifRef.set({
              notificationId: notifRef.key,
              type: "broadcast",
              title,
              body,
              intendedFor: userId,
              timestamp: admin.database.ServerValue.TIMESTAMP,
              isRead: false,
              ...(data || {}),
            });
            saved++;
          } catch (err) {
          }

          // Send FCM push (only if user has a token)
          if (fcmToken) {
            try {
              await messaging.send({
                token: fcmToken,
                notification: { title, body },
                data: {
                  type: "broadcast",
                  ...(data || {}),
                  click_action: "FLUTTER_NOTIFICATION_CLICK",
                },
                android: {
                  priority: "high",
                  notification: {
                    channelId: "amygz_channel_v2",
                    icon: "@mipmap/ic_launcher",
                  },
                },
              });
              pushSent++;
            } catch (err) {
              pushFailed++;
              if (
                err.code === "messaging/invalid-registration-token" ||
                err.code === "messaging/registration-token-not-registered"
              ) {
                await db.ref(`Users/${userId}/fcmToken`).remove();
              }
            }
          }
        })
      );
    }


    res.json({
      success: true,
      totalUsers: userIds.length,
      pushSent,
      pushFailed,
      saved,
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// 6. RTDB LISTENER MODE (Optional â€” auto-triggers on DB changes)
//
// Listens to key RTDB paths and sends notifications automatically.
// This replaces Cloud Functions triggers when running on Railway/Render.
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

function startRealtimeListeners() {

  // â”€â”€ Listen for new connect requests â”€â”€
  const connectionRequestsRef = db.ref("ConnectionRequests");
  connectionRequestsRef.on("child_added", async (requestSnap) => {
      const request = requestSnap.val();
      if (!request || !request.senderId || !request.receiverId) return;
      const receiverId = request.receiverId;

      // Only process recent requests (within last 30 seconds)
      const requestTime = request.timestamp || 0;
      const now = Date.now();
      if (now - requestTime > 30000) return;

      const fcmToken = await getFcmToken(receiverId);
      if (!fcmToken) return;

      const senderName = request.senderAnonymousName || "Someone";

      try {
        await messaging.send({
          token: fcmToken,
          notification: {
            title: "New Connect Request",
            body: `${senderName} wants to connect with you!`,
          },
          data: {
            type: "connect_request",
            senderId: request.senderId || "",
            senderName: senderName,
            requestId: requestSnap.key,
            click_action: "FLUTTER_NOTIFICATION_CLICK",
          },
          android: {
            priority: "high",
            notification: {
              channelId: "amygz_channel_v2",
              icon: "@mipmap/ic_launcher",
            },
          },
        });
      } catch (err) {
      }
  });

}

// Uncomment the line below to enable automatic RTDB-triggered notifications.
// This is useful if you want the server to act like Cloud Functions triggers.
// Note: This uses persistent connections and will increase bandwidth usage.
//
// startRealtimeListeners();

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// START SERVER
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const PORT = process.env.PORT || 3000;

app.listen(PORT, () => {
  // Server started
});
