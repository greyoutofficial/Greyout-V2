# Amygz Cloud Functions — Push Notifications

## Prerequisites
- Firebase Blaze plan (pay-as-you-go)
- Node.js 18+
- Firebase CLI: `npm install -g firebase-tools`

## Setup

```bash
# 1. Login to Firebase
firebase login

# 2. Navigate to this directory
cd cloud_functions

# 3. Install dependencies
npm install

# 4. Link to your Firebase project
firebase use amygz-6f6d3

# 5. Deploy
firebase deploy --only functions
```

## Functions Deployed

| Function | Trigger | Notification |
|---|---|---|
| `onNewConnectRequest` | `ConnectionRequests/{reqId}` created | "X wants to connect with you!" |
| `onConnectRequestAccepted` | `ConnectionRequests/{reqId}/requestStatus` → "accepted" | "X accepted your request!" |
| `onNewMessage` | `Sessions/{sid}/messages/{mid}` created | Shows sender name + message preview |
| `onVerificationStatusChange` | `Users/{uid}/verificationStatus` updated | Approved/Rejected notification |

## How It Works

Each function:
1. Reads the FCM token from `Users/{uid}/fcmToken`
2. Sends a push notification via Firebase Cloud Messaging
3. Saves a record to `Notifications/{uid}/{notifId}` for in-app display

## Client-Side Setup Required

In the Flutter app, uncomment the `🔶 BLAZE_PLACEHOLDER` sections in:
- `lib/services/notification_service.dart`
- `lib/main.dart`

And add these dependencies to `pubspec.yaml`:
```yaml
firebase_messaging: ^15.2.5
flutter_local_notifications: ^19.2.1
```

## Testing Locally

```bash
firebase emulators:start --only functions,database
```

