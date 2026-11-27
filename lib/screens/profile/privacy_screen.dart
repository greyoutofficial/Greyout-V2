import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bg = const Color(0xFF0A0710);
    final text = const Color(0xFFE0DEEB);
    final muted = const Color(0xFF8F8CA7);
    final accent = const Color(0xFF9D7BFF);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Privacy Policy', style: GoogleFonts.syne(
          fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white,
        )),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('1. Information We Collect', 'We collect only the minimal information required to provide our anonymous social platform:\n\n'
                '• Email address — for account creation and verification purposes only\n'
                '• College name — to group you with peers from your institution\n'
                '• Anonymous username — a randomly assigned or chosen alias visible to others\n'
                '• Profile information you voluntarily provide (batch year, current year, gender)\n'
                '• Chat messages and posts — stored securely and not linked to your real identity\n'
                '• Usage data — login timestamps for streak calculation', bg, text, muted, accent),
            _divider(),
            _section('2. How We Use Your Information', 'Your data is used solely to operate and improve the platform:\n\n'
                '• To match you with peers for anonymous conversations\n'
                '• To display relevant content from your college community\n'
                '• To calculate engagement streaks and rewards\n'
                '• To detect and prevent abuse, harassment, and policy violations\n'
                '• To send push notifications for messages and connection requests\n\n'
                'We do not use your data for advertising, profiling, or selling to third parties.', bg, text, muted, accent),
            _divider(),
            _section('3. Anonymity', 'Anonymity is the core of our platform:\n\n'
                '• Your real name, email, and phone number are never displayed to other users\n'
                '• All profiles use anonymous usernames — no real-identity information is visible\n'
                '• Chat sessions are identified by anonymous names only\n'
                '• We do not require real name verification for standard usage\n'
                '• Your anonymous name can be changed periodically\n\n'
                'However, anonymity does not mean immunity. Illegal activity, harassment, or abuse '
                'may be investigated using server logs, and offending accounts may be permanently banned.', bg, text, muted, accent),
            _divider(),
            _section('4. Data Storage & Security', 'We take data security seriously:\n\n'
                '• All data is encrypted in transit using HTTPS/SSL\n'
                '• Chat messages are stored on Firebase Realtime Database with security rules\n'
                '• Passwords are handled by Firebase Authentication — we never store them\n'
                '• Server logs may retain limited metadata for abuse prevention\n'
                '• We implement access controls to prevent unauthorized data access\n\n'
                'While we follow industry best practices, no online service can guarantee absolute security.', bg, text, muted, accent),
            _divider(),
            _section('5. Data Sharing', 'We do not sell, trade, or share your personal data with third parties except:\n\n'
                '• When required by law enforcement with valid legal process\n'
                '• To protect our rights, property, or safety, or that of our users\n'
                '• With your explicit consent\n\n'
                'We use Firebase (Google) as our infrastructure provider. Google\'s privacy policy '
                'applies to data stored on their servers.', bg, text, muted, accent),
            _divider(),
            _section('6. Your Rights & Control', 'You have full control over your data:\n\n'
                '• View your data anytime from your profile\n'
                '• Delete your posts individually from the My Posts section\n'
                '• Deactivate your account temporarily from Settings\n'
                '• Delete your account and all associated data permanently from Settings\n'
                '• Block users who you do not wish to communicate with\n\n'
                'Account deletion removes your user profile, posts, and activity history. '
                'Some server logs may be retained for abuse prevention purposes.', bg, text, muted, accent),
            _divider(),
            _section('7. Push Notifications', 'We use Firebase Cloud Messaging for push notifications:\n\n'
                '• Notifications include: new messages, connection requests, session updates\n'
                '• You can mute individual group chats from the Spaces screen\n'
                '• Notification permissions can be revoked from your device settings at any time\n'
                '• We do not use notifications for advertising or promotional purposes', bg, text, muted, accent),
            _divider(),
            _section('8. Changes to This Policy', 'We may update this privacy policy from time to time. '
                'Significant changes will be communicated through the app. '
                'Continued use of the platform after changes constitutes acceptance of the updated policy.\n\n'
                'Last updated: May 2026', bg, text, muted, accent),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, String body, Color bg, Color text, Color muted, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: GoogleFonts.dmSans(
          fontSize: 17, fontWeight: FontWeight.w700, color: accent,
        )),
        const SizedBox(height: 8),
        Text(body, style: GoogleFonts.dmSans(
          fontSize: 13, color: muted, height: 1.6,
        )),
      ],
    );
  }

  Widget _divider() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Divider(color: Colors.white.withValues(alpha: 0.06)),
  );
}
