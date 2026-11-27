// =============================================================================
//  grey_out_profile.dart
//  Grey Out — Profile Page (Mobile Only)
//
//  Usage:
//    Add to pubspec.yaml under flutter > fonts:
//      - family: Syne
//        fonts: [{ asset: fonts/Syne-Regular.ttf }, { asset: fonts/Syne-Bold.ttf },
//                { asset: fonts/Syne-ExtraBold.ttf }]
//      - family: DM Sans
//        fonts: [{ asset: fonts/DMSans-Light.ttf }, { asset: fonts/DMSans-Regular.ttf },
//                { asset: fonts/DMSans-Medium.ttf }]
//
//    Then navigate to:  Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage()));
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  STANDALONE ENTRY (remove if integrating into a larger app)
// ─────────────────────────────────────────────────────────────────────────────
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const _App());
}

class _App extends StatelessWidget {
  const _App();
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Grey Out',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: GoColor.bg,
        colorScheme: const ColorScheme.dark(
          surface: GoColor.void_,
          primary: GoColor.lav,
        ),
      ),
      home: const ProfilePage(),
    );
  }
}

// =============================================================================
//  COLORS
// =============================================================================
abstract class GoColor {
  static const Color bg    = Color(0xFF060610);
  static const Color void_ = Color(0xFF0D0D1A);
  static const Color s1    = Color(0xFF16162A);
  static const Color s2    = Color(0xFF1E1E35);
  static const Color s3    = Color(0xFF252540);
  static const Color g0    = Color(0xFFF5F5F6);
  static const Color g1    = Color(0xFFE2E2E6);
  static const Color g2    = Color(0xFFA8A8B3);
  static const Color g3    = Color(0xFF5C5C70);
  static const Color lav   = Color(0xFFC4B5FD);
  static const Color blue  = Color(0xFF7DD3FC);
  static const Color pink  = Color(0xFFF9A8D4);
  static const Color grn   = Color(0xFF6EE7B7);
}

// =============================================================================
//  TEXT HELPERS
// =============================================================================
abstract class GoText {
  static TextStyle syne({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = GoColor.g1,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'Syne',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle dm({
    double size = 13,
    FontWeight weight = FontWeight.w300,
    Color color = GoColor.g1,
    double? height,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: 'DM Sans',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );
}

// =============================================================================
//  STATE MODEL
// =============================================================================
class _ProfileState extends ChangeNotifier {
  int profileTab   = 0;
  String settingsTab = 'account';
  bool settingsOpen  = false;
  String matchPref   = 'same college only';

  // Privacy
  bool showCollege   = true;
  bool showStream    = true;
  bool onlineStatus  = true;
  bool readReceipts  = false;

  // Notifications
  bool notifFeed     = true;
  bool notifAtrium   = true;
  bool notifMhchat   = false;
  bool notifCredits  = true;
  bool notifStreaks   = true;
  bool notifDnd      = false;
  bool weeklyDigest  = true;
  bool featureAlerts = false;

  // App
  bool sounds        = true;
  bool haptics       = true;
  bool reduceMotion  = false;
  bool twoFa         = false;

  void setProfileTab(int i)     { profileTab   = i; notifyListeners(); }
  void setSettingsTab(String t) { settingsTab   = t; notifyListeners(); }
  void openSettings()           { settingsOpen  = true;  notifyListeners(); }
  void closeSettings()          { settingsOpen  = false; notifyListeners(); }
  void setMatchPref(String p)   { matchPref     = p; notifyListeners(); }

  void togglePrivacy(String key) {
    if (key == 'showCollege')  showCollege  = !showCollege;
    if (key == 'showStream')   showStream   = !showStream;
    if (key == 'onlineStatus') onlineStatus = !onlineStatus;
    if (key == 'readReceipts') readReceipts = !readReceipts;
    notifyListeners();
  }

  bool getPrivacy(String key) {
    if (key == 'showCollege')  return showCollege;
    if (key == 'showStream')   return showStream;
    if (key == 'onlineStatus') return onlineStatus;
    if (key == 'readReceipts') return readReceipts;
    return false;
  }

  void toggleNotif(String key) {
    if (key == 'feed')    notifFeed     = !notifFeed;
    if (key == 'atrium')  notifAtrium   = !notifAtrium;
    if (key == 'mhchat')  notifMhchat   = !notifMhchat;
    if (key == 'credits') notifCredits  = !notifCredits;
    if (key == 'streaks') notifStreaks   = !notifStreaks;
    if (key == 'dnd')     notifDnd      = !notifDnd;
    if (key == 'weekly')  weeklyDigest  = !weeklyDigest;
    if (key == 'feature') featureAlerts = !featureAlerts;
    notifyListeners();
  }

  bool getNotif(String key) {
    if (key == 'feed')    return notifFeed;
    if (key == 'atrium')  return notifAtrium;
    if (key == 'mhchat')  return notifMhchat;
    if (key == 'credits') return notifCredits;
    if (key == 'streaks') return notifStreaks;
    if (key == 'dnd')     return notifDnd;
    if (key == 'weekly')  return weeklyDigest;
    if (key == 'feature') return featureAlerts;
    return false;
  }

  void toggleApp(String key) {
    if (key == 'sounds')  sounds       = !sounds;
    if (key == 'haptics') haptics      = !haptics;
    if (key == 'motion')  reduceMotion = !reduceMotion;
    if (key == '2fa')     twoFa        = !twoFa;
    notifyListeners();
  }

  bool getApp(String key) {
    if (key == 'sounds')  return sounds;
    if (key == 'haptics') return haptics;
    if (key == 'motion')  return reduceMotion;
    if (key == '2fa')     return twoFa;
    return false;
  }
}

// =============================================================================
//  PROFILE PAGE
// =============================================================================
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage>
    with TickerProviderStateMixin {
  final _ProfileState _state = _ProfileState();

  late AnimationController _pulseCtrl;
  late AnimationController _heroCtrl;
  late Animation<double>   _pulseAnim;
  late Animation<double>   _heroFade;
  late Animation<Offset>   _heroSlide;

  @override
  void initState() {
    super.initState();

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);

    _heroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();

    _pulseAnim = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    _heroFade = CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut);

    _heroSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut));

    _state.addListener(() { if (mounted) setState(() {}); });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _heroCtrl.dispose();
    _state.dispose();
    super.dispose();
  }

  // ── BUILD ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GoColor.bg,
      body: Stack(
        children: [
          // Radial glow background
          Positioned(
            top: -60,
            left: 0,
            right: 0,
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topCenter,
                  radius: 0.9,
                  colors: [
                    GoColor.lav.withOpacity(0.07),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: Column(
              children: [
                // Scrollable top part
                Expanded(
                  child: Column(
                    children: [
                      _buildHero(),
                      _buildProfileTabs(),
                      Expanded(child: _buildTabBody()),
                    ],
                  ),
                ),

                // Wallet CTA
                _buildWalletButton(),

                // Bottom nav
                _buildBottomNav(),
              ],
            ),
          ),

          // Settings sheet
          if (_state.settingsOpen)
            _SettingsSheet(state: _state),
        ],
      ),
    );
  }

  // ── HERO ───────────────────────────────────────────────────────────────────
  Widget _buildHero() {
    return FadeTransition(
      opacity: _heroFade,
      child: SlideTransition(
        position: _heroSlide,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            children: [
              // Gear row
              Align(
                alignment: Alignment.centerRight,
                child: _GoIconButton(
                  onTap: _state.openSettings,
                  child: const Text('⚙️', style: TextStyle(fontSize: 14)),
                ),
              ),
              const SizedBox(height: 6),

              // Avatar with pulse
              AnimatedBuilder(
                animation: _pulseAnim,
                builder: (context, _) => _buildAvatar(),
              ),
              const SizedBox(height: 12),

              // Username
              ShaderMask(
                shaderCallback: (bounds) => const LinearGradient(
                  colors: [Colors.white, GoColor.lav],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ).createShader(bounds),
                child: Text(
                  'SilentFox42',
                  style: GoText.syne(
                    size: 22,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'VNIT Nagpur · CSE · anonymous · verified',
                style: GoText.dm(size: 11, color: GoColor.g3),
              ),
              const SizedBox(height: 16),

              // Stats row
              _buildStats(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Glow ring
          Container(
            width: 68 + _pulseAnim.value,
            height: 68 + _pulseAnim.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: GoColor.lav.withOpacity(
                    (0.3 - (_pulseAnim.value / 34)).clamp(0.0, 0.3),
                  ),
                  blurRadius: _pulseAnim.value * 1.5,
                  spreadRadius: 0,
                ),
              ],
            ),
          ),
          // Avatar
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A2A4A), Color(0xFF1A1A30)],
              ),
              border: Border.all(
                color: GoColor.lav.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: const Center(
              child: Text('🦊', style: TextStyle(fontSize: 32)),
            ),
          ),
          // Verified dot
          Positioned(
            bottom: 6,
            right: 5,
            child: Container(
              width: 19,
              height: 19,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: GoColor.grn,
                border: Border.all(color: GoColor.void_, width: 2),
              ),
              child: const Center(
                child: Text(
                  '✓',
                  style: TextStyle(
                    fontSize: 8,
                    color: Colors.black,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Container(
      decoration: BoxDecoration(
        color: GoColor.s1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          _StatCell(value: '12',  label: 'posts',   color: GoColor.g0),
          _StatCell(value: '142', label: 'credits', color: GoColor.lav),
          _StatCell(value: '18',  label: 'streak',  color: GoColor.pink),
          _StatCell(value: '3',   label: 'spaces',  color: GoColor.grn, last: true),
        ],
      ),
    );
  }

  // ── PROFILE TABS ───────────────────────────────────────────────────────────
  Widget _buildProfileTabs() {
    const tabs = ['rewards', 'offers', 'vibes'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _state.profileTab == i;
          return GestureDetector(
            onTap: () => _state.setProfileTab(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: active
                    ? GoColor.lav.withOpacity(0.1)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active
                      ? GoColor.lav.withOpacity(0.28)
                      : Colors.transparent,
                ),
              ),
              child: Text(
                tabs[i],
                style: GoText.dm(
                  size: 11,
                  color: active ? GoColor.lav : GoColor.g3,
                  weight:
                      active ? FontWeight.w500 : FontWeight.w300,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── TAB BODY ───────────────────────────────────────────────────────────────
  Widget _buildTabBody() {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: _tabContent(_state.profileTab),
    );
  }

  Widget _tabContent(int tab) {
    switch (tab) {
      case 0:  return _RewardsTab(key: const ValueKey('rewards'));
      case 1:  return _OffersTab(key: const ValueKey('offers'));
      default: return _VibesTab(key: const ValueKey('vibes'));
    }
  }

  // ── WALLET BUTTON ──────────────────────────────────────────────────────────
  Widget _buildWalletButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: GestureDetector(
        onTap: () {},
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [GoColor.lav, GoColor.blue],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: GoColor.lav.withOpacity(0.3),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              '💜  open wallet',
              style: GoText.syne(
                size: 13,
                weight: FontWeight.w800,
                color: const Color(0xFF0D0D1A),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── BOTTOM NAV ─────────────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      height: 72,
      decoration: BoxDecoration(
        color: const Color(0xF716162A),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: Row(
        children: [
          _NavItem(icon: '🏠', label: 'feed',    active: false),
          _NavItem(icon: '💫', label: 'atrium',  active: false),
          // FAB
          Expanded(
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [GoColor.lav, GoColor.blue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: GoColor.lav.withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '+',
                    style: TextStyle(
                      fontSize: 22,
                      color: Color(0xFF0D0D1A),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          _NavItem(icon: '🌐', label: 'spaces',  active: false),
          _NavItem(icon: '👤', label: 'profile', active: true),
        ],
      ),
    );
  }
}

// =============================================================================
//  REWARDS TAB
// =============================================================================
class _RewardsTab extends StatelessWidget {
  const _RewardsTab({super.key});

  static const _badges = [
    ['🥇', 'first post',      'posted your first grey'],
    ['💬', '10 reactions',    'got 10 reactions on a post'],
    ['🔗', 'first invite',    'invited someone to grey out'],
    ['🌐', 'community join',  'joined your first space'],
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        // Streak card
        _GoCard(
          child: Row(
            children: [
              const Text('🔥', style: TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('18-day streak',
                        style: GoText.syne(
                            size: 13,
                            weight: FontWeight.w700,
                            color: GoColor.g0)),
                    const SizedBox(height: 3),
                    Text('Post daily to keep it going',
                        style: GoText.dm(size: 10, color: GoColor.g3)),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: 0.6,
                        minHeight: 4,
                        backgroundColor: GoColor.s3,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            GoColor.lav),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Badges
        ..._badges.map(
          (b) => Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: _GoCard(
              child: Row(
                children: [
                  Text(b[0],
                      style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b[1],
                            style: GoText.syne(
                                size: 11,
                                weight: FontWeight.w600,
                                color: GoColor.g1)),
                        Text(b[2],
                            style:
                                GoText.dm(size: 9, color: GoColor.g3)),
                      ],
                    ),
                  ),
                  Text('✓ earned',
                      style: GoText.syne(
                          size: 9,
                          weight: FontWeight.w600,
                          color: GoColor.grn)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
//  OFFERS TAB
// =============================================================================
class _OffersTab extends StatelessWidget {
  const _OffersTab({super.key});

  static const _offers = [
    ['☕', 'Chai Point', '20% off on any order',         '20%',  '30 credits', 0xFF6EE7B7],
    ['🍕', "Domino's",  '₹100 off on orders above ₹400', '₹100', '50 credits', 0xFFF9A8D4],
    ['👗', 'Myntra',    '15% off for students',           '15%',  '40 credits', 0xFF7DD3FC],
    ['🎵', 'Spotify',   '3 months student plan',          'FREE', '100 credits',0xFFC4B5FD],
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: _offers.map((o) {
        final accentColor = Color(o[5] as int);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            decoration: BoxDecoration(
              color: GoColor.s1,
              borderRadius: BorderRadius.circular(16),
              border: Border(
                left: BorderSide(color: accentColor, width: 3),
                top: BorderSide(
                    color: Colors.white.withOpacity(0.04)),
                right: BorderSide(
                    color: Colors.white.withOpacity(0.04)),
                bottom: BorderSide(
                    color: Colors.white.withOpacity(0.04)),
              ),
            ),
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Text(o[0] as String,
                    style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o[1] as String,
                          style: GoText.dm(
                              size: 12,
                              weight: FontWeight.w500,
                              color: GoColor.g1)),
                      Text(o[2] as String,
                          style: GoText.dm(
                              size: 10, color: GoColor.g3)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(o[3] as String,
                        style: GoText.syne(
                            size: 14,
                            weight: FontWeight.w800,
                            color: accentColor)),
                    Text(o[4] as String,
                        style: GoText.dm(
                            size: 9, color: GoColor.g3)),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// =============================================================================
//  VIBES TAB
// =============================================================================
class _VibesTab extends StatelessWidget {
  const _VibesTab({super.key});

  static const _vibes = [
    '🎵 music',  '🌙 night owl', '☕ chai addict', '🎮 gaming',
    '📚 study',  '🔬 science',   '🎨 arts',        '🌿 nature',
  ];

  static const _communities = [
    ['🌙', 'Night Owls',       '1.2k members'],
    ['☕', 'Chai Chronicles',  '876 members'],
    ['🎮', 'Gamers Hub',       '2.3k members'],
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      children: [
        // Vibe chips
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _vibes
              .map(
                (v) => Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 13, vertical: 6),
                  decoration: BoxDecoration(
                    color: GoColor.s2,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Text(v,
                      style: GoText.dm(
                          size: 11, color: GoColor.g2)),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),

        // Communities label
        Text(
          'YOUR COMMUNITIES',
          style: GoText.dm(
            size: 9,
            weight: FontWeight.w600,
            color: GoColor.g3,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 8),

        // Community rows
        ..._communities.map(
          (c) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: GoColor.s1,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: Colors.white.withOpacity(0.04)),
              ),
              child: Row(
                children: [
                  Text(c[0],
                      style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c[1],
                            style: GoText.syne(
                                size: 11,
                                weight: FontWeight.w600,
                                color: GoColor.g1)),
                        Text(c[2],
                            style: GoText.dm(
                                size: 9, color: GoColor.g3)),
                      ],
                    ),
                  ),
                  Text('✓ joined',
                      style: GoText.syne(
                          size: 9,
                          weight: FontWeight.w600,
                          color: GoColor.grn)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
//  SETTINGS SHEET (full-screen bottom modal inside Stack)
// =============================================================================
class _SettingsSheet extends StatelessWidget {
  final _ProfileState state;
  const _SettingsSheet({required this.state});

  static const _tabs = [
    ('account', '👤 account'),
    ('privacy', '🔒 privacy'),
    ('notifs',  '🔔 notifs'),
    ('match',   '💫 match'),
    ('app',     '🎨 app'),
  ];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: state.closeSettings,
      child: Container(
        color: Colors.black.withOpacity(0.72),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {}, // absorb taps inside sheet
            child: Container(
              height: MediaQuery.of(context).size.height * 0.90,
              decoration: const BoxDecoration(
                color: Color(0xFF12122A),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                border: Border(
                  top: BorderSide(
                      color: Color(0x1AFFFFFF)),
                  left: BorderSide(
                      color: Color(0x0AFFFFFF)),
                  right: BorderSide(
                      color: Color(0x0AFFFFFF)),
                ),
              ),
              child: Column(
                children: [
                  // Drag handle
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                    child: Row(
                      children: [
                        ShaderMask(
                          shaderCallback: (b) =>
                              const LinearGradient(
                            colors: [Colors.white, GoColor.lav],
                          ).createShader(b),
                          child: Text(
                            '⚙️  settings',
                            style: GoText.syne(
                              size: 18,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Spacer(),
                        _GoIconButton(
                          onTap: state.closeSettings,
                          child: Text('✕',
                              style: GoText.dm(
                                  size: 13,
                                  color: GoColor.g2)),
                        ),
                      ],
                    ),
                  ),

                  // Divider
                  Container(
                    height: 1,
                    color: Colors.white.withOpacity(0.05),
                  ),

                  // Tab selector
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                      children: _tabs.map((t) {
                        final active = state.settingsTab == t.$1;
                        return GestureDetector(
                          onTap: () => state.setSettingsTab(t.$1),
                          child: AnimatedContainer(
                            duration:
                                const Duration(milliseconds: 200),
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: active
                                  ? GoColor.lav.withOpacity(0.12)
                                  : Colors.transparent,
                              borderRadius:
                                  BorderRadius.circular(20),
                              border: Border.all(
                                color: active
                                    ? GoColor.lav.withOpacity(0.28)
                                    : Colors.transparent,
                              ),
                            ),
                            child: Text(
                              t.$2,
                              style: GoText.dm(
                                size: 10,
                                weight: FontWeight.w700,
                                color: active
                                    ? GoColor.lav
                                    : GoColor.g3,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  // Body
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _SettingsBody(
                        key: ValueKey(state.settingsTab),
                        tab: state.settingsTab,
                        state: state,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── SETTINGS BODY ROUTER ───────────────────────────────────────────────────
class _SettingsBody extends StatelessWidget {
  final String tab;
  final _ProfileState state;
  const _SettingsBody({super.key, required this.tab, required this.state});


  Widget _buildSettingsContent(String tab, _ProfileState state) {
    if (tab == 'account') return _AccountSettings(state: state);
    if (tab == 'privacy')  return _PrivacySettings(state: state);
    if (tab == 'notifs')   return _NotifSettings(state: state);
    if (tab == 'match')    return _MatchSettings(state: state);
    return _AppSettings(state: state);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      child: _buildSettingsContent(tab, state),
    );
  }
}

// =============================================================================
//  ACCOUNT SETTINGS
// =============================================================================
class _AccountSettings extends StatelessWidget {
  final _ProfileState state;
  const _AccountSettings({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Profile card
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              GoColor.lav.withOpacity(0.08),
              GoColor.blue.withOpacity(0.04),
            ]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: GoColor.lav.withOpacity(0.18)),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2A2A4A), Color(0xFF1A1A30)],
                  ),
                  border: Border.all(
                      color: GoColor.lav.withOpacity(0.3),
                      width: 1.5),
                ),
                child: const Center(
                  child: Text('🦊',
                      style: TextStyle(fontSize: 26)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SilentFox42',
                        style: GoText.syne(
                            size: 14,
                            weight: FontWeight.w800,
                            color: GoColor.g0)),
                    Text('VNIT Nagpur · CSE',
                        style: GoText.dm(
                            size: 10, color: GoColor.g3)),
                    const SizedBox(height: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: GoColor.grn.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color:
                                GoColor.grn.withOpacity(0.25)),
                      ),
                      child: Text('● verified student',
                          style: GoText.dm(
                              size: 8, color: GoColor.grn)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        _SLabel('👤 profile'),
        _SRow(icon: '🎭', bg: GoColor.lav.withOpacity(0.12), label: 'change alias',   sub: 'currently SilentFox42',  trailing: _SArrow()),
        _SRow(icon: '🌈', bg: GoColor.pink.withOpacity(0.12), label: 'choose avatar',  sub: 'pick your spirit animal', trailing: _SArrow()),
        _SRow(icon: '📝', bg: GoColor.blue.withOpacity(0.12), label: 'edit bio',       sub: 'tell people about you',   trailing: _SArrow()),

        _SLabel('🎓 verification'),
        _SRow(icon: '✉️', bg: GoColor.grn.withOpacity(0.10), label: 'college email',  sub: 'vnit@edu.in · verified',  trailing: _SCheck()),
        _SRow(icon: '🪪', bg: GoColor.lav.withOpacity(0.10), label: 'student ID',     sub: 'verified 3 days ago',     trailing: _SCheck()),

        _SLabel('💜 grey credits'),
        _SRow(icon: '💳', bg: GoColor.lav.withOpacity(0.12), label: 'grey wallet',    sub: '142 credits available',   trailing: _SArrow()),
        _SRow(icon: '🔥', bg: GoColor.pink.withOpacity(0.12), label: 'current streak', sub: '18 days · keep it going!', trailing: const SizedBox.shrink()),
        _SRow(icon: '🔗', bg: GoColor.grn.withOpacity(0.12), label: 'invite friends', sub: 'earn 50 credits per referral', trailing: _SArrow()),

        _SLabel('🔐 security'),
        _SRow(icon: '📱', bg: GoColor.blue.withOpacity(0.10), label: 'linked phone',    sub: '+91 ··· ··· 7890',        trailing: _SArrow()),
        _SRow(icon: '🔑', bg: GoColor.s3,                     label: 'change password', sub: 'last changed 2 months ago', trailing: _SArrow()),
        _SRow(
          icon: '📲',
          bg: GoColor.grn.withOpacity(0.10),
          label: 'two-factor auth',
          sub: 'adds extra security',
          trailing: _SToggle(
            value: state.twoFa,
            onChanged: (_) => state.toggleApp('2fa'),
          ),
        ),

        _SLabel('🛡️ danger zone'),
        _SDangerRow(icon: '🗑️', label: 'delete all my posts',   sub: 'permanently removes all posts'),
        _SDangerRow(icon: '🚫', label: 'deactivate account',     sub: 'pause your account temporarily'),
        const SizedBox(height: 6),

        _SLogoutButton(),
      ],
    );
  }
}

// =============================================================================
//  PRIVACY SETTINGS
// =============================================================================
class _PrivacySettings extends StatelessWidget {
  final _ProfileState state;
  const _PrivacySettings({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SLabel('🔒 what others can see'),
        _SRow(
          icon: '🏛️', bg: GoColor.lav.withOpacity(0.12),
          label: 'show my college', sub: 'visible on your grey profile',
          trailing: _SToggle(value: state.showCollege, onChanged: (_) => state.togglePrivacy('showCollege')),
        ),
        _SRow(
          icon: '📚', bg: GoColor.blue.withOpacity(0.12),
          label: 'show my stream', sub: 'e.g. CSE 3rd year',
          trailing: _SToggle(value: state.showStream, onChanged: (_) => state.togglePrivacy('showStream')),
        ),
        _SRow(
          icon: '🟢', bg: GoColor.grn.withOpacity(0.12),
          label: 'online status', sub: "show when you're active",
          trailing: _SToggle(value: state.onlineStatus, onChanged: (_) => state.togglePrivacy('onlineStatus')),
        ),
        _SRow(
          icon: '👁️', bg: GoColor.pink.withOpacity(0.12),
          label: 'read receipts', sub: "let others know you've read their message",
          trailing: _SToggle(value: state.readReceipts, onChanged: (_) => state.togglePrivacy('readReceipts')),
        ),

        _SLabel('🧹 data & anonymity'),
        _SRow(icon: '🌫️', bg: GoColor.lav.withOpacity(0.10), label: 'anonymous mode',   sub: 'your name is always hidden on posts',       trailing: _SValLabel('always on')),
        _SRow(icon: '🔐', bg: GoColor.grn.withOpacity(0.10), label: 'data encryption',  sub: 'all chats are end-to-end encrypted',          trailing: _SValLabel('✓ active')),
        _SRow(icon: '📋', bg: GoColor.blue.withOpacity(0.10), label: 'data export',      sub: 'download your grey data',                    trailing: _SArrow()),

        _SLabel('🚫 blocking'),
        _SRow(icon: '🚫', bg: GoColor.pink.withOpacity(0.10), label: 'blocked users',   sub: '0 users blocked',   trailing: _SArrow()),
        _SRow(icon: '🔇', bg: GoColor.s3,                     label: 'muted spaces',    sub: '1 space muted',     trailing: _SArrow()),

        _SLabel('🔎 discoverability'),
        _SRow(
          icon: '🌐', bg: GoColor.blue.withOpacity(0.10),
          label: 'show in explore', sub: 'let others find your alias',
          trailing: _SToggle(value: true, onChanged: (_) {}),
        ),
        _SRow(
          icon: '💫', bg: GoColor.lav.withOpacity(0.10),
          label: 'atrium visibility', sub: 'visible to potential matches',
          trailing: _SToggle(value: true, onChanged: (_) {}),
        ),
      ],
    );
  }
}

// =============================================================================
//  NOTIFICATION SETTINGS
// =============================================================================
class _NotifSettings extends StatelessWidget {
  final _ProfileState state;
  const _NotifSettings({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SLabel('🔔 push notifications'),
        _SRow(
          icon: '🏠', bg: GoColor.lav.withOpacity(0.12),
          label: 'feed activity', sub: 'reactions & comments on your posts',
          trailing: _SToggle(value: state.notifFeed, onChanged: (_) => state.toggleNotif('feed')),
        ),
        _SRow(
          icon: '💫', bg: GoColor.pink.withOpacity(0.12),
          label: 'atrium matches', sub: 'when someone new matches with you',
          trailing: _SToggle(value: state.notifAtrium, onChanged: (_) => state.toggleNotif('atrium')),
        ),
        _SRow(
          icon: '🫂', bg: GoColor.blue.withOpacity(0.12),
          label: 'mh chat replies', sub: 'from your peer listener',
          trailing: _SToggle(value: state.notifMhchat, onChanged: (_) => state.toggleNotif('mhchat')),
        ),
        _SRow(
          icon: '💜', bg: GoColor.grn.withOpacity(0.12),
          label: 'credit rewards', sub: 'when you earn or unlock credits',
          trailing: _SToggle(value: state.notifCredits, onChanged: (_) => state.toggleNotif('credits')),
        ),
        _SRow(
          icon: '🔥', bg: GoColor.pink.withOpacity(0.12),
          label: 'streak alerts', sub: 'daily reminder to keep your streak',
          trailing: _SToggle(value: state.notifStreaks, onChanged: (_) => state.toggleNotif('streaks')),
        ),

        _SLabel('🔕 quiet hours'),
        _SRow(
          icon: '🌙', bg: GoColor.lav.withOpacity(0.10),
          label: 'do not disturb', sub: 'no notifications 11 PM – 8 AM',
          trailing: _SToggle(value: state.notifDnd, onChanged: (_) => state.toggleNotif('dnd')),
        ),

        _SLabel('📧 email notifications'),
        _SRow(
          icon: '📮', bg: GoColor.s3,
          label: 'weekly digest', sub: 'summary of your grey out activity',
          trailing: _SToggle(value: state.weeklyDigest, onChanged: (_) => state.toggleNotif('weekly')),
        ),
        _SRow(
          icon: '🎉', bg: GoColor.grn.withOpacity(0.10),
          label: 'new features', sub: 'announcements from grey out',
          trailing: _SToggle(value: state.featureAlerts, onChanged: (_) => state.toggleNotif('feature')),
        ),
      ],
    );
  }
}

// =============================================================================
//  MATCH SETTINGS
// =============================================================================
class _MatchSettings extends StatelessWidget {
  final _ProfileState state;
  const _MatchSettings({required this.state});

  static const _matchOpts = [
    ('🌐', 'any college'),
    ('🏛️', 'same college only'),
    ('📚', 'same stream'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SLabel('💫 atrium match preferences'),
        ..._matchOpts.map((opt) {
          final selected = state.matchPref == opt.$2;
          return GestureDetector(
            onTap: () => state.setMatchPref(opt.$2),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: selected
                    ? GoColor.lav.withOpacity(0.06)
                    : Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: selected
                      ? GoColor.lav.withOpacity(0.3)
                      : Colors.white.withOpacity(0.05),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: GoColor.pink.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Center(
                      child: Text(opt.$1,
                          style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(opt.$2,
                        style: GoText.dm(
                            size: 12,
                            weight: FontWeight.w500,
                            color: GoColor.g1)),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? GoColor.lav
                            : Colors.white.withOpacity(0.2),
                        width: 2,
                      ),
                      color: selected
                          ? GoColor.lav
                          : Colors.transparent,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),

        _SLabel('⚡ match frequency'),
        _SRow(icon: '🎯', bg: GoColor.lav.withOpacity(0.10), label: 'max daily matches', sub: '5 per day · upgrade for more', trailing: _SValLabel('5')),
        _SRow(icon: '⏰', bg: GoColor.blue.withOpacity(0.10), label: 'match window',      sub: 'how long matches stay active',  trailing: _SValLabel('24h')),

        _SLabel('🔐 safety settings'),
        _SRow(icon: '🚫', bg: GoColor.pink.withOpacity(0.10), label: 'blocked users',    sub: "manage who can't match with you", trailing: _SArrow()),
        _SRow(icon: '⏱️', bg: GoColor.blue.withOpacity(0.10), label: 'chat auto-expire', sub: 'chats expire after 72h',          trailing: _SValLabel('72h')),
        _SRow(icon: '🛡️', bg: GoColor.grn.withOpacity(0.10), label: 'safe word',         sub: 'instantly end any chat',         trailing: _SArrow()),
      ],
    );
  }
}

// =============================================================================
//  APP SETTINGS
// =============================================================================
class _AppSettings extends StatelessWidget {
  final _ProfileState state;
  const _AppSettings({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SLabel('🎨 appearance'),
        _SRow(icon: '🌑', bg: GoColor.lav.withOpacity(0.10),  label: 'dark mode',    sub: "the only mode that makes sense",     trailing: _SValLabel('✓ on')),
        _SRow(icon: '🔤', bg: GoColor.blue.withOpacity(0.10), label: 'font size',    sub: 'adjust text size across the app',    trailing: _SArrow()),
        _SRow(icon: '🎨', bg: GoColor.pink.withOpacity(0.10), label: 'accent color', sub: 'lavender · the grey out default',
          trailing: Container(
            width: 16, height: 16,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: GoColor.lav),
          ),
        ),

        _SLabel('🔊 sounds & haptics'),
        _SRow(
          icon: '🎵', bg: GoColor.s3,
          label: 'sound effects', sub: 'for reactions and notifications',
          trailing: _SToggle(value: state.sounds, onChanged: (_) => state.toggleApp('sounds')),
        ),
        _SRow(
          icon: '📳', bg: GoColor.s3,
          label: 'haptic feedback', sub: 'vibrations for interactions',
          trailing: _SToggle(value: state.haptics, onChanged: (_) => state.toggleApp('haptics')),
        ),

        _SLabel('♿ accessibility'),
        _SRow(
          icon: '📏', bg: GoColor.blue.withOpacity(0.10),
          label: 'reduce motion', sub: 'fewer animations throughout the app',
          trailing: _SToggle(value: state.reduceMotion, onChanged: (_) => state.toggleApp('motion')),
        ),

        _SLabel('ℹ️ about grey out'),
        _SRow(icon: '📱', bg: GoColor.lav.withOpacity(0.10), label: 'app version',      sub: 'v1.0.0 · up to date',              trailing: _SValLabel('v1.0.0')),
        _SRow(icon: '📜', bg: GoColor.grn.withOpacity(0.10), label: 'terms of service', sub: 'read our terms',                    trailing: _SArrow()),
        _SRow(icon: '🔏', bg: GoColor.blue.withOpacity(0.10), label: 'privacy policy',  sub: 'how we protect you',               trailing: _SArrow()),
        _SRow(icon: '💬', bg: GoColor.pink.withOpacity(0.10), label: 'send feedback',   sub: 'help us make grey out better',      trailing: _SArrow()),
        _SRow(icon: '⭐', bg: GoColor.lav.withOpacity(0.10), label: 'rate the app',     sub: 'enjoying grey out?',               trailing: _SArrow()),

        _SLabel('🚪 account'),
        _SLogoutButton(),
      ],
    );
  }
}

// =============================================================================
//  REUSABLE SETTINGS COMPONENTS
// =============================================================================

/// Section label
class _SLabel extends StatelessWidget {
  final String text;
  const _SLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: GoText.dm(
          size: 9,
          weight: FontWeight.w600,
          color: GoColor.g3,
          letterSpacing: 1.8,
        ),
      ),
    );
  }
}

/// Standard settings row
class _SRow extends StatelessWidget {
  final String icon;
  final Color bg;
  final String label;
  final String sub;
  final Widget trailing;

  const _SRow({
    required this.icon,
    required this.bg,
    required this.label,
    required this.sub,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {},
          splashColor: Colors.white.withOpacity(0.03),
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Center(
                    child: Text(icon,
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: GoText.dm(
                              size: 12,
                              weight: FontWeight.w500,
                              color: GoColor.g1)),
                      if (sub.isNotEmpty)
                        Text(sub,
                            style: GoText.dm(
                                size: 10, color: GoColor.g3)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Danger row (red tint)
class _SDangerRow extends StatelessWidget {
  final String icon;
  final String label;
  final String sub;
  const _SDangerRow({
    required this.icon,
    required this.label,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: GoColor.pink.withOpacity(0.06),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: GoColor.pink.withOpacity(0.18)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: GoColor.pink.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Center(
                    child: Text(icon,
                        style: const TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: GoText.syne(
                              size: 12,
                              weight: FontWeight.w600,
                              color: GoColor.pink)),
                      Text(sub,
                          style: GoText.dm(
                              size: 10, color: GoColor.g3)),
                    ],
                  ),
                ),
                Text('›',
                    style: GoText.dm(
                        size: 18, color: GoColor.pink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Logout button
class _SLogoutButton extends StatelessWidget {
  const _SLogoutButton();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 48,
      margin: const EdgeInsets.only(top: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: LinearGradient(colors: [
          GoColor.pink.withOpacity(0.15),
          GoColor.lav.withOpacity(0.10),
        ]),
        border: Border.all(color: GoColor.pink.withOpacity(0.25)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () {},
          child: Center(
            child: Text(
              '🚪  log out',
              style: GoText.syne(
                  size: 13,
                  weight: FontWeight.w800,
                  color: GoColor.pink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Arrow trailing widget
class _SArrow extends StatelessWidget {
  const _SArrow();
  @override
  Widget build(BuildContext context) {
    return Text('›', style: GoText.dm(size: 18, color: GoColor.g3));
  }
}

/// Value label trailing widget
class _SValLabel extends StatelessWidget {
  final String value;
  const _SValLabel(this.value);
  @override
  Widget build(BuildContext context) {
    return Text(value, style: GoText.dm(size: 10, color: GoColor.g3));
  }
}

/// Check mark trailing widget
class _SCheck extends StatelessWidget {
  const _SCheck();
  @override
  Widget build(BuildContext context) {
    return Text('✓',
        style: GoText.dm(
            size: 14,
            weight: FontWeight.w700,
            color: GoColor.grn));
  }
}

/// Animated toggle switch
class _SToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 36,
        height: 20,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: value
              ? const LinearGradient(
                  colors: [GoColor.lav, GoColor.blue],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: value ? null : Colors.white.withOpacity(0.12),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment:
              value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
//  SMALL SHARED WIDGETS
// =============================================================================

/// Card with subtle border
class _GoCard extends StatelessWidget {
  final Widget child;
  const _GoCard({required this.child});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GoColor.s1,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: child,
    );
  }
}

/// Stats strip cell
class _StatCell extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final bool last;
  const _StatCell({
    required this.value,
    required this.label,
    required this.color,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(
                  right: BorderSide(
                    color: Colors.white.withOpacity(0.06),
                  ),
                ),
        ),
        child: Column(
          children: [
            Text(value,
                style: GoText.syne(
                    size: 17,
                    weight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 2),
            Text(label,
                style: GoText.dm(size: 9, color: GoColor.g3)),
          ],
        ),
      ),
    );
  }
}

/// Icon button (gear / close)
class _GoIconButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _GoIconButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Bottom nav item
class _NavItem extends StatelessWidget {
  final String icon;
  final String label;
  final bool active;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(icon,
              style: TextStyle(
                fontSize: 22,
                color: active ? GoColor.lav : GoColor.g3,
              )),
          const SizedBox(height: 2),
          Text(label,
              style: GoText.dm(
                size: 8,
                color: active ? GoColor.lav : GoColor.g3,
              )),
        ],
      ),
    );
  }
}
