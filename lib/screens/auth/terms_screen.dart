import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/nb_design_system.dart';

class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  bool _accepted = false;

  static const _termsBody = '''
1. ACCEPTANCE OF TERMS
By accessing or using Grey Out ("the App"), you agree to be bound by these Terms & Conditions. If you do not agree, do not use the App.

2. ELIGIBILITY & IDENTITY VERIFICATION
You must be at least 13 years of age to use the App. By using the App, you represent that you meet this requirement. Government identity verification uses one-way cryptographic hashing to protect your real identity.

3. ANONYMOUS NATURE
The App is designed for anonymous interaction. You agree not to attempt to de-anonymize, dox, harass, or expose the real identity of other users. Your posts, vents, and chats cannot be directly traced to your personal identity by peers or faculty.

4. USER CONDUCT & ZERO TOLERANCE
You agree not to:
- Post illegal, abusive, defamatory, or hateful content
- Impersonate any person or entity
- Engage in cyberbullying, targeted harassment, or threats
- Share personally identifiable information (PII) about yourself or others
- Post commercial spam or automated bot activity
- Attempt to compromise the security or anonymity architecture of the platform

5. CONTENT GUIDELINES
All content posted in Grey Out must comply with campus safety standards. We enforce strict moderation to remove prohibited material:
- Violence, self-harm encouragement, or explicit content
- Doxxing, phone numbers, or private social media handles
- Hate speech or discrimination of any kind

6. PRIVACY & DATA POLICY
Your privacy is our core architecture. We do not sell your personal data or link anonymous activity back to your real student credentials.

7. ACCOUNT SANCTIONS
Violations of these guidelines will result in temporary lockouts or permanent bans from the campus network.

8. GOVERNING LAW
These Terms shall be governed by and construed in accordance with applicable laws.
''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  NBPressable(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: NB.surfaceCard,
                        borderRadius: NB.radiusXs,
                        border: Border.all(color: NB.borderBlack, width: 2),
                        boxShadow: NB.shadowSm,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: NB.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TERMS & CONDITIONS',
                          style: NB.heading(
                            size: 16,
                            color: NB.textPrimary,
                            weight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'COMMUNITY GUIDELINES & PROTOCOL',
                          style: NB.caption(size: 10, color: NB.accentPurpleInk),
                        ),
                      ],
                    ),
                  ),
                  NBTiltPill(
                    label: 'LEGAL // ZERO-LOG',
                    bg: NB.acidLime,
                    textColor: NB.deepBlack,
                    angleRadians: 0.02,
                  ),
                ],
              ),
            ),

            // Document View
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: NBCard(
                  bg: NB.surfaceCard,
                  borderColor: NB.borderBlack,
                  borderWidth: NB.borderWidthThick,
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Document Top Tag
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: NB.surfaceContainer,
                            borderRadius: NB.radiusXs,
                            border: Border.all(color: NB.borderBlack, width: 1.5),
                          ),
                          child: Text(
                            'GREYOUT CAMPUS OPERATING CONTRACT // V2.0',
                            style: NB.mono(size: 10, color: NB.acidLime, weight: FontWeight.w800),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Document Body
                        SelectableText(
                          _termsBody,
                          style: NB.body(
                            size: 13,
                            color: NB.textSecondary,
                          ).copyWith(height: 1.65),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Acceptance Box
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              decoration: BoxDecoration(
                color: NB.surfaceCard,
                border: const Border(
                  top: BorderSide(color: NB.borderBlack, width: NB.borderWidthThick),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Tactile Checkbox Row
                  GestureDetector(
                    onTap: () => setState(() => _accepted = !_accepted),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Brutalist Square Checkbox
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: _accepted ? NB.acidLime : NB.surfaceContainer,
                            borderRadius: NB.radiusXs,
                            border: Border.all(
                              color: NB.borderBlack,
                              width: 2,
                            ),
                            boxShadow: _accepted ? NB.shadowSm : null,
                          ),
                          alignment: Alignment.center,
                          child: _accepted
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: NB.deepBlack,
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'I agree to the Community Guidelines, Terms of Service, and Zero-Log Anonymity Policy.',
                            style: NB.body(
                              size: 12,
                              color: NB.textPrimary,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Accept & Continue Button
                  NBPressable(
                    onTap: _accepted ? _accept : null,
                    child: Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        color: _accepted ? NB.acidLime : NB.surfaceHigh,
                        borderRadius: NB.radiusSm,
                        border: Border.all(
                          color: NB.borderBlack,
                          width: NB.borderWidthThick,
                        ),
                        boxShadow: _accepted ? NB.shadow : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'ACCEPT & CONTINUE →',
                        style: NB.heading(
                          size: 15,
                          color: _accepted ? NB.deepBlack : NB.textHint,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _accept() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('terms_accepted', true);
    if (mounted) context.go('/auth');
  }
}
