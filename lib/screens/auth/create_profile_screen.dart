import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../models/fcm_token_model.dart';
import '../../theme/nb_design_system.dart';

/// CreateProfileScreen — Electric Neo-Brutalist Underground Persona Setup.
/// Users type their own fake alias (auto-generating a 1-letter glance avatar), select age, gender, and interests.
class CreateProfileScreen extends StatefulWidget {
  const CreateProfileScreen({super.key});

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;

  late final AnimationController _diceController;
  late final Animation<double> _diceAnim;

  String? _selectedGender;
  int? _selectedAge;

  static const List<String> _lgbtqGenders = [
    'Lesbian',
    'Gay',
    'Bisexual',
    'Transgender',
    'Queer',
  ];

  final List<int> _ageList = List.generate(63, (i) => i + 18); // 18 to 80

  final List<String> _allInterests = [
    'Music', 'Sports', 'Travel', 'Reading', 'Gaming',
    'Cooking', 'Photography', 'Art', 'Technology', 'Fitness',
    'Movies', 'Anime', 'Fashion', 'Science', 'Writing',
    'Dance', 'Nature', 'Coding', 'Volunteering', 'Other',
  ];
  final Set<String> _selectedInterests = {};

  final _adjectives = const [
    'Neon', 'Cyber', 'Shadow', 'Cosmic', 'Solar', 'Phantom', 'Ghost', 'Silent',
    'Electric', 'Hyper', 'Velvet', 'Midnight', 'Rogue', 'Echo', 'Viper', 'Nova',
    'Atomic', 'Vortex', 'Astral', 'Zenith', 'Glitch', 'Turbo', 'Static', 'Pulse',
  ];
  final _nouns = const [
    'Rebel', 'Rider', 'Specter', 'Wanderer', 'Fox', 'Hawk', 'Nomad', 'Oracle',
    'Titan', 'Cipher', 'Samurai', 'Seeker', 'Raven', 'Pioneer', 'Echo', 'Hunter',
    'Stalker', 'Drifter', 'Pilot', 'Shadow', 'Ninja', 'Receptor', 'Vortex', 'Phoenix',
  ];

  @override
  void initState() {
    super.initState();
    _diceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          if (mounted) setState(() {});
        }
      });
    _diceAnim = CurvedAnimation(
      parent: _diceController,
      curve: Curves.easeOutBack,
    );
    _nameController.addListener(_onNameChanged);
    _loadExistingUserData();
  }

  void _onNameChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadExistingUserData() async {
    try {
      final uid = _authService.currentUserId;
      if (uid == null) return;
      final user = await _authService.getUserData(uid);
      if (user != null && mounted) {
        setState(() {
          if (user.anonymousName != null && user.anonymousName!.isNotEmpty) {
            _nameController.text = user.anonymousName!;
          }
          if (user.gender != null) {
            _selectedGender = user.gender;
          }
          if (user.age != null) {
            _selectedAge = user.age;
          }
          if (user.interests != null) {
            _selectedInterests.addAll(user.interests!);
          }
        });
      }
    } catch (_) {}
  }

  void _generateRandomName() {
    HapticFeedback.mediumImpact();
    _diceController.forward(from: 0.0);
    final rand = Random();
    final adj = _adjectives[rand.nextInt(_adjectives.length)];
    final noun = _nouns[rand.nextInt(_nouns.length)];
    final num = rand.nextInt(90) + 10;
    _nameController.text = '$adj$noun$num';
    setState(() {});
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnackBar('Please type your fake anonymous alias', isError: true);
      return;
    }
    if (name.length < 3) {
      _showSnackBar('Alias must be at least 3 characters', isError: true);
      return;
    }
    if (name.contains('.')) {
      _showSnackBar('Dots (.) are not allowed in your alias', isError: true);
      return;
    }
    final invalidCharsRegex = RegExp(r'[.#$\[\]/]');
    if (invalidCharsRegex.hasMatch(name)) {
      _showSnackBar('Special characters (#, \$, [, ], /) are not allowed in your alias', isError: true);
      return;
    }
    if (_selectedGender == null) {
      _showSnackBar('Please choose your gender', isError: true);
      return;
    }
    if (_selectedGender == 'LGBTQ++') {
      _showSnackBar('Please select Lesbian, Gay, Bisexual, Transgender, or Queer', isError: true);
      return;
    }
    if (_selectedAge == null) {
      _showSnackBar('Please select your age', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uid = _authService.currentUserId;
      if (uid == null) throw Exception('User not logged in');

      final lowercaseName = name.toLowerCase().replaceAll(' ', '_');
      final usernameRef = FirebaseDatabase.instance.ref('Usernames/$lowercaseName');

      final transactionResult = await usernameRef.runTransaction((Object? currentData) {
        if (currentData == null || currentData == uid) return Transaction.success(uid);
        return Transaction.abort();
      });

      if (!transactionResult.committed) {
        _showSnackBar('Alias taken. Try another custom name.', isError: true);
        setState(() => _isLoading = false);
        return;
      }

      await _authService.updateUserFields(uid, {
        'anonymousName': name,
        'profileImage': null,
        'gender': _selectedGender,
        'age': _selectedAge,
        'interests': _selectedInterests.toList(),
        'collegeName': 'Open Community',
        'collegeId': 'open_community',
        'isActive': true,
      });

      try {
        final notifRef = FirebaseDatabase.instance.ref('Notifications').push();
        await notifRef.set({
          'notificationId': notifRef.key,
          'type': 'custom',
          'title': 'Welcome to GreyOut! ⚡',
          'body': 'Your anonymous underground profile is live. Stay untraceable!',
          'intendedFor': uid,
          'timestamp': ServerValue.timestamp,
          'isRead': false,
        });
      } catch (_) {}

      try {
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null) {
          final fcmData = FcmTokenModel(
            fcmToken: token,
            anonymousName: name,
            userId: uid,
            timestamp: DateTime.now().millisecondsSinceEpoch,
          );
          await DatabaseService().saveFcmData(fcmData);
        }
      } catch (_) {}

      if (mounted) context.go('/tutorial');
    } catch (e) {
      final errorString = e.toString().toLowerCase();
      final String message;
      if (errorString.contains('invalid path') || errorString.contains('child failed')) {
        message = 'Dots (.) and special characters (#, \$, [, ], /) are not allowed';
      } else {
        message = 'Setup failed: $e';
      }
      _showSnackBar(message, isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: NB.mono(size: 12, color: isError ? Colors.white : NB.deepBlack, weight: FontWeight.w700),
        ),
        backgroundColor: isError ? NB.hotPink : NB.acidLime,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: NB.radiusSm,
          side: const BorderSide(color: NB.borderBlack, width: 2),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _diceController.dispose();
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentInitial = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()[0].toUpperCase()
        : '?';

    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const NBTiltPill(
                    label: 'IDENTITY PROTOCOL',
                    bg: NB.acidLime,
                    textColor: NB.deepBlack,
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: NB.surfaceContainer,
                      borderRadius: NB.radiusXs,
                      border: Border.all(color: NB.borderBlack, width: 1.5),
                    ),
                    child: Text(
                      'ANONYMOUS ID',
                      style: NB.mono(size: 10, color: NB.textSecondary, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Headline & Subtitle
              Text(
                'CREATE YOUR PROFILE',
                style: NB.display(size: 26, color: NB.textPrimary, weight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                'Set up your underground anonymous identity. No real names, no traces. Speak freely.',
                style: NB.body(size: 13, color: NB.textSecondary),
              ),
              const SizedBox(height: 26),

              // Hero: Live Glance Avatar (1st letter of username)
              Center(
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        NBGlanceAvatar(
                          initial: currentInitial,
                          size: 100,
                          fontSize: 46,
                          boxShadow: [
                            ...NB.purpleGlow,
                            ...NB.shadow,
                          ],
                        ),
                        Positioned(
                          bottom: -8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: NB.acidLime,
                              borderRadius: NB.radiusXs,
                              border: Border.all(color: NB.borderBlack, width: 1.5),
                              boxShadow: NB.shadowSm,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: NB.deepBlack,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  'LIVE GLANCE',
                                  style: NB.mono(
                                    size: 9,
                                    color: NB.deepBlack,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Live 1st-letter avatar · Updates instantly with your alias',
                      style: NB.mono(size: 11, color: NB.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // 01: Custom Fake Name / Alias
              _sectionLabel('01 // ANONYMOUS ALIAS (FAKE NAME)', Icons.badge_rounded),
              const SizedBox(height: 4),
              Text(
                'Type your own custom fake handle, or tap 🎲 for random ideas.',
                style: NB.mono(size: 11, color: NB.textSecondary),
              ),
              const SizedBox(height: 10),
              _buildNameInput(),
              const SizedBox(height: 28),

              // 02: Gender Identity
              _sectionLabel('02 // GENDER IDENTITY', Icons.transgender_rounded),
              const SizedBox(height: 10),
              _buildGenderRow(),
              const SizedBox(height: 28),

              // 03: Age Selection
              _sectionLabel('03 // AGE', Icons.cake_rounded),
              const SizedBox(height: 10),
              _buildAgeDropdown(),
              const SizedBox(height: 28),

              // 04: Interests & Vibes
              _sectionLabel('04 // INTERESTS & VIBES', Icons.local_fire_department_rounded),
              const SizedBox(height: 4),
              Text(
                'Select topics that match your wavelength (optional).',
                style: NB.mono(size: 11, color: NB.textSecondary),
              ),
              const SizedBox(height: 12),
              _buildInterestsWrap(),
              const SizedBox(height: 36),

              // Complete Setup Button
              NBButton(
                label: 'COMPLETE SETUP →',
                bg: NB.acidLime,
                textColor: NB.deepBlack,
                height: 52,
                isLoading: _isLoading,
                onTap: _isLoading ? null : _saveProfile,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: NB.acidLime),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: NB.mono(size: 11, color: NB.acidLime, weight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }



  Widget _buildNameInput() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: NB.surfaceContainer,
              borderRadius: NB.radiusSm,
              border: Border.all(color: NB.borderBlack, width: 2),
              boxShadow: NB.shadowSm,
            ),
            child: TextField(
              controller: _nameController,
              readOnly: false,
              style: NB.mono(size: 14.5, color: NB.textPrimary, weight: FontWeight.w700),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: InputBorder.none,
                prefixIcon: const Icon(Icons.alternate_email_rounded, color: NB.acidLime, size: 20),
                hintText: 'Type your fake name / alias...',
                hintStyle: NB.mono(size: 12.5, color: NB.textSecondary.withValues(alpha: 0.6)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        AnimatedBuilder(
          animation: _diceAnim,
          builder: (context, _) {
            final isRolling =
                _diceController.isAnimating && _diceAnim.value < 1.0;
            final progress = _diceAnim.value.clamp(0.0, 1.0);
            // Arc hop: leaps upward by 14px mid-roll
            final hopY = isRolling ? -14.0 * sin(progress * pi) : 0.0;
            // Elastic scale pop
            final scale =
                isRolling ? 1.0 + (0.22 * sin(progress * pi)) : 1.0;
            // 720° tumbling rotation (2 full spins)
            final rotation = isRolling ? progress * 4 * pi : 0.0;
            final diceFaces = ['⚀', '⚁', '⚂', '⚃', '⚄', '⚅', '🎲'];
            final currentDiceFace = isRolling
                ? diceFaces[(progress * 14).toInt() % diceFaces.length]
                : '🎲';

            return Transform.translate(
              offset: Offset(0, hopY),
              child: Transform.scale(
                scale: scale,
                child: Transform.rotate(
                  angle: rotation,
                  child: NBPressable(
                    onTap: _generateRandomName,
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: isRolling ? NB.hotPink : NB.electricPurple,
                        borderRadius: NB.radiusSm,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: isRolling
                            ? [
                                BoxShadow(
                                  color: NB.borderBlack,
                                  offset: Offset(2, 4 + (-hopY * 0.35)),
                                  blurRadius: 3,
                                ),
                              ]
                            : NB.shadowSm,
                      ),
                      child: Center(
                        child: Text(
                          currentDiceFace,
                          style: TextStyle(
                            fontSize: currentDiceFace == '🎲' ? 22 : 26,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  bool get _isLgbtqSelected =>
      _selectedGender != null &&
      !const ['Male', 'Female', 'NA'].contains(_selectedGender);

  Future<void> _openLgbtqGenderPicker() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.48,
          minChildSize: 0.35,
          maxChildSize: 0.65,
          builder: (_, scrollCtrl) {
            return Container(
              decoration: BoxDecoration(
                color: NB.bg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                border: Border.all(color: NB.borderBlack, width: 2.5),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: NB.textHint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'SELECT LGBTQ++ IDENTITY',
                            style: NB.heading(size: 16, color: NB.textPrimary),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: Icon(Icons.close_rounded, color: NB.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: _lgbtqGenders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final item = _lgbtqGenders[idx];
                        final isSelected = _selectedGender == item;
                        return NBPressable(
                          onTap: () => Navigator.pop(ctx, item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            decoration: BoxDecoration(
                              color: isSelected ? NB.acidLime : NB.surfaceContainer,
                              borderRadius: NB.radiusSm,
                              border: Border.all(
                                color: NB.borderBlack,
                                width: isSelected ? 2.5 : 1.5,
                              ),
                              boxShadow: isSelected ? NB.shadowSm : null,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item,
                                    style: NB.mono(
                                      size: 13,
                                      color: isSelected ? NB.deepBlack : NB.textPrimary,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: NB.deepBlack,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedGender = picked);
    }
  }

  Widget _buildGenderRow() {
    final genders = ['Male', 'Female', 'LGBTQ++', 'NA'];
    final isLgbtqActive = _isLgbtqSelected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: genders.map((g) {
            final isSel = g == 'LGBTQ++' ? isLgbtqActive : _selectedGender == g;
            return Expanded(
              child: NBPressable(
                onTap: () {
                  if (g == 'LGBTQ++') {
                    if (!isLgbtqActive) {
                      setState(() => _selectedGender = 'LGBTQ++');
                    }
                    _openLgbtqGenderPicker();
                  } else {
                    setState(() => _selectedGender = g);
                  }
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isSel ? NB.acidLime : NB.surfaceContainer,
                    borderRadius: NB.radiusSm,
                    border: Border.all(
                      color: NB.borderBlack,
                      width: isSel ? 2.5 : 1.5,
                    ),
                    boxShadow: isSel ? NB.shadowSm : null,
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          g,
                          style: NB.mono(
                            size: 11.5,
                            color: isSel ? NB.deepBlack : NB.textPrimary,
                            weight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (g == 'LGBTQ++') ...[
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 16,
                          color: isSel ? NB.deepBlack : NB.acidLime,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (isLgbtqActive) ...[
          const SizedBox(height: 10),
          NBPressable(
            onTap: _openLgbtqGenderPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: NB.surfaceContainer,
                borderRadius: NB.radiusSm,
                border: Border.all(color: NB.borderBlack, width: 2),
                boxShadow: NB.shadowSm,
              ),
              child: Row(
                children: [
                  const Icon(Icons.transgender_rounded, color: NB.acidLime, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _selectedGender == 'LGBTQ++'
                          ? 'Tap to select specific gender identity'
                          : _selectedGender!,
                      style: NB.mono(
                        size: 13,
                        color: _selectedGender == 'LGBTQ++'
                            ? NB.textSecondary
                            : NB.textPrimary,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down, color: NB.acidLime),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAgeDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: NB.surfaceContainer,
        borderRadius: NB.radiusSm,
        border: Border.all(color: NB.borderBlack, width: 2),
        boxShadow: NB.shadowSm,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedAge,
          hint: Row(
            children: [
              Icon(Icons.schedule_rounded, color: NB.textSecondary, size: 18),
              const SizedBox(width: 10),
              Text('Select your age', style: NB.mono(size: 13, color: NB.textSecondary)),
            ],
          ),
          isExpanded: true,
          dropdownColor: NB.surfaceContainer,
          icon: const Icon(Icons.arrow_drop_down, color: NB.acidLime),
          items: _ageList.map((age) {
            return DropdownMenuItem<int>(
              value: age,
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: NB.acidLime, size: 16),
                  const SizedBox(width: 8),
                  Text('$age years old', style: NB.mono(size: 13, color: NB.textPrimary, weight: FontWeight.w600)),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedAge = val),
        ),
      ),
    );
  }

  Widget _buildInterestsWrap() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _allInterests.map((interest) {
        final isSel = _selectedInterests.contains(interest);
        return NBPressable(
          onTap: () {
            setState(() {
              if (isSel) {
                _selectedInterests.remove(interest);
              } else {
                _selectedInterests.add(interest);
              }
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSel ? NB.hotPink : NB.surfaceContainer,
              borderRadius: NB.radiusSm,
              border: Border.all(
                color: NB.borderBlack,
                width: isSel ? 2 : 1.5,
              ),
              boxShadow: isSel ? NB.shadowSm : null,
            ),
            child: Text(
              interest,
              style: NB.mono(
                size: 12,
                color: isSel ? Colors.white : NB.textSecondary,
                weight: isSel ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
