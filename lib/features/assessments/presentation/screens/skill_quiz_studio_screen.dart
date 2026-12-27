import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/learning_resources/provider/learning_resources_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';

class _QuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  const _QuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}

class _InterviewPrompt {
  final String prompt;
  final String difficulty;
  final List<String> expectedKeywords;
  final String modelAnswer;

  const _InterviewPrompt({
    required this.prompt,
    required this.difficulty,
    required this.expectedKeywords,
    required this.modelAnswer,
  });
}

class _InterviewFeedback {
  final int score;
  final List<String> covered;
  final List<String> missed;
  final String modelAnswer;

  const _InterviewFeedback({
    required this.score,
    required this.covered,
    required this.missed,
    required this.modelAnswer,
  });
}

class _StudioState {
  final int tabIndex;
  final int questionIndex;
  final Map<int, int> selectedAnswers;
  final bool quizSubmitted;
  final int interviewIndex;
  final _InterviewFeedback? interviewFeedback;
  final bool isListening;
  final bool isSpeakingQuestion;
  final String? voiceStatus;

  const _StudioState({
    this.tabIndex = 0,
    this.questionIndex = 0,
    this.selectedAnswers = const {},
    this.quizSubmitted = false,
    this.interviewIndex = 0,
    this.interviewFeedback,
    this.isListening = false,
    this.isSpeakingQuestion = false,
    this.voiceStatus,
  });

  _StudioState copyWith({
    int? tabIndex,
    int? questionIndex,
    Map<int, int>? selectedAnswers,
    bool? quizSubmitted,
    int? interviewIndex,
    _InterviewFeedback? interviewFeedback,
    bool clearFeedback = false,
    bool? isListening,
    bool? isSpeakingQuestion,
    String? voiceStatus,
    bool clearVoiceStatus = false,
  }) {
    return _StudioState(
      tabIndex: tabIndex ?? this.tabIndex,
      questionIndex: questionIndex ?? this.questionIndex,
      selectedAnswers: selectedAnswers ?? this.selectedAnswers,
      quizSubmitted: quizSubmitted ?? this.quizSubmitted,
      interviewIndex: interviewIndex ?? this.interviewIndex,
      interviewFeedback: clearFeedback
          ? null
          : (interviewFeedback ?? this.interviewFeedback),
      isListening: isListening ?? this.isListening,
      isSpeakingQuestion: isSpeakingQuestion ?? this.isSpeakingQuestion,
      voiceStatus: clearVoiceStatus ? null : (voiceStatus ?? this.voiceStatus),
    );
  }
}

class _StudioNotifier extends AutoDisposeNotifier<_StudioState> {
  @override
  _StudioState build() => const _StudioState();

  void setTab(int idx) => state = state.copyWith(tabIndex: idx.clamp(0, 1));

  void selectOption(int qIndex, int optionIndex) {
    if (state.quizSubmitted) return;
    state = state.copyWith(
      selectedAnswers: {...state.selectedAnswers, qIndex: optionIndex},
    );
  }

  void submitQuiz() => state = state.copyWith(quizSubmitted: true);

  void resetQuiz() => state = state.copyWith(
    selectedAnswers: const {},
    quizSubmitted: false,
    questionIndex: 0,
  );

  void nextInterviewPrompt(int total) {
    state = state.copyWith(
      interviewIndex: (state.interviewIndex + 1) % total,
      clearFeedback: true,
      clearVoiceStatus: true,
    );
  }

  void setListening(bool value, {String? status}) {
    state = state.copyWith(
      isListening: value,
      voiceStatus: status,
      clearVoiceStatus: status == null,
    );
  }

  void setSpeakingQuestion(bool value) {
    state = state.copyWith(isSpeakingQuestion: value);
  }

  void evaluateInterviewAnswer(String answer, _InterviewPrompt prompt) {
    final lower = answer.toLowerCase();
    final covered = <String>[];
    final missed = <String>[];

    for (final kw in prompt.expectedKeywords) {
      if (lower.contains(kw.toLowerCase())) {
        covered.add(kw);
      } else {
        missed.add(kw);
      }
    }

    final keywordRatio = prompt.expectedKeywords.isEmpty
        ? 0.5
        : covered.length / prompt.expectedKeywords.length;
    final lengthBonus = answer.trim().length >= 80
        ? 25
        : (answer.trim().length >= 30 ? 15 : 5);
    final score = ((keywordRatio * 75) + lengthBonus).round().clamp(15, 100);

    state = state.copyWith(
      interviewFeedback: _InterviewFeedback(
        score: score,
        covered: covered,
        missed: missed,
        modelAnswer: prompt.modelAnswer,
      ),
    );
  }
}

final _studioProvider =
    AutoDisposeNotifierProvider<_StudioNotifier, _StudioState>(
      _StudioNotifier.new,
    );

class SkillQuizStudioScreen extends ConsumerStatefulWidget {
  final int initialTab;

  const SkillQuizStudioScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<SkillQuizStudioScreen> createState() =>
      _SkillQuizStudioScreenState();
}

class _SkillQuizStudioScreenState extends ConsumerState<SkillQuizStudioScreen> {
  late final TextEditingController _answerCtrl;
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _speechReady = false;
  String _baseTextBeforeSpeech = '';

  @override
  void initState() {
    super.initState();
    _answerCtrl = TextEditingController();
    _tts.setCompletionHandler(() {
      if (mounted) {
        ref.read(_studioProvider.notifier).setSpeakingQuestion(false);
      }
    });
    if (widget.initialTab != 0) {
      Future.microtask(
        () => ref.read(_studioProvider.notifier).setTab(widget.initialTab),
      );
    }
  }

  @override
  void dispose() {
    try {
      _speech.stop();
    } catch (_) {}
    try {
      _tts.stop();
    } catch (_) {}
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleVoiceCapture() async {
    final studio = ref.read(_studioProvider);
    final notifier = ref.read(_studioProvider.notifier);

    try {
      if (studio.isListening) {
        await _speech.stop();
        notifier.setListening(false);
        return;
      }

      try {
        await _tts.stop();
      } catch (_) {}
      notifier.setSpeakingQuestion(false);

      if (!_speechReady) {
        _speechReady = await _speech.initialize(
          onStatus: (status) {
            if ((status == 'done' || status == 'notListening') && mounted) {
              ref.read(_studioProvider.notifier).setListening(false);
            }
          },
          onError: (err) {
            if (mounted) {
              ref
                  .read(_studioProvider.notifier)
                  .setListening(false, status: 'Mic error: ${err.errorMsg}');
            }
          },
        );
      }

      if (!_speechReady) {
        notifier.setListening(
          false,
          status:
              'Speech recognition unavailable or microphone permission denied.',
        );
        return;
      }

      _baseTextBeforeSpeech = _answerCtrl.text.trim();
      notifier.setListening(
        true,
        status: 'Listening... speak your answer clearly',
      );

      await _speech.listen(
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: true,
        ),
        onResult: (result) {
          final spoken = result.recognizedWords.trim();
          final combined = _baseTextBeforeSpeech.isEmpty
              ? spoken
              : '$_baseTextBeforeSpeech $spoken';
          _answerCtrl.value = TextEditingValue(
            text: combined,
            selection: TextSelection.collapsed(offset: combined.length),
          );
        },
      );
    } catch (_) {
      notifier.setListening(
        false,
        status:
            'Voice plugin needs a full app restart (Stop & Run again to rebuild APK).',
      );
    }
  }

  Future<void> _speakPrompt(String promptText) async {
    final studio = ref.read(_studioProvider);
    final notifier = ref.read(_studioProvider.notifier);
    try {
      if (studio.isSpeakingQuestion) {
        await _tts.stop();
        notifier.setSpeakingQuestion(false);
        return;
      }
      if (studio.isListening) {
        await _speech.stop();
        notifier.setListening(false);
      }
      notifier.setSpeakingQuestion(true);
      await _tts.setLanguage('en-US');
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(0.48);
      await _tts.speak(promptText);
    } catch (_) {
      notifier.setSpeakingQuestion(false);
      notifier.setListening(
        false,
        status:
            'Voice plugin not loaded yet — Stop the app and do a fresh Run (full rebuild).',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProfileProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final studio = ref.watch(_studioProvider);
    final stack = LearningResourcesNotifier.mapCareerTrackToStack(
      student.targetCareer,
    );
    final activeStack = stack == 'All' ? 'Flutter' : stack;

    final questions = _questionsForStack(activeStack);
    final prompts = _interviewsForStack(activeStack);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('$activeStack Assessment Studio'),
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 10.h),
            child: Container(
              padding: EdgeInsets.all(4.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Row(
                children: [
                  _segBtn(
                    label: 'Skill Quiz (${questions.length} Qs)',
                    selected: studio.tabIndex == 0,
                    color: palette.primary,
                    onTap: () => ref.read(_studioProvider.notifier).setTab(0),
                  ),
                  _segBtn(
                    label: 'AI Mock Interview',
                    selected: studio.tabIndex == 1,
                    color: palette.primary,
                    onTap: () => ref.read(_studioProvider.notifier).setTab(1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: studio.tabIndex == 0
                ? _buildQuizBody(
                    questions: questions,
                    studio: studio,
                    palette: palette,
                  )
                : _buildInterviewBody(
                    prompts: prompts,
                    studio: studio,
                    palette: palette,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _segBtn({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColor.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuizBody({
    required List<_QuizQuestion> questions,
    required _StudioState studio,
    required CareerTrackThemePalette palette,
  }) {
    int correctCount = 0;
    if (studio.quizSubmitted) {
      for (int i = 0; i < questions.length; i++) {
        if (studio.selectedAnswers[i] == questions[i].correctIndex) {
          correctCount++;
        }
      }
    }
    final pct = questions.isEmpty
        ? 0
        : ((correctCount / questions.length) * 100).round();
    final earnedBadge = pct >= 90
        ? 'Advanced Verified'
        : (pct >= 65 ? 'Intermediate Verified' : 'Elementary Verified');

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (studio.quizSubmitted) ...[
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                gradient: palette.heroGradient,
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LearnovaBadgePill(
                    label: earnedBadge.toUpperCase(),
                    foregroundColor: AppColor.mastered,
                    backgroundColor: AppColor.masteredLight,
                    icon: Icons.verified_rounded,
                  ),
                  10.verticalSpace,
                  Text(
                    'Score: $correctCount / ${questions.length} ($pct%)',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  6.verticalSpace,
                  Text(
                    'Review the explanations below to lock in any missed concepts.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),
            16.verticalSpace,
          ],
          ...List.generate(questions.length, (qIdx) {
            final q = questions[qIdx];
            final chosen = studio.selectedAnswers[qIdx];
            return Container(
              margin: EdgeInsets.only(bottom: 14.h),
              padding: EdgeInsets.all(15.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Q${qIdx + 1}. ${q.question}',
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                      height: 1.35,
                    ),
                  ),
                  10.verticalSpace,
                  ...List.generate(q.options.length, (optIdx) {
                    final isSelected = chosen == optIdx;
                    final isCorrect = optIdx == q.correctIndex;
                    Color borderColor = AppColor.cardBorder;
                    Color bgColor = AppColor.surfaceLight;

                    if (studio.quizSubmitted) {
                      if (isCorrect) {
                        borderColor = AppColor.mastered;
                        bgColor = AppColor.masteredLight;
                      } else if (isSelected) {
                        borderColor = AppColor.missing;
                        bgColor = AppColor.missingLight;
                      }
                    } else if (isSelected) {
                      borderColor = palette.primary;
                      bgColor = palette.primarySubtle;
                    }

                    return Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: GestureDetector(
                        onTap: () => ref
                            .read(_studioProvider.notifier)
                            .selectOption(qIdx, optIdx),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 10.h,
                          ),
                          decoration: BoxDecoration(
                            color: bgColor,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(color: borderColor, width: 1.2),
                          ),
                          child: Text(
                            q.options[optIdx],
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: isSelected || (studio.quizSubmitted && isCorrect)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColor.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  if (studio.quizSubmitted) ...[
                    6.verticalSpace,
                    Text(
                      'Explanation: ${q.explanation}',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AppColor.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
          10.verticalSpace,
          if (!studio.quizSubmitted)
            LearnovaPrimaryButton(
              id: 'submit_skill_quiz_btn',
              label: 'Submit & Grade Assessment',
              backgroundColor: palette.primary,
              leadingIcon: Icons.fact_check_rounded,
              onPressed: studio.selectedAnswers.length == questions.length
                  ? () => ref.read(_studioProvider.notifier).submitQuiz()
                  : null,
            )
          else
            LearnovaOutlinedButton(
              id: 'retake_skill_quiz_btn',
              label: 'Retake Assessment',
              leadingIcon: Icons.refresh_rounded,
              onPressed: () => ref.read(_studioProvider.notifier).resetQuiz(),
            ),
        ],
      ),
    );
  }

  Widget _buildInterviewBody({
    required List<_InterviewPrompt> prompts,
    required _StudioState studio,
    required CareerTrackThemePalette palette,
  }) {
    final prompt = prompts[studio.interviewIndex % prompts.length];
    final fb = studio.interviewFeedback;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(18.r),
            decoration: BoxDecoration(
              gradient: palette.heroGradient,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LearnovaBadgePill(
                      label: 'INTERVIEW ROUND • ${prompt.difficulty.toUpperCase()}',
                      foregroundColor: palette.accent,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      icon: Icons.record_voice_over_rounded,
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: studio.isSpeakingQuestion
                          ? 'Stop Reading'
                          : 'Read Question Aloud',
                      onPressed: () => _speakPrompt(prompt.prompt),
                      icon: Icon(
                        studio.isSpeakingQuestion
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        color: Colors.white,
                        size: 20.r,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                12.verticalSpace,
                Text(
                  prompt.prompt,
                  style: TextStyle(
                    fontSize: 15.5.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          16.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Technical Answer',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              GestureDetector(
                onTap: _toggleVoiceCapture,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: studio.isListening
                        ? AppColor.missing
                        : palette.primarySubtle,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        studio.isListening
                            ? Icons.stop_rounded
                            : Icons.mic_rounded,
                        size: 15.r,
                        color: studio.isListening
                            ? Colors.white
                            : palette.primary,
                      ),
                      5.horizontalSpace,
                      Text(
                        studio.isListening ? 'Stop Mic' : 'Speak Answer',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: studio.isListening
                              ? Colors.white
                              : palette.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (studio.voiceStatus != null) ...[
            6.verticalSpace,
            Text(
              studio.voiceStatus!,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: studio.isListening ? AppColor.missing : AppColor.textMuted,
              ),
            ),
          ],
          8.verticalSpace,
          TextField(
            controller: _answerCtrl,
            maxLines: 6,
            style: TextStyle(fontSize: 12.5.sp, color: AppColor.textPrimary),
            decoration: const InputDecoration(
              hintText:
                  'Explain your architectural tradeoffs, complexity, and edge cases clearly...',
            ),
          ),
          14.verticalSpace,
          Row(
            children: [
              Expanded(
                child: LearnovaPrimaryButton(
                  id: 'evaluate_interview_answer_btn',
                  label: 'Evaluate Answer',
                  backgroundColor: palette.primary,
                  leadingIcon: Icons.auto_awesome_rounded,
                  onPressed: () {
                    if (_answerCtrl.text.trim().isEmpty) return;
                    ref
                        .read(_studioProvider.notifier)
                        .evaluateInterviewAnswer(_answerCtrl.text, prompt);
                  },
                ),
              ),
              10.horizontalSpace,
              OutlinedButton.icon(
                onPressed: () {
                  _answerCtrl.clear();
                  ref
                      .read(_studioProvider.notifier)
                      .nextInterviewPrompt(prompts.length);
                },
                icon: const Icon(Icons.skip_next_rounded),
                label: const Text('Next'),
              ),
            ],
          ),
          if (fb != null) ...[
            18.verticalSpace,
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: palette.primary.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'AI Rubric Score: ${fb.score}/100',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w900,
                          color: fb.score >= 75
                              ? AppColor.mastered
                              : AppColor.warning,
                        ),
                      ),
                    ],
                  ),
                  10.verticalSpace,
                  if (fb.covered.isNotEmpty) ...[
                    Text(
                      'Key Concepts Covered:',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.mastered,
                      ),
                    ),
                    6.verticalSpace,
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: fb.covered
                          .map(
                            (k) => Chip(
                              label: Text(k, style: TextStyle(fontSize: 10.5.sp)),
                              backgroundColor: AppColor.masteredLight,
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                    10.verticalSpace,
                  ],
                  if (fb.missed.isNotEmpty) ...[
                    Text(
                      'Concepts to Mention Next Time:',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.missing,
                      ),
                    ),
                    6.verticalSpace,
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 6.h,
                      children: fb.missed
                          .map(
                            (k) => Chip(
                              label: Text(k, style: TextStyle(fontSize: 10.5.sp)),
                              backgroundColor: AppColor.missingLight,
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                    10.verticalSpace,
                  ],
                  Text(
                    'Model Senior Answer:',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  4.verticalSpace,
                  Text(
                    fb.modelAnswer,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColor.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static List<_QuizQuestion> _questionsForStack(String stack) {
    if (stack == 'Backend') {
      return const [
        _QuizQuestion(
          question:
              'Which PostgreSQL feature enforces per-user data isolation directly at the database engine layer?',
          options: [
            'Row Level Security (RLS)',
            'CORS Headers',
            'B-Tree Indexing',
            'Connection Pooling',
          ],
          correctIndex: 0,
          explanation:
              'RLS evaluates SQL policies per row using auth.uid(), preventing unauthorized reads/writes even if client queries are tampered.',
        ),
        _QuizQuestion(
          question:
              'Why is Docker multi-stage build recommended for Node.js/NestJS production containers?',
          options: [
            'It removes TypeScript compiler & devDependencies from the final runtime image',
            'It replaces PostgreSQL with SQLite',
            'It disables HTTPS',
            'It doubles container memory usage',
          ],
          correctIndex: 0,
          explanation:
              'Multi-stage builds keep production images small, fast to deploy, and with a smaller security attack surface.',
        ),
        _QuizQuestion(
          question: 'Which HTTP status code indicates a rate limit was exceeded?',
          options: ['401', '403', '429', '502'],
          correctIndex: 2,
          explanation: '429 Too Many Requests signals clients to back off and retry later.',
        ),
      ];
    }

    if (stack == 'Machine Learning' || stack == 'Data Science') {
      return const [
        _QuizQuestion(
          question: 'Why should feature scaling be fit ONLY on the training split?',
          options: [
            'To prevent data leakage from the validation/test distribution',
            'To speed up matplotlib rendering',
            'Because test sets cannot contain floats',
            'To increase overfitting',
          ],
          correctIndex: 0,
          explanation:
              'Fitting scalers on the full dataset leaks test statistics into training and inflates evaluation metrics.',
        ),
        _QuizQuestion(
          question: 'Which metric is most informative on a heavily imbalanced binary classifier?',
          options: ['Raw Accuracy', 'Precision-Recall / F1 Score', 'Mean Squared Error', 'R-squared'],
          correctIndex: 1,
          explanation:
              'On imbalanced datasets, raw accuracy can be misleadingly high; Precision, Recall, and F1 measure minority-class quality.',
        ),
        _QuizQuestion(
          question: 'In gradient boosting (XGBoost), each new tree is trained primarily to:',
          options: [
            'Predict the residual errors of the previous ensemble',
            'Replace the first tree randomly',
            'Drop half the columns permanently',
            'Normalize image pixels',
          ],
          correctIndex: 0,
          explanation:
              'Gradient boosting fits sequential weak learners to the negative gradient (residuals) of the loss function.',
        ),
      ];
    }

    // Default: Flutter / General Software Engineering
    return const [
      _QuizQuestion(
        question:
            'In Riverpod, why is `ref.watch(provider.select((s) => s.field))` preferred in large widgets?',
        options: [
          'It rebuilds the widget only when that specific field changes',
          'It caches widgets to disk',
          'It disables hot reload',
          'It bypasses immutable state',
        ],
        correctIndex: 0,
        explanation:
            'Selector subscriptions prevent unnecessary widget tree rebuilds when unrelated fields in a state object update.',
      ),
      _QuizQuestion(
        question:
            'Why should heavy image cropping or JSON parsing run inside `Isolate.run(...)` in Flutter?',
        options: [
          'To keep the UI thread free and prevent dropped frames / jank',
          'To access Android permissions',
          'To reduce APK file size',
          'Because Dart does not support async/await',
        ],
        correctIndex: 0,
        explanation:
            'Moving CPU-bound work to a background isolate keeps the 60/120 FPS UI thread responsive.',
      ),
      _QuizQuestion(
        question:
            'In Clean Architecture, which layer should contain pure domain entities and repository interfaces?',
        options: ['Domain layer', 'Presentation layer', 'Asset bundle', 'Gradle script'],
        correctIndex: 0,
        explanation:
            'The Domain layer is framework-agnostic and defines core entities and contracts implemented by the Data layer.',
      ),
    ];
  }

  static List<_InterviewPrompt> _interviewsForStack(String stack) {
    if (stack == 'Backend') {
      return const [
        _InterviewPrompt(
          prompt:
              'Design a secure REST API authentication flow for a multi-role platform (Student, Recruiter, Admin). How do you prevent privilege escalation?',
          difficulty: 'Mid / Senior',
          expectedKeywords: ['jwt', 'role', 'rls', 'server', 'token'],
          modelAnswer:
              'Issue short-lived JWT access tokens + HTTP-only refresh tokens, store authoritative roles in a protected database table (never trusting client metadata), enforce server-side RBAC guards on every route, and back it with PostgreSQL RLS policies.',
        ),
        _InterviewPrompt(
          prompt:
              'How would you diagnose and fix a slow PostgreSQL query scanning 10 million job applications?',
          difficulty: 'Intermediate',
          expectedKeywords: ['explain', 'index', 'pagination', 'composite'],
          modelAnswer:
              'Run EXPLAIN ANALYZE to inspect sequential scans, add a composite B-Tree index matching WHERE + ORDER BY columns, replace OFFSET with keyset pagination, and select only required columns.',
        ),
      ];
    }

    return const [
      _InterviewPrompt(
        prompt:
            'How do you architect a large Flutter app with Riverpod so UI, business logic, and Supabase calls stay testable and maintainable?',
        difficulty: 'Mid / Senior',
        expectedKeywords: ['clean architecture', 'repository', 'riverpod', 'domain', 'test'],
        modelAnswer:
            'Use feature-first Clean Architecture: keep widgets thin in Presentation, manage reactive state in Riverpod Notifiers/AsyncNotifiers in Application, define pure entities and repository interfaces in Domain, and implement Supabase/Dio adapters in Data so every layer is unit-testable with provider overrides.',
      ),
      _InterviewPrompt(
        prompt:
            'A Flutter list with network images and animations is dropping frames on mid-range Android devices. How do you profile and optimize it?',
        difficulty: 'Intermediate',
        expectedKeywords: ['devtools', 'const', 'cache', 'isolate', 'rebuild'],
        modelAnswer:
            'Profile with Flutter DevTools Performance overlay, narrow Riverpod rebuilds with `.select()`, use `ListView.builder` with `CachedNetworkImage`, mark static subtrees `const`, and offload heavy parsing/image work to background isolates.',
      ),
    ];
  }
}
