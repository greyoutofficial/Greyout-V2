import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../theme/nb_design_system.dart';
import '../../theme/theme_mode_controller.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/shorebird_service.dart';

/// Settings screen
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeModeController.instance,
      builder: (context, themeMode, child) {
        final isDarkMode = themeMode == ThemeMode.dark ||
            (themeMode == ThemeMode.system &&
                Theme.of(context).brightness == Brightness.dark);
        final activeLabel = themeMode == ThemeMode.system
            ? 'System (${isDarkMode ? 'Dark' : 'Light'})'
            : themeMode == ThemeMode.dark
                ? 'Dark'
                : 'Light';

        return Scaffold(
          backgroundColor: NB.bg,
          body: SafeArea(
            child: Column(
              children: [
                // Custom Neo-Brutalist Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    children: [
                      NBPressable(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: NB.cardDecoration(
                            bg: NB.card,
                            radius: NB.radiusSm,
                            boxShadow: NB.shadowSm,
                          ),
                          child: Icon(Icons.arrow_back_rounded, size: 20, color: NB.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text('settings', style: NB.display(size: 26, color: NB.textPrimary)),
                    ],
                  ),
                ),
                Container(height: 1.5, color: NB.borderBlack),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _sectionHeader('PREFERENCES'),
                      _tile(
                        icon: Icons.palette_rounded,
                        title: 'Appearance',
                        subtitle: '$activeLabel mode',
                        accentColor: NB.electricPurple,
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            backgroundColor: NB.card,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                              side: BorderSide(color: NB.borderBlack, width: 2.5),
                            ),
                            builder: (ctx) => SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 5,
                                      margin: const EdgeInsets.only(bottom: 18),
                                      decoration: BoxDecoration(
                                        color: NB.borderBlack,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                    Text('Appearance', style: NB.heading(size: 20)),
                                    const SizedBox(height: 16),
                                    _themeOption(ctx, Icons.nightlight_round, 'Dark Theme', ThemeMode.dark, themeMode),
                                    const SizedBox(height: 8),
                                    _themeOption(ctx, Icons.wb_sunny_rounded, 'Light Theme', ThemeMode.light, themeMode),
                                    const SizedBox(height: 8),
                                    _themeOption(ctx, Icons.brightness_auto_rounded, 'System Default ($activeLabel)', ThemeMode.system, themeMode),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      _tile(
                        icon: Icons.shield_rounded,
                        title: 'Privacy & Safety',
                        subtitle: 'Your data is anonymous',
                        accentColor: NB.mintGreen,
                        onTap: () => context.push('/settings-privacy'),
                      ),
                      _tile(
                        icon: Icons.info_outline_rounded,
                        title: 'About GreyOut',
                        subtitle: 'v1.0.0 · No labels. Just people.',
                        accentColor: NB.cobaltBlue,
                        onTap: () => context.push('/about'),
                      ),
                      _tile(
                        icon: Icons.support_agent_rounded,
                        title: 'Support & Contact Us',
                        subtitle: 'Get help, report a bug, or message us',
                        accentColor: NB.hotPink,
                        onTap: () => _showSupportSheet(context),
                      ),
                      _tile(
                        icon: Icons.system_update_rounded,
                        title: 'Check for Updates',
                        subtitle: 'Shorebird Code Push · Over-the-air patches',
                        accentColor: NB.acidLime,
                        onTap: () async {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Checking for updates...'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                          final msg = await ShorebirdService().checkForUpdatesManually();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(msg),
                                backgroundColor: NB.deepBlack,
                              ),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      _sectionHeader('ACCOUNT & DANGER ZONE'),
                      _tile(
                        icon: Icons.pause_circle_outline_rounded,
                        title: 'Deactivate Account',
                        subtitle: 'Temporarily hide your profile',
                        accentColor: AppColors.warning,
                        onTap: () => _showDeactivateDialog(context),
                      ),
                      _tile(
                        icon: Icons.delete_forever_rounded,
                        title: 'Delete Account',
                        subtitle: 'Permanently delete your data',
                        color: AppColors.error,
                        accentColor: AppColors.error,
                        onTap: () => _showDeleteDialog(context),
                      ),
                      const SizedBox(height: 10),
                      _tile(
                        icon: Icons.logout_rounded,
                        title: 'Sign Out',
                        color: AppColors.error,
                        accentColor: AppColors.error,
                        onTap: () async {
                          await AuthService().signOut();
                          if (context.mounted) context.go('/auth');
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSupportSheet(BuildContext context) {
    const supportEmail = 'support@greyout.app';
    const categories = ['Account Help', 'Bug Report', 'Safety / Abuse', 'Feedback'];
    String selectedCategory = categories.first;
    final messageCtrl = TextEditingController();
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NB.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: NB.borderBlack, width: 2.5),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 20 + bottomInset),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: NB.borderBlack,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: NB.hotPink,
                            borderRadius: NB.radiusXs,
                            border: Border.all(color: NB.borderBlack, width: 2),
                          ),
                          child: const Icon(
                            Icons.support_agent_rounded,
                            color: NB.deepBlack,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Support & Contact', style: NB.heading(size: 19)),
                              Text(
                                'Send a message to our team or email us directly',
                                style: NB.caption(size: 12, color: NB.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final active = selectedCategory == cat;
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedCategory = cat),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: active ? NB.hotPink : NB.cardSecondary,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: NB.borderBlack, width: 2),
                              boxShadow: active ? NB.shadowSm : null,
                            ),
                            child: Text(
                              cat,
                              style: NB.label(
                                size: 12,
                                color: active ? NB.deepBlack : NB.textPrimary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: messageCtrl,
                      maxLines: 4,
                      maxLength: 600,
                      style: NB.body(size: 14, color: NB.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Describe how we can help...',
                        hintStyle: NB.body(size: 13.5, color: NB.textHint),
                        filled: true,
                        fillColor: NB.cardSecondary,
                        border: OutlineInputBorder(
                          borderRadius: NB.radiusSm,
                          borderSide: const BorderSide(color: NB.borderBlack, width: 2),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: NB.radiusSm,
                          borderSide: const BorderSide(color: NB.borderBlack, width: 2),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: NB.radiusSm,
                          borderSide: const BorderSide(color: NB.hotPink, width: 2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    NBButton(
                      label: isSubmitting ? 'Sending...' : 'Send Support Message →',
                      bg: NB.hotPink,
                      textColor: NB.deepBlack,
                      width: double.infinity,
                      height: 48,
                      isLoading: isSubmitting,
                      onTap: isSubmitting
                          ? null
                          : () async {
                              final text = messageCtrl.text.trim();
                              if (text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Please enter a message first.'),
                                  ),
                                );
                                return;
                              }
                              setSheetState(() => isSubmitting = true);
                              try {
                                final user = FirebaseAuth.instance.currentUser;
                                final ref = FirebaseDatabase.instance
                                    .ref('SupportTickets')
                                    .push();
                                await ref.set({
                                  'ticketId': ref.key,
                                  'userId': user?.uid ?? 'guest',
                                  'email': user?.email ?? '',
                                  'category': selectedCategory,
                                  'message': text,
                                  'status': 'open',
                                  'createdAt': ServerValue.timestamp,
                                });
                                if (ctx.mounted) Navigator.pop(ctx);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Support request sent! Our team will review it soon.'),
                                    ),
                                  );
                                }
                              } catch (_) {
                                setSheetState(() => isSubmitting = false);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Could not send message. Try emailing us directly.'),
                                    ),
                                  );
                                }
                              }
                            },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: NB.cardDecoration(
                        bg: NB.cardSecondary,
                        radius: NB.radiusSm,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.mail_outline_rounded, size: 18, color: NB.textPrimary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              supportEmail,
                              style: NB.mono(size: 12.5, color: NB.textPrimary),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              await Clipboard.setData(const ClipboardData(text: supportEmail));
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Copied support email to clipboard.'),
                                  ),
                                );
                              }
                            },
                            child: Text(
                              'COPY',
                              style: NB.label(size: 11.5, color: NB.electricPurple),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDeactivateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Deactivate Account?', style: AppTextStyles.h3),
        content: Text(
          'Your profile will be hidden from other users. You can reactivate anytime by logging back in.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            child: Text('Cancel', style: AppTextStyles.labelLarge),
            onPressed: () => Navigator.pop(ctx),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final uid = FirebaseAuth.instance.currentUser?.uid;
              if (uid != null) {
                await DatabaseService().updateUserField(uid, 'isActive', false);
              }
              await FirebaseAuth.instance.signOut();
              if (context.mounted) context.go('/auth');
            },
            child: Text('Deactivate', style: AppTextStyles.labelLarge.copyWith(color: AppColors.warning)),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('Delete Account?', style: AppTextStyles.h3.copyWith(color: AppColors.error)),
        content: Text(
          'This action is irreversible. All your posts, comments, and profile data will be permanently deleted.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            child: Text('Cancel', style: AppTextStyles.labelLarge),
            onPressed: () => Navigator.pop(ctx),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _performDelete(context);
            },
            child: Text('Delete', style: AppTextStyles.labelLarge.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  Future<void> _performDelete(BuildContext context) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final uid = user?.uid;
      if (user != null && uid != null) {
        await DatabaseService().deleteUserAccount(uid);
        await user.delete();
      }
      if (context.mounted) context.go('/auth');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Please log out and log back in to verify your identity before deleting.'),
              backgroundColor: AppColors.error,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(e.message ?? 'Failed to delete account.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('An error occurred. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Widget _sectionHeader(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          title,
          style: NB.caption(size: 11, color: NB.textSecondary, weight: FontWeight.w800)
              .copyWith(letterSpacing: 1.5),
        ),
      );

  Widget _themeOption(
    BuildContext ctx,
    IconData icon,
    String title,
    ThemeMode mode,
    ThemeMode current,
  ) {
    final selected = mode == current;
    return NBCard(
      bg: selected ? NB.acidYellow : NB.cardSecondary,
      borderColor: NB.borderBlack,
      shadow: selected ? NB.shadowSm : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () {
        ThemeModeController.instance.setThemeMode(mode);
        Navigator.pop(ctx);
      },
      child: Row(
        children: [
          Icon(icon, size: 20, color: selected ? NB.deepBlack : NB.textPrimary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: NB.label(
                size: 14,
                color: selected ? NB.deepBlack : NB.textPrimary,
              ),
            ),
          ),
          if (selected) const Icon(Icons.check_circle_rounded, color: NB.deepBlack, size: 20),
        ],
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? color,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final fg = color ?? NB.textPrimary;
    final accent = accentColor ?? NB.electricPurple;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: NBCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        borderColor: color != null ? AppColors.error : NB.borderBlack,
        shadow: NB.shadowSm,
        onTap: onTap,
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: NB.radiusXs,
                border: Border.all(
                  color: color != null ? AppColors.error : NB.borderBlack,
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 20, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NB.heading(size: 15, color: fg)),
                  if (subtitle != null)
                    Text(subtitle, style: NB.caption(size: 12)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 18, color: fg),
          ],
        ),
      ),
    );
  }
}
