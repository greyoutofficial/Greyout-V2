import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';

class _F {
  _F._();
  static Color get bg => AppColors.background;
  static Color get card => AppColors.card;
  static Color get surface => AppColors.surface;
  static Color get border => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textHint => AppColors.textHint;
  static Color get primaryLight => AppColors.primaryLight;
}

class FilteredUsersSheet extends StatefulWidget {
  final Map<String, dynamic> filters;
  final String? collegeName;
  const FilteredUsersSheet({super.key, required this.filters, this.collegeName});

  @override
  State<FilteredUsersSheet> createState() => _FilteredUsersSheetState();
}

class _FilteredUsersSheetState extends State<FilteredUsersSheet> {
  final _db = DatabaseService();
  List<UserModel> _filteredUsers = [];
  bool _isLoading = true;
  int _totalFiltered = 0;

  @override
  void initState() {
    super.initState();
    _loadFiltered();
  }

  Future<void> _loadFiltered() async {
    try {
      final snap = await _db.ref.child('Users').get();
      final allUsers = <UserModel>[];
      if (snap.exists && snap.value != null) {
        final map = Map<dynamic, dynamic>.from(snap.value as Map);
        for (final entry in map.entries) {
          try {
            final user = UserModel.fromJson(Map<dynamic, dynamic>.from(entry.value as Map));
            user.userId ??= entry.key.toString();
            allUsers.add(user);
          } catch (_) {}
        }
      }
      _totalFiltered = allUsers.length;
      _filteredUsers = DatabaseService.filterUsersForCommunity(allUsers, widget.filters);
      if (mounted) setState(() => _isLoading = false);
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: _F.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: _F.border.withValues(alpha: 0.2))),
      ),
      child: Column(
        children: [
          Container(
            width: 40, height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: _F.textHint.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(100),
            ),
          ),
          Text('Matching Members', style: GoogleFonts.syne(fontSize: 18, fontWeight: FontWeight.w800, color: _F.textPrimary)),
          const SizedBox(height: 4),
          Text('${_filteredUsers.length} users match these filters', style: GoogleFonts.dmSans(fontSize: 13, color: _F.textSecondary)),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredUsers.isEmpty
                    ? Center(child: Text('No matching users', style: GoogleFonts.dmSans(color: _F.textHint)))
                    : ListView.separated(
                        itemCount: _filteredUsers.length,
                        separatorBuilder: (_, __) => Divider(color: _F.border, height: 1),
                        itemBuilder: (_, i) {
                          final u = _filteredUsers[i];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _F.primaryLight.withValues(alpha: 0.2),
                              child: Text(
                                u.anonymousName?.isNotEmpty == true ? u.anonymousName![0].toUpperCase() : '?',
                                style: GoogleFonts.dmSans(color: _F.primaryLight, fontWeight: FontWeight.w700),
                              ),
                            ),
                            title: Text(u.anonymousName ?? 'Anonymous', style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: _F.textPrimary)),
                            subtitle: Text(
                              [u.currentYear, u.batchYear, u.gender].where((x) => x != null).join(' · '),
                              style: GoogleFonts.dmSans(fontSize: 12, color: _F.textSecondary),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
