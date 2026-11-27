import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/group_model.dart';
import '../../models/user_model.dart';
import '../../services/database_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class _C {
  _C._();
  static Color get bg => AppColors.background;
  static Color get card => AppColors.card;
  static Color get surface => AppColors.surface;
  static Color get border => AppColors.border;
  static Color get textPrimary => AppColors.textPrimary;
  static Color get textSecondary => AppColors.textSecondary;
  static Color get textHint => AppColors.textHint;
  static Color get primary => AppColors.primary;
  static Color get primaryLight => AppColors.primaryLight;
  static Color get error => AppColors.error;
}

class CreateCommunityScreen extends StatefulWidget {
  const CreateCommunityScreen({super.key});

  @override
  State<CreateCommunityScreen> createState() => _CreateCommunityScreenState();
}

class _CreateCommunityScreenState extends State<CreateCommunityScreen> {
  final _db = DatabaseService();
  final _nameController = TextEditingController();
  bool _isLoading = false;
  String? _myUserId;
  UserModel? _currentUser;

  final _genderOptions = ['Male', 'Female', 'LGBTQ++', 'NA'];
  final _batchOptions = ['2020', '2021', '2022', '2023', '2024', '2025', '2026'];
  final _yearOptions = ['1st Year', '2nd Year', '3rd Year', '4th Year', '5th Year'];

  final Set<String> _selectedGenders = {};
  final Set<String> _selectedBatches = {};
  final Set<String> _selectedYears = {};
  bool _useCollegeFilter = false;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _myUserId = uid;
    final user = await _db.fetchUser(uid);
    if (mounted) setState(() => _currentUser = user);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showError('Please enter a space name');
      return;
    }
    if (_myUserId == null) return;

    setState(() => _isLoading = true);

    final dayCount = await _db.fetchActivityDayCount(_myUserId!);
    const requiredDays = 21;
    if (dayCount < requiredDays) {
      final wait = requiredDays - dayCount;
      if (mounted) setState(() => _isLoading = false);
      _showError('You are required $wait more day${wait == 1 ? '' : 's'} to complete 21 days streak and you will be able to create groups of your choice');
      return;
    }

    try {
      final filters = <String, dynamic>{};
      if (_selectedGenders.isNotEmpty) filters['gender'] = _selectedGenders.toList();
      if (_selectedBatches.isNotEmpty) filters['batch'] = _selectedBatches.toList();
      if (_selectedYears.isNotEmpty) filters['year'] = _selectedYears.toList();
      if (_useCollegeFilter && _currentUser?.collegeName != null) {
        filters['college'] = _currentUser!.collegeName;
      }

      final group = GroupModel(
        groupName: name,
        collegeName: _currentUser?.collegeName ?? 'Others',
        ownerId: _myUserId,
        filters: filters.isNotEmpty ? filters : null,
        members: [_myUserId!],
        noOfMembers: 1,
      );

      await _db.createGroup(group);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Space "$name" created!', style: GoogleFonts.dmSans(color: Colors.white)),
            backgroundColor: _C.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          ),
        );
        context.pop();
      }
    } catch (e) {
      _showError('Failed to create space: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.dmSans(color: Colors.white)),
        backgroundColor: _C.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: _C.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Create Space', style: GoogleFonts.syne(fontSize: 20, fontWeight: FontWeight.w800, color: _C.textPrimary)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Space name
            Text('Space Name', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _C.border),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _nameController,
                style: GoogleFonts.dmSans(fontSize: 15, color: _C.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Coding Club',
                  hintStyle: GoogleFonts.dmSans(color: _C.textHint),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // College filter
            Row(
              children: [
                Text('Restrict to my college', style: AppTextStyles.labelLarge),
                const Spacer(),
                Switch(
                  value: _useCollegeFilter,
                  onChanged: (v) => setState(() => _useCollegeFilter = v),
                  activeColor: _C.primary,
                ),
              ],
            ),
            if (_useCollegeFilter && _currentUser?.collegeName != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _currentUser!.collegeName!,
                  style: GoogleFonts.dmSans(fontSize: 13, color: _C.textSecondary),
                ),
              ),
            const SizedBox(height: 24),

            // Gender filter
            Text('Gender Filter (optional)', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _genderOptions.map((g) => FilterChip(
                label: Text(g, style: GoogleFonts.dmSans(fontSize: 13)),
                selected: _selectedGenders.contains(g),
                onSelected: (val) => setState(() => val ? _selectedGenders.add(g) : _selectedGenders.remove(g)),
                selectedColor: _C.primaryLight.withValues(alpha: 0.3),
                checkmarkColor: _C.primary,
              )).toList(),
            ),
            const SizedBox(height: 24),

            // Batch filter
            Text('Batch Filter (optional)', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _batchOptions.map((b) => FilterChip(
                label: Text(b, style: GoogleFonts.dmSans(fontSize: 13)),
                selected: _selectedBatches.contains(b),
                onSelected: (val) => setState(() => val ? _selectedBatches.add(b) : _selectedBatches.remove(b)),
                selectedColor: _C.primaryLight.withValues(alpha: 0.3),
                checkmarkColor: _C.primary,
              )).toList(),
            ),
            const SizedBox(height: 24),

            // Year filter
            Text('Current Year Filter (optional)', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _yearOptions.map((y) => FilterChip(
                label: Text(y, style: GoogleFonts.dmSans(fontSize: 13)),
                selected: _selectedYears.contains(y),
                onSelected: (val) => setState(() => val ? _selectedYears.add(y) : _selectedYears.remove(y)),
                selectedColor: _C.primaryLight.withValues(alpha: 0.3),
                checkmarkColor: _C.primary,
              )).toList(),
            ),
            const SizedBox(height: 40),

            // Create button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _create,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _isLoading
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text('Create Space', style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
