# Amygz Notification Server

FCM push notification service for the Amygz Flutter app.  
Deployable to **Railway**, **Render**, or any Node.js hosting.

## Why This Exists

Firebase Cloud Functions require the **Blaze (pay-as-you-go)** plan.  
This server provides the same FCM notification sending capability and runs on **free tiers** of Railway or Render.

## Quick Start (Local Development)

```bash
# 1. Install dependencies
cd notification_server
npm install

# 2. Copy environment template
cp .env.example .env

# 3. Edit .env with your Firebase service account and API key
#    Get service account from: Firebase Console → Project Settings → Service Accounts

# 4. Run locally
npm run dev
```

## Deploy to Railway

1. Go to [railway.app](https://railway.app) and create a new project
2. Connect your GitHub repo (or deploy from CLI)
3. Set the **Root Directory** to `notification_server`
4. Add environment variables in Railway dashboard:
   - `FIREBASE_SERVICE_ACCOUNT_JSON` — Paste the entire service account JSON
   - `FIREBASE_DATABASE_URL` — `https://amygz-6f6d3-default-rtdb.firebaseio.com`
   - `API_KEY` — Generate with: `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`
5. Deploy! Railway will auto-detect the `Procfile`

## Deploy to Render

1. Go to [render.com](https://render.com) and create a new **Web Service**
2. Connect your GitHub repo
3. Set **Root Directory** to `notification_server`
4. Set **Build Command** to `npm install`
5. Set **Start Command** to `node server.js`
6. Add the same environment variables as above
7. Deploy!

## API Endpoints

All endpoints require the `x-api-key` header (unless `API_KEY` env var is not set).

### Health Check
```
GET /health
```

### Send Message Notification
```
POST /api/notify/message
Content-Type: application/json
x-api-key: your_api_key

{
  "senderId": "uid_123",
  "senderName": "Shadow Wolf",
  "receiverId": "uid_456",
  "sessionId": "heart_abc123",
  "messageBody": "Hey, how are you?"
}
```

### Send Connect Request Notification
```
POST /api/notify/connect
Content-Type: application/json
x-api-key: your_api_key

{
  "senderId": "uid_123",
  "senderName": "Shadow Wolf",
  "receiverId": "uid_456",
  "requestId": "req_789"
}
```

### Send Connect Accepted Notification
```
POST /api/notify/accepted
Content-Type: application/json
x-api-key: your_api_key

{
  "senderId": "uid_123",
  "receiverName": "Mystic Fox",
  "receiverId": "uid_456",
  "sessionId": "heart_abc123"
}
```

### Send Verification Notification
```
POST /api/notify/verification
Content-Type: application/json
x-api-key: your_api_key

{
  "userId": "uid_123",
  "status": "approved"
}
```

### Send Custom Notification
```
POST /api/notify/custom
Content-Type: application/json
x-api-key: your_api_key

{
  "userId": "uid_123",
  "title": "🎉 Welcome!",
  "body": "You've earned a new badge!",
  "data": { "type": "badge", "badgeId": "first_post" }
}
```

## Optional: RTDB Listener Mode

The server can also listen to Firebase Realtime Database changes and send notifications automatically (like Cloud Functions triggers). To enable:

1. Open `server.js`
2. Uncomment `startRealtimeListeners();` near the bottom
3. Restart the server

> ⚠️ This uses persistent RTDB connections and will increase bandwidth usage.

## Security

- API key authentication on all `/api/*` routes
- Rate limiting (100 req/min per IP)
- Helmet security headers
- CORS enabled
- Service account key stays server-side only (never in the Flutter app)
