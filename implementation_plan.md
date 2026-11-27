# Amygz Android → Flutter Migration Plan

## Background

Migrate the existing **Amygz User Application** from native Android (Java/Kotlin) to Flutter. The app is an anonymous social platform for college students featuring:

- **Firebase Auth** (Email/Password) with a custom verification flow
- **Firebase Realtime Database** for all data storage
- **Cloudinary** for media uploads
- Anonymous posting, comments, likes
- HeartConnect (gender-matching anonymous chat)
- VentOut (unconstrained anonymous chat)
- Group chat (college-based)
- Session state machine (created → start → resume → paused → ended)
- Guest mode, onboarding, profile creation with avatars

---

## User Review Required

> [!IMPORTANT]
> **Flutter project location**: The new Flutter project will be created at `e:\Amygz_development_folder\amygz_flutter`. Is this directory acceptable?

> [!IMPORTANT]
> **Firebase configuration**: Your existing Firebase project (`amygz-6f6d3`) and Realtime Database will be reused. You'll need to register a new Flutter/Android app in the Firebase console and download the new `google-services.json`. Alternatively, we can keep the same package name (`com.example.user_application`) to reuse the existing `google-services.json`.

> [!WARNING]
> **Cloudinary SDK**: The Flutter equivalent is the `cloudinary_flutter` + `cloudinary_url_gen` packages. Your current cloud name (`drtlqqzzk`) and upload preset (`greyoutpreset`) will be reused.

> [!IMPORTANT]
> **iOS Support**: Flutter is cross-platform. Do you want iOS support enabled, or should we target Android-only?

---

## Proposed Changes

This migration is organized in **6 phases**, each building on the previous one.

---

### Phase 1: Project Initialization & Core Setup

#### [NEW] `amygz_flutter/` — Flutter project root

- Initialize Flutter project with `flutter create` using package name `com.example.user_application`
- Configure `pubspec.yaml` with all required dependencies:
  - `firebase_core`, `firebase_auth`, `firebase_database`
  - `cloudinary_flutter`, `cloudinary_url_gen` (for media upload)
  - `go_router` (navigation)
  - `provider` (state management)
  - `cached_network_image` (image loading, replaces Glide)
  - `lottie` (animations)
  - `google_fonts` (typography)
  - `image_picker` (media selection)
  - `shared_preferences` (guest mode persistence)
  - `uuid` (ID generation)
  - `intl` (date formatting)
  - `flutter_animate` (micro-animations)
- Copy existing `google-services.json` into `android/app/`

---

### Phase 2: Data Models & Services

#### [NEW] `lib/models/` — All data models (1:1 migration from Kotlin/Java)

| File | Source |
|------|--------|
| `user_model.dart` | `models/User.kt` |
| `post_model.dart` | `models/Post.kt` |
| `message_model.dart` | `models/Message.kt` |
| `session_model.dart` | `models/Session.kt` |
| `comment_model.dart` | `models/Comment.kt` |
| `reply_model.dart` | `models/Reply.kt` |
| `group_model.dart` | `models/Group.kt` |
| `report_model.dart` | `models/Report.kt` |
| `search_request_model.dart` | `models/SearchRequest.kt` |
| `session_history_model.dart` | `models/SessionHistoryModel.java` |

Each model will have `fromJson(Map)` and `toJson()` factory methods for Firebase serialization.

---

#### [NEW] `lib/services/` — Firebase & business logic services

| File | Maps to |
|------|---------|
| `auth_service.dart` | Firebase Auth (login, signup, verification flow) |
| `database_service.dart` | `Helper/AccessDatabase.kt` — CRUD operations for all nodes |
| `session_manager.dart` | `Helper/SessionManager.java` — Session lifecycle & connection requests |
| `guest_helper.dart` | `Helper/GuestHelper.java` — Guest mode using SharedPreferences |
| `cloudinary_service.dart` | Cloudinary upload (from `AddPostFragment`) |
| `presence_service.dart` | `MainActivity.setupPresenceSystem()` — online/offline tracking |

---

### Phase 3: Navigation & App Shell

#### [NEW] `lib/app.dart` — MaterialApp with GoRouter

- Dark theme matching existing Android styling
- Route definitions for all screens

#### [NEW] `lib/router.dart` — Navigation configuration

Route structure mapping from Android nav graph:

```
/splash → SplashScreen
/auth → AuthScreen (Login/Signup tabs)
/auth/forgot-password → ForgotPasswordScreen
/auth/create-profile → CreateProfileScreen
/auth/upload-document → UploadDocumentScreen
/auth/pending-verification → PendingVerificationScreen
/auth/welcome → WelcomeScreen
/auth/guidelines → GuidelinesScreen
/auth/privacy → PrivacyScreen
/ → MainShell (with bottom nav)
  ├── /home → HomeScreen (post feed)
  ├── /vent → VentOutScreen
  ├── /connect → ConnectScreen (groups)
  └── /profile → ProfileScreen
/heart → HeartScreen
/session-history → SessionHistoryScreen
/chat/:sessionId → DatingChatScreen
/group-chat/:groupId → GroupChatScreen
/add-post → AddPostScreen
/settings → SettingsScreen
/my-posts → MyPostsScreen
/notifications → NotificationsScreen
/sent-requests → SentRequestsScreen
/post/:postId → PostViewScreen
```

#### [NEW] `lib/screens/main_shell.dart` — Bottom navigation with 4 tabs + FAB

- Replicates `activity_main.xml` layout: Home, Vent, Connect, Me tabs
- Heart icon and History icon in top bar
- Swipe navigation between tabs
- Center FAB for Add Post

---

### Phase 4: Authentication Screens

#### [NEW] `lib/screens/auth/`

| File | Maps to |
|------|---------|
| `splash_screen.dart` | `SplashActivity.java` — Auth check + verification check + guest redirect |
| `auth_screen.dart` | `AuthenticationActivity.java` — Container for auth flow |
| `login_screen.dart` | `LoginFragment.java` — Email login with request verification fallback |
| `signup_screen.dart` | `SignupFragment.java` — Registration with college spinner from Firebase |
| `create_profile_screen.dart` | `CreateProfileActivity.java` — Avatar grid, anonymous name generator, gender, interests |
| `forgot_password_screen.dart` | `ForgotPasswordFragment.java` |
| `upload_document_screen.dart` | `UploadDocumentFragment.java` |
| `pending_verification_screen.dart` | `PendingVerificationFragment.java` |
| `welcome_screen.dart` | `WelcomeFragment.java` |
| `guidelines_screen.dart` | `GuidelinesFragment.java` |
| `privacy_screen.dart` | `BuiltForPrivacyFragment.java` |

**Key logic preserved:**
- Anonymous name generation: `bioAdjectives + bioNouns + random number`
- Avatar selection from asset grid
- College list fetch from `Colleges` Firebase node
- Verification status flow: signup → upload doc → pending → verified → create profile → main

---

### Phase 5: Main Feature Screens

#### [NEW] `lib/screens/home/`

| File | Maps to |
|------|---------|
| `home_screen.dart` | `HomeFragment.java` — Paginated post feed (6 per page) |
| `post_card.dart` | Post item widget (replaces `PostViewAdapter`) |
| `add_post_screen.dart` | `AddPostFragment.java` — Text + media posting with Cloudinary |
| `post_view_screen.dart` | `PostViewFragment.kt` — Full post with comments/replies |
| `my_posts_screen.dart` | `MyPostsFragment.java` |

---

#### [NEW] `lib/screens/chat/`

| File | Maps to |
|------|---------|
| `dating_chat_screen.dart` | `DatingChatFragment.java` — 1-on-1 session chat with state tracking |
| `group_chat_screen.dart` | `Fragment_Chat.java` — Group chat with pagination |
| `chat_bubble.dart` | Chat message widget (replaces `ChatAdapter`) |

**Key logic preserved:**
- Message pagination (150/30 per page)
- Real-time new message listener (`ChildEventListener` → `onChildAdded`)
- Session state display (Connected, Paused, Ended)
- Quit session confirmation dialog
- Read-only mode for history

---

#### [NEW] `lib/screens/heart/`

| File | Maps to |
|------|---------|
| `heart_screen.dart` | `HeartFragment.java` — Category selection + gender-filtered active users |

**Key logic preserved:**
- 6 categories with emoji icons
- Gender compatibility filter (Male↔Female)
- Connection request flow via `SessionManager`
- Auto-redirect to active session on open
- Listen for accepted session

---

#### [NEW] `lib/screens/vent/`

| File | Maps to |
|------|---------|
| `vent_out_screen.dart` | `VentOutFragment.java` — No category, no gender filter |

**Key logic preserved:**
- Same flow as Heart but without gender constraints
- Category = "General"
- Session prefix = "vent_"

---

#### [NEW] `lib/screens/connect/`

| File | Maps to |
|------|---------|
| `connect_screen.dart` | `ConnectFragment.java` — College groups list |
| `group_card.dart` | Group item widget |

---

#### [NEW] `lib/screens/profile/`

| File | Maps to |
|------|---------|
| `profile_screen.dart` | `ProfileFragment.java` — Avatar, bio, buttons |
| `settings_screen.dart` | `SettingsFragment.java` — Group select, logout |
| `notifications_screen.dart` | `NotificationsFragment.java` — Incoming requests |
| `sent_requests_screen.dart` | `SentRequestsFragment.java` — Outgoing requests |
| `session_history_screen.dart` | `SessionHistoryFragment.java` — VentOut/Heart toggle |

---

### Phase 6: Theming & Polish

#### [NEW] `lib/theme/`

| File | Purpose |
|------|---------|
| `app_theme.dart` | Dark theme with gradients, consistent with existing Android styling |
| `app_colors.dart` | Color palette (dark backgrounds, accent purples/pinks) |
| `app_text_styles.dart` | Typography using Google Fonts (Inter/Outfit) |

- Lottie loading animations
- Page transition animations (matching Android slide anims)
- Shimmer loading effects
- Micro-animations on buttons and cards

---

## Open Questions

> [!IMPORTANT]
> 1. **Project directory**: Is `e:\Amygz_development_folder\amygz_flutter` acceptable?
> 2. **iOS support**: Should we enable iOS, or Android-only?
> 3. **Package name**: Keep `com.example.user_application` to reuse Firebase config, or change it?
> 4. **Avatar assets**: The Android app loads avatars from `assets/avatars/` directory. Can you confirm these exist and share the path so we can copy them into the Flutter project?

---

## Verification Plan

### Automated Tests
- `flutter analyze` — no lint errors
- `flutter build apk --debug` — successful APK build

### Manual Verification
1. **Auth flow**: Splash → Login → Signup → Upload Document → Pending → Create Profile → Home
2. **Guest mode**: Login as guest → Feed visible, other tabs blocked
3. **Post feed**: Paginated load, "See More" functionality
4. **HeartConnect**: Category select → Load users → Send request → Chat
5. **VentOut**: Load users → Send request → Chat
6. **Group chat**: Select group → Send/receive messages
7. **Notifications**: Receive request → Accept → Session created → Navigate to chat
8. **Session History**: Toggle VentOut/Heart → View past sessions → Reconnect
9. **Profile**: View/edit bio, change avatar, settings, logout

### Estimated File Count
- **~35 Dart files** across models, services, screens, widgets, theme
- **~1,500–2,000 lines** of Dart code (condensed from ~5,000 lines Java/Kotlin)
