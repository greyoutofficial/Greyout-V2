import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../services/session_manager.dart';
import '../../theme/app_colors.dart';

class _V {
  _V._();
  static Color get bg => AppColors.background;
  static Color get card => AppColors.card;
  static Color get glassBg => AppColors.surface.withValues(alpha: 0.78);
  static Color get borderSubtle => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textTertiary => AppColors.textHint;
  static Color get hintCyan => AppColors.primaryLight;
  static Color get purple => AppColors.primary;
  static Color get green => AppColors.success;
}

class SearchByNameScreen extends StatefulWidget {
  const SearchByNameScreen({super.key});
  @override
  State<SearchByNameScreen> createState() => _SearchByNameScreenState();
}

class _SearchByNameScreenState extends State<SearchByNameScreen> {
  final _searchCtrl = TextEditingController();
  final _db = DatabaseService();
  final _sessionManager = SessionManager();

  String? _myUserId;
  String _myAnonymousName = 'Anonymous';
  String? _myGender;
  List<UserModel> _results = [];
  bool _isSearching = false;
  bool _hasSearched = false;
  final Set<String> _sendingIds = {};

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _myUserId = user.uid;
    final data = await _db.fetchUser(_myUserId!);
    if (data != null && mounted) {
      setState(() {
        _myAnonymousName = data.anonymousName ?? 'Anonymous';
        _myGender = data.gender;
      });
    }
  }

  Future<bool> _checkRateLimit() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().millisecondsSinceEpoch;
    final timestamps = prefs.getStringList('search_name_request_times') ?? [];
    final sixHoursMs = 6 * 60 * 60 * 1000;
    final recent = timestamps
        .map((t) => int.tryParse(t) ?? 0)
        .where((t) => now - t < sixHoursMs)
        .toList();
    await prefs.setStringList(
      'search_name_request_times',
      recent.map((t) => t.toString()).toList(),
    );
    if (recent.length >= 3) {
      if (mounted) {
        final oldest = recent.isNotEmpty ? recent.first : 0;
        final retryIn = Duration(milliseconds: sixHoursMs - (now - oldest));
        final hours = retryIn.inHours;
        final mins = retryIn.inMinutes.remainder(60);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rate limit reached. Try again in ${hours}h ${mins}m.',
              style: GoogleFonts.dmSans(color: _V.textPrimary),
            ),
            backgroundColor: _V.card,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _search() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _isSearching = true;
      _hasSearched = true;
    });
    try {
      final users = await _db.searchUsersByAnonymousName(query);
      if (mounted)
        setState(() {
          _results = users.where((u) => u.userId != _myUserId).toList();
          _isSearching = false;
        });
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _sendRequest(UserModel peer) async {
    if (_myUserId == null ||
        peer.userId == null ||
        _sendingIds.contains(peer.userId))
      return;
    if (!await _checkRateLimit()) return;

    setState(() => _sendingIds.add(peer.userId!));

    void showSnack(String message) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: GoogleFonts.dmSans(color: _V.textPrimary),
          ),
          backgroundColor: _V.card,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    try {
      await _sessionManager.sendConnectionRequest(
        senderId: _myUserId!,
        senderAnonymousName: _myAnonymousName,
        senderGender: _myGender ?? 'NA',
        receiverId: peer.userId!,
        receiverAnonymousName: peer.anonymousName!,
        category: 'Search',
        fragmentType: 'VENTOUT',
      );

      final prefs = await SharedPreferences.getInstance();
      final timestamps = prefs.getStringList('search_name_request_times') ?? [];
      timestamps.add(DateTime.now().millisecondsSinceEpoch.toString());
      await prefs.setStringList('search_name_request_times', timestamps);

      showSnack('Request sent to ${peer.anonymousName}!');
    } on ConnectionRequestBlockedException catch (error) {
      switch (error.reason) {
        case ConnectionRequestBlockReason.incomingRequestExists:
          showSnack(
            'This user already sent you a request. Accept it from Notifications.',
          );
          break;
        case ConnectionRequestBlockReason.outgoingRequestExists:
          showSnack('Request already pending. Reminder sent.');
          break;
        case ConnectionRequestBlockReason.sessionExists:
          showSnack(
            'A session already exists with this user. Use Ping to reconnect.',
          );
          break;
        case ConnectionRequestBlockReason.userBanned:
          showSnack(
            error.customMessage ??
                'Your account is currently banned from connecting with new people.',
          );
          break;
      }
    } catch (_) {}

    if (mounted) setState(() => _sendingIds.remove(peer.userId!));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _V.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      Icons.arrow_back_ios_rounded,
                      size: 20,
                      color: _V.textPrimary,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _search(),
                      style: GoogleFonts.dmSans(
                        fontSize: 16,
                        color: _V.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search anonymous name...',
                        hintStyle: GoogleFonts.dmSans(color: _V.textTertiary),
                        border: InputBorder.none,
                        filled: false,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _isSearching ? null : _search,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _V.purple.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: _isSearching
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _V.purple,
                              ),
                            )
                          : Icon(Icons.search_rounded, color: _V.purple),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: _V.borderSubtle),
            Expanded(
              child: !_hasSearched
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_search_rounded,
                            size: 64,
                            color: _V.textTertiary.withOpacity(0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Search for someone by',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              color: _V.textSecondary,
                            ),
                          ),
                          Text(
                            'their anonymous name',
                            style: GoogleFonts.dmSans(
                              fontSize: 15,
                              color: _V.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_off_rounded,
                            size: 56,
                            color: _V.textTertiary.withOpacity(0.4),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No users found',
                            style: GoogleFonts.dmSans(
                              fontSize: 16,
                              color: _V.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final user = _results[index];
                        final sending = _sendingIds.contains(user.userId);
                        final initial = (user.anonymousName ?? 'A')[0]
                            .toUpperCase();
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: _V.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: _V.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _V.hintCyan.withOpacity(0.15),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: GoogleFonts.syne(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: _V.hintCyan,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.anonymousName ?? 'Anonymous',
                                      style: GoogleFonts.dmSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _V.textPrimary,
                                      ),
                                    ),
                                    if (user.collegeName != null &&
                                        user.collegeName!.isNotEmpty)
                                      Text(
                                        user.collegeName!,
                                        style: GoogleFonts.dmSans(
                                          fontSize: 12,
                                          color: _V.textTertiary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: sending
                                    ? null
                                    : () => _sendRequest(user),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(100),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF7C3AED),
                                        Color(0xFFEC4899),
                                      ],
                                    ),
                                  ),
                                  child: sending
                                      ? SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          'Connect',
                                          style: GoogleFonts.dmSans(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
