import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../models/atrium_survey_model.dart';
import '../../theme/nb_design_system.dart';

/// AtriumSurveyScreen
///
/// An engaging, conversational 7-question personality and compatibility survey
/// required prior to entering Atrium matching.
class AtriumSurveyScreen extends StatefulWidget {
  const AtriumSurveyScreen({super.key});

  @override
  State<AtriumSurveyScreen> createState() => _AtriumSurveyScreenState();
}

class _AtriumSurveyScreenState extends State<AtriumSurveyScreen> {
  final _fbDb = FirebaseDatabase.instance;
  final List<AtriumQuestion> _questions = AtriumSurveyData.questions;

  int _currentStep = 0;
  final Map<String, String> _selectedAnswers = {};
  bool _isLoadingInitial = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadExistingSurvey();
  }

  Future<void> _loadExistingSurvey() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) context.go('/auth');
      return;
    }

    try {
      final snap = await _fbDb.ref('Users/${user.uid}/atriumSurvey').get();
      if (snap.exists && snap.value != null && mounted) {
        final survey = AtriumSurveyModel.fromJson(
          Map<dynamic, dynamic>.from(snap.value as Map),
        );
        setState(() {
          _selectedAnswers.addAll(survey.answers);
        });
      }
    } catch (_) {
      // If fetching fails or no previous survey, start fresh
    } finally {
      if (mounted) {
        setState(() => _isLoadingInitial = false);
      }
    }
  }

  Future<void> _submitSurvey() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) context.go('/auth');
      return;
    }

    // Verify all 7 questions have answers
    for (final q in _questions) {
      if (!_selectedAnswers.containsKey(q.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please answer all 7 questions before entering Atrium.',
              style: NB.body(size: 13, color: NB.deepBlack, weight: FontWeight.w600),
            ),
            backgroundColor: NB.acidLime,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final surveyModel = AtriumSurveyModel(
        status: 'completed',
        completedAt: DateTime.now().millisecondsSinceEpoch,
        answers: _selectedAnswers,
      );

      await _fbDb
          .ref('Users/${user.uid}/atriumSurvey')
          .set(surveyModel.toJson());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Survey preferences saved! Welcome to Atrium.',
              style: NB.body(size: 13, color: Colors.white, weight: FontWeight.w600),
            ),
            backgroundColor: NB.electricPurple,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/heart');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to save preferences: $e',
              style: NB.body(size: 13, color: Colors.white, weight: FontWeight.w600),
            ),
            backgroundColor: NB.hotPinkContainer,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _nextStep() {
    if (_currentStep < _questions.length - 1) {
      setState(() => _currentStep++);
    } else {
      _submitSurvey();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingInitial) {
      return Scaffold(
        backgroundColor: NB.bg,
        body: const Center(
          child: CircularProgressIndicator(color: NB.acidLime),
        ),
      );
    }

    final question = _questions[_currentStep];
    final selectedKey = _selectedAnswers[question.id];
    final progress = (_currentStep + 1) / _questions.length;
    final isLastQuestion = _currentStep == _questions.length - 1;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _previousStep();
        }
      },
      child: Scaffold(
        backgroundColor: NB.bg,
      appBar: AppBar(
        backgroundColor: NB.surfaceLowest,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: NBPressable(
              onTap: _previousStep,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: NB.surfaceContainer,
                  borderRadius: NB.radiusSm,
                  border: Border.all(color: NB.outlineVariant, width: 1.5),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: NB.textPrimary,
                  size: 16,
                ),
              ),
            ),
          ),
        ),
        title: Text(
          'VIBE CALIBRATION',
          style: NB.heading(size: 18, color: NB.textPrimary),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: NB.acidLime,
                  borderRadius: NB.radiusXs,
                  border: Border.all(color: NB.borderBlack, width: 1.5),
                ),
                child: Text(
                  '${_currentStep + 1} / ${_questions.length}',
                  style: NB.mono(size: 11, color: NB.deepBlack),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(8),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
            child: Container(
              height: 6,
              decoration: BoxDecoration(
                color: NB.surfaceHigh,
                borderRadius: NB.radiusXs,
                border: Border.all(color: NB.borderBlack, width: 1),
              ),
              child: ClipRRect(
                borderRadius: NB.radiusXs,
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.transparent,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(NB.acidLime),
                ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question Header Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: NB.card,
                        borderRadius: NB.radiusMd,
                        border:
                            Border.all(color: NB.hotPinkContainer, width: 2.5),
                        boxShadow: NB.shadowPink,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NBTiltPill(
                            label: 'QUESTION 0${_currentStep + 1}',
                            bg: NB.hotPinkContainer,
                            textColor: Colors.white,
                            angleRadians: -0.015,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            question.title,
                            style: NB.heading(size: 19, color: NB.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            question.subtitle,
                            style: NB.body(size: 13, color: NB.textSecondary),
                          ),
                        ],
                      ),
                    )
                        .animate(key: ValueKey(question.id))
                        .fadeIn()
                        .slideY(begin: 0.05, end: 0),

                    const SizedBox(height: 20),

                    Text(
                      'SELECT YOUR FREQUENCY',
                      style: NB.mono(size: 10, color: NB.textHint),
                    ),

                    const SizedBox(height: 12),

                    // Options list
                    ...question.options.map((option) {
                      final isSelected = selectedKey == option.key;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedAnswers[question.id] = option.key;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? NB.surfaceContainer
                                : NB.surfaceLow,
                            borderRadius: NB.radiusSm,
                            border: Border.all(
                              color: isSelected
                                  ? NB.acidLime
                                  : NB.borderBlack,
                              width: isSelected ? 2.5 : 2,
                            ),
                            boxShadow: isSelected ? NB.shadowYellow : NB.shadowSm,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: NB.surfaceBase,
                                  borderRadius: NB.radiusXs,
                                  border: Border.all(
                                      color: NB.outlineVariant, width: 1.5),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  option.emoji,
                                  style: const TextStyle(fontSize: 22),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      option.label,
                                      style: NB.title(
                                        size: 15,
                                        color: isSelected
                                            ? NB.accentLimeInk
                                            : NB.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      option.description,
                                      style: NB.body(
                                        size: 12.5,
                                        color: NB.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  borderRadius: NB.radiusXs,
                                  border: Border.all(
                                    color: isSelected
                                        ? NB.borderBlack
                                        : NB.outlineVariant,
                                    width: 2,
                                  ),
                                  color: isSelected
                                      ? NB.acidLime
                                      : Colors.transparent,
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                        color: NB.deepBlack,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // Bottom Navigation Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: NB.surfaceLowest,
                border: Border(
                  top: BorderSide(color: NB.surfaceHigh, width: 1.5),
                ),
              ),
              child: Row(
                children: [
                  if (_currentStep > 0) ...[
                    NBButton(
                      label: 'PREV',
                      bg: NB.surfaceHigh,
                      textColor: NB.textPrimary,
                      borderColor: NB.purpleLight,
                      width: 96,
                      height: 50,
                      shadow: NB.shadowSm,
                      onTap: _previousStep,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: NBButton(
                      label: isLastQuestion
                          ? 'UNLOCK ATRIUM →'
                          : 'NEXT QUESTION →',
                      bg: selectedKey != null
                          ? (isLastQuestion
                              ? NB.hotPinkContainer
                              : NB.electricPurple)
                          : NB.surfaceHigh,
                      textColor:
                          selectedKey != null ? Colors.white : NB.textHint,
                      height: 50,
                      isLoading: _isSaving,
                      shadow: selectedKey != null ? NB.shadow : const [],
                      onTap: selectedKey == null || _isSaving ? null : _nextStep,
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
}
}
