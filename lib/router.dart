import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'services/guest_helper.dart';
import 'screens/main_shell.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/auth/tutorial_screen.dart';
import 'screens/auth/create_profile_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/upload_document_screen.dart';
import 'screens/auth/email_verification_screen.dart';
import 'screens/auth/pending_verification_screen.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/auth/guidelines_screen.dart';
import 'screens/auth/terms_screen.dart';
import 'screens/auth/privacy_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/home/add_post_screen.dart';
import 'screens/home/post_view_screen.dart';
import 'screens/profile/my_posts_screen.dart';
import 'screens/vent/vent_out_screen.dart';
import 'screens/connect/connect_screen.dart';
import 'screens/connect/search_by_name_screen.dart';
import 'screens/connect/create_community_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/public_profile_screen.dart';
import 'screens/profile/rank_map_screen.dart';
import 'screens/heart/heart_screen.dart';
import 'screens/heart/atrium_survey_screen.dart';
import 'screens/chat/dating_chat_screen.dart';
import 'screens/chat/group_chat_screen.dart';
import 'screens/chat/group_info_screen.dart';
import 'screens/profile/settings_screen.dart';
import 'screens/profile/notifications_screen.dart';
import 'screens/profile/sent_requests_screen.dart';
import 'screens/profile/session_history_screen.dart';
import 'screens/profile/about_screen.dart';
import 'screens/profile/privacy_screen.dart' as profile_privacy;

/// Navigation configuration mapping from Android nav graph
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Notifies GoRouter whenever Firebase Auth state changes.
class _AuthRefreshNotifier extends ChangeNotifier {
  StreamSubscription<User?>? _sub;
  _AuthRefreshNotifier() {
    try {
      _sub = FirebaseAuth.instance.authStateChanges().listen((_) => notifyListeners());
    } catch (_) {}
  }
  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final _authRefreshNotifier = _AuthRefreshNotifier();

const _guestAllowedPaths = <String>{
  '/',
  '/vent',
  '/about',
  '/rank-map',
  '/settings-privacy',
};

bool _isGuestAllowedPath(String location) {
  if (_guestAllowedPaths.contains(location)) return true;
  if (location.startsWith('/post/')) return true;
  if (location.startsWith('/public-profile/')) return true;
  return false;
}

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  refreshListenable: _authRefreshNotifier,
  redirect: (context, state) async {
    final loc = state.matchedLocation;
    if (loc == '/splash' || loc.startsWith('/auth')) {
      return null;
    }

    User? user;
    try {
      user = FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null; // Allow widget tests without Firebase initialized
    }

    if (user != null) return null;

    final isGuest = await GuestHelper.isGuest();
    if (isGuest && _isGuestAllowedPath(loc)) {
      return null;
    }

    return '/auth';
  },
  routes: [
    // ─── Splash ──────────────────────────────────────────────────
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),

    // ─── Auth Flow ───────────────────────────────────────────────
    GoRoute(
      path: '/auth',
      builder: (context, state) => const AuthScreen(),
      routes: [
        GoRoute(
          path: 'forgot-password',
          builder: (context, state) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: 'create-profile',
          builder: (context, state) => const CreateProfileScreen(),
        ),
        GoRoute(
          path: 'upload-document',
          builder: (context, state) => const UploadDocumentScreen(),
        ),
        GoRoute(
          path: 'pending-verification',
          builder: (context, state) => const PendingVerificationScreen(),
        ),
        GoRoute(
          path: 'email-verification',
          builder: (context, state) => const EmailVerificationScreen(),
        ),
        GoRoute(
          path: 'welcome',
          builder: (context, state) => const WelcomeScreen(),
        ),
        GoRoute(
          path: 'guidelines',
          builder: (context, state) => const GuidelinesScreen(),
        ),
        GoRoute(
          path: 'terms',
          builder: (context, state) => const TermsScreen(),
        ),
        GoRoute(
          path: 'privacy',
          builder: (context, state) => const PrivacyScreen(),
        ),
      ],
    ),

    // ─── Tutorial Flow ───────────────────────────────────────────
    GoRoute(
      path: '/tutorial',
      builder: (context, state) => const TutorialScreen(),
    ),

    // ─── Main Shell with Bottom Nav ──────────────────────────────
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) => MainShell(child: child),
      routes: [
         GoRoute(
          path: '/',
          pageBuilder: (context, state) => CustomTransitionPage(
            child: const HomeScreen(),
            transitionsBuilder: _fadeSlideIn,
          ),
        ),
        GoRoute(
          path: '/vent',
          pageBuilder: (context, state) => CustomTransitionPage(
            child: const VentOutScreen(),
            transitionsBuilder: _fadeSlideIn,
          ),
        ),
        GoRoute(
          path: '/heart',
          pageBuilder: (context, state) => CustomTransitionPage(
            child: const HeartScreen(),
            transitionsBuilder: _fadeSlideIn,
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => CustomTransitionPage(
            child: const ProfileScreen(),
            transitionsBuilder: _fadeSlideIn,
          ),
        ),
      ],
    ),

    // ─── Full-screen Routes ──────────────────────────────────────
    GoRoute(
      path: '/upload-document',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const UploadDocumentScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/pending-verification',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const PendingVerificationScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/atrium-survey',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const AtriumSurveyScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/connect',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const ConnectScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/session-history',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const SessionHistoryScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/chat/:sessionId',
      pageBuilder: (context, state) {
        final sessionId = state.pathParameters['sessionId']!;
        return CustomTransitionPage(
          child: DatingChatScreen(sessionId: sessionId),
          transitionsBuilder: _scaleFadeIn,
        );
      },
    ),
    GoRoute(
      path: '/group-chat/:groupName',
      pageBuilder: (context, state) {
        final groupName = state.pathParameters['groupName']!;
        return CustomTransitionPage(
          child: GroupChatScreen(groupName: groupName),
          transitionsBuilder: _scaleFadeIn,
        );
      },
    ),
    GoRoute(
      path: '/add-post',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const AddPostScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const SettingsScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/my-posts',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const MyPostsScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/about',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const AboutScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/settings-privacy',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const profile_privacy.PrivacyScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const NotificationsScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/sent-requests',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const SentRequestsScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/post/:postId',
      pageBuilder: (context, state) {
        final postId = state.pathParameters['postId']!;
        return CustomTransitionPage(
          child: PostViewScreen(postId: postId),
          transitionsBuilder: _scaleFadeIn,
        );
      },
    ),
    GoRoute(
      path: '/public-profile/:userId',
      pageBuilder: (context, state) {
        final userId = state.pathParameters['userId']!;
        return CustomTransitionPage(
          child: PublicProfileScreen(userId: userId),
          transitionsBuilder: _scaleFadeIn,
        );
      },
    ),
    GoRoute(
      path: '/rank-map',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const RankMapScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/search-by-name',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const SearchByNameScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/create-community',
      pageBuilder: (context, state) => CustomTransitionPage(
        child: const CreateCommunityScreen(),
        transitionsBuilder: _scaleFadeIn,
      ),
    ),
    GoRoute(
      path: '/group-info/:groupId',
      pageBuilder: (context, state) {
        final groupId = state.pathParameters['groupId']!;
        return CustomTransitionPage(
          child: GroupInfoScreen(groupId: groupId),
          transitionsBuilder: _scaleFadeIn,
        );
      },
    ),
  ],
);

Widget _fadeSlideIn(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
    child: FadeTransition(opacity: animation, child: child),
  );
}

Widget _scaleFadeIn(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  return ScaleTransition(
    scale: Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
    ),
    child: FadeTransition(opacity: animation, child: child),
  );
}
