import 'package:flutter/material.dart';
import '../../theme/nb_design_system.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NB.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Row(
                children: [
                  NBPressable(
                    onTap: () => Navigator.pop(context),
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
                  Text('about', style: NB.display(size: 24, color: NB.textPrimary)),
                ],
              ),
            ),
            Container(height: 1.5, color: NB.borderBlack),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: NBCard(
                    padding: const EdgeInsets.all(28),
                    shadow: NB.shadowLg,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 76,
                          height: 76,
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: NB.radiusSm,
                            border: Border.all(color: NB.borderBlack, width: 2),
                            boxShadow: const [
                              BoxShadow(color: NB.acidLime, offset: Offset(3, 3), blurRadius: 0),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset('assets/images/app_logo.png', fit: BoxFit.cover),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: NB.cardDecoration(
                            bg: NB.electricPurple,
                            borderColor: NB.borderBlack,
                            boxShadow: NB.shadowSm,
                          ),
                          child: Text(
                            'grey/out',
                            style: NB.display(size: 32, color: Colors.white),
                          ),
                        ),
                        const SizedBox(height: 20),
                        NBChip(
                          label: 'v1.0.0 · Neo-Brutalist Edition',
                          bg: NB.acidYellow,
                          textColor: NB.deepBlack,
                          borderColor: NB.borderBlack,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No seniors. No juniors. No labels. Just people.',
                          textAlign: TextAlign.center,
                          style: NB.heading(size: 16, color: NB.textPrimary),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Built for college students who want to be real without being known.',
                          textAlign: TextAlign.center,
                          style: NB.body(size: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
