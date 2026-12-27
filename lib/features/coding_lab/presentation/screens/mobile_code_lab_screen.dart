import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../application/code_lab_provider.dart';
import '../../data/code_compiler_service.dart';

class MobileCodeLabScreen extends ConsumerStatefulWidget {
  const MobileCodeLabScreen({super.key});

  @override
  ConsumerState<MobileCodeLabScreen> createState() =>
      _MobileCodeLabScreenState();
}

class _MobileCodeLabScreenState extends ConsumerState<MobileCodeLabScreen> {
  late final TextEditingController _codeCtrl;
  late final TextEditingController _stdinCtrl;

  static const List<String> _quickSymbols = [
    '  ',
    '{',
    '}',
    '(',
    ')',
    '[',
    ']',
    '=>',
    ';',
    '"',
    "'",
    ':',
    '=',
  ];

  @override
  void initState() {
    super.initState();
    final initial = ref.read(codeLabProvider);
    _codeCtrl = TextEditingController(
      text:
          initial.activeChallenge?.starterCode ??
          CodeLabNotifier.playgroundTemplate(initial.selectedLanguage),
    );
    _stdinCtrl = TextEditingController(
      text: initial.activeChallenge?.sampleStdin ?? '',
    );
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _stdinCtrl.dispose();
    super.dispose();
  }

  void _insertSymbol(String symbol) {
    final text = _codeCtrl.text;
    final selection = _codeCtrl.selection;
    final start = selection.isValid ? selection.start : text.length;
    final end = selection.isValid ? selection.end : text.length;
    final nextText = text.replaceRange(start, end, symbol);
    _codeCtrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
  }

  void _loadChallenge(CodingChallenge c) {
    ref.read(codeLabProvider.notifier).selectChallenge(c);
    _codeCtrl.text = c.starterCode;
    _stdinCtrl.text = c.sampleStdin;
  }

  void _switchLanguage(CompilerLanguage lang) {
    ref.read(codeLabProvider.notifier).openFreePlayground(lang);
    _codeCtrl.text = CodeLabNotifier.playgroundTemplate(lang);
    _stdinCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final lab = ref.watch(codeLabProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final challenge = lab.activeChallenge;

    return Scaffold(
      backgroundColor: const Color(0xFF0B0F19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${lab.activeStack} Code Lab',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Text(
              'Mobile Compiler • ${lab.selectedLanguage.label}',
              style: TextStyle(
                fontSize: 10.5.sp,
                color: Colors.white.withValues(alpha: 0.70),
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: EdgeInsets.only(right: 8.w),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, color: palette.accent, size: 14.r),
                3.horizontalSpace,
                Text(
                  '${lab.totalXp} XP',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    color: palette.accent,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<CompilerLanguage>(
            tooltip: 'Switch Language',
            icon: const Icon(Icons.code_rounded, color: Colors.white),
            color: const Color(0xFF1E293B),
            onSelected: _switchLanguage,
            itemBuilder: (_) => CompilerLanguage.all
                .map(
                  (lang) => PopupMenuItem<CompilerLanguage>(
                    value: lang,
                    child: Text(
                      '${lang.label} (${lang.fileName})',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 28.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Basic -> Intermediate -> Advanced Challenge Strip + Playground
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  ...lab.challenges.map((c) {
                    final selected = challenge?.id == c.id;
                    final solved = lab.solvedChallengeIds.contains(c.id);
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () => _loadChallenge(c),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.primary
                                : const Color(0xFF161E2E),
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: solved
                                  ? AppColor.mastered
                                  : (selected
                                        ? palette.primary
                                        : Colors.white.withValues(alpha: 0.12)),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (solved) ...[
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: AppColor.mastered,
                                  size: 14.r,
                                ),
                                5.horizontalSpace,
                              ],
                              Text(
                                '${c.tier}: ${c.title}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  GestureDetector(
                    onTap: () => _switchLanguage(lab.selectedLanguage),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: challenge == null
                            ? palette.accent
                            : const Color(0xFF161E2E),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.terminal_rounded,
                            color: Colors.white,
                            size: 14.r,
                          ),
                          5.horizontalSpace,
                          Text(
                            'Free Playground',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            12.verticalSpace,

            // Active Challenge Prompt Card
            if (challenge != null) ...[
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: const Color(0xFF131B2E),
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: _tierColor(challenge.tier).withValues(
                              alpha: 0.18,
                            ),
                            borderRadius: BorderRadius.circular(7.r),
                          ),
                          child: Text(
                            '${challenge.tier.toUpperCase()} • +${challenge.xpReward} XP',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w800,
                              color: _tierColor(challenge.tier),
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () =>
                              ref.read(codeLabProvider.notifier).toggleHint(),
                          child: Text(
                            lab.showHint ? 'Hide Hint' : 'Hint',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColor.needsImprovement,
                            ),
                          ),
                        ),
                        12.horizontalSpace,
                        GestureDetector(
                          onTap: () => _codeCtrl.text = challenge.solutionCode,
                          child: Text(
                            'Solution',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                    8.verticalSpace,
                    Text(
                      challenge.title,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    4.verticalSpace,
                    Text(
                      challenge.description,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withValues(alpha: 0.78),
                        height: 1.4,
                      ),
                    ),
                    8.verticalSpace,
                    Text(
                      'Expected Output: ${challenge.expectedOutput}',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11.sp,
                        color: palette.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (lab.showHint) ...[
                      8.verticalSpace,
                      Container(
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: AppColor.needsImprovement.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: Text(
                          'Hint: ${challenge.hint}',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColor.needsImprovement,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              12.verticalSpace,
            ],

            // Mobile Code Editor Surface
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Column(
                children: [
                  // Editor Top Bar
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(15.r),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.insert_drive_file_outlined,
                          size: 14.r,
                          color: palette.accent,
                        ),
                        6.horizontalSpace,
                        Text(
                          lab.selectedLanguage.fileName,
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 11.5.sp,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: () =>
                              ref.read(codeLabProvider.notifier).toggleStdin(),
                          child: Text(
                            lab.showStdin ? 'Hide stdin' : '+ stdin',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                        12.horizontalSpace,
                        GestureDetector(
                          onTap: () {
                            _codeCtrl.text =
                                challenge?.starterCode ??
                                CodeLabNotifier.playgroundTemplate(
                                  lab.selectedLanguage,
                                );
                          },
                          child: Text(
                            'Reset',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Code TextField
                  Padding(
                    padding: EdgeInsets.all(12.r),
                    child: TextField(
                      controller: _codeCtrl,
                      maxLines: 13,
                      minLines: 9,
                      keyboardType: TextInputType.multiline,
                      autocorrect: false,
                      enableSuggestions: false,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 12.sp,
                        color: const Color(0xFFE6EDF3),
                        height: 1.5,
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  // Mobile Quick-Symbol Accessory Bar
                  Container(
                    height: 38.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFF161B22),
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(15.r),
                      ),
                    ),
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      itemCount: _quickSymbols.length,
                      separatorBuilder: (_, _) => 6.horizontalSpace,
                      itemBuilder: (_, idx) {
                        final sym = _quickSymbols[idx];
                        return GestureDetector(
                          onTap: () => _insertSymbol(sym),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: const Color(0xFF21262D),
                              borderRadius: BorderRadius.circular(7.r),
                            ),
                            child: Text(
                              sym == '  ' ? 'TAB' : sym,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            if (lab.showStdin) ...[
              10.verticalSpace,
              TextField(
                controller: _stdinCtrl,
                maxLines: 2,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 12.sp,
                  color: Colors.white,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFF161B22),
                  hintText: 'Optional standard input (stdin)...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
            14.verticalSpace,

            // Run & Compile CTA
            LearnovaPrimaryButton(
              id: 'run_mobile_compiler_btn',
              label: lab.isRunning
                  ? 'Compiling & Executing...'
                  : 'Run ${lab.selectedLanguage.label} Code',
              backgroundColor: palette.accent,
              leadingIcon: Icons.play_arrow_rounded,
              isLoading: lab.isRunning,
              onPressed: lab.isRunning
                  ? null
                  : () => ref.read(codeLabProvider.notifier).runCode(
                        sourceCode: _codeCtrl.text,
                        stdin: _stdinCtrl.text,
                      ),
            ),
            14.verticalSpace,

            // Output Terminal
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1117),
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: lab.lastTestPassed == true
                      ? AppColor.mastered
                      : (lab.lastResult != null && !lab.lastResult!.success
                            ? AppColor.missing
                            : Colors.white.withValues(alpha: 0.12)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.terminal_rounded,
                        size: 15.r,
                        color: palette.accent,
                      ),
                      6.horizontalSpace,
                      Text(
                        'CONSOLE OUTPUT',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const Spacer(),
                      if (lab.lastResult != null)
                        Text(
                          '${lab.lastResult!.elapsedMs} ms • ${lab.lastResult!.engineLabel}',
                          style: TextStyle(
                            fontSize: 10.sp,
                            color: Colors.white.withValues(alpha: 0.55),
                          ),
                        ),
                    ],
                  ),
                  if (lab.lastTestPassed != null) ...[
                    10.verticalSpace,
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: lab.lastTestPassed!
                            ? AppColor.mastered.withValues(alpha: 0.18)
                            : AppColor.warning.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            lab.lastTestPassed!
                                ? Icons.check_circle_rounded
                                : Icons.error_outline_rounded,
                            size: 16.r,
                            color: lab.lastTestPassed!
                                ? AppColor.mastered
                                : AppColor.needsImprovement,
                          ),
                          7.horizontalSpace,
                          Expanded(
                            child: Text(
                              lab.lastTestPassed!
                                  ? 'TEST PASSED! Output matches expected result.'
                                  : 'Output mismatch. Expected: ${challenge?.expectedOutput}',
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w700,
                                color: lab.lastTestPassed!
                                    ? AppColor.mastered
                                    : AppColor.needsImprovement,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  10.verticalSpace,
                  if (lab.lastResult == null)
                    Text(
                      'Tap "Run Code" to compile and execute on the cloud compiler.',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 11.5.sp,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    )
                  else ...[
                    if (lab.lastResult!.stdout.isNotEmpty)
                      SelectableText(
                        lab.lastResult!.stdout,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 12.sp,
                          color: const Color(0xFF7EE787),
                          height: 1.45,
                        ),
                      ),
                    if (lab.lastResult!.stderr.isNotEmpty) ...[
                      if (lab.lastResult!.stdout.isNotEmpty) 8.verticalSpace,
                      SelectableText(
                        lab.lastResult!.stderr,
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11.5.sp,
                          color: const Color(0xFFFF7B72),
                          height: 1.45,
                        ),
                      ),
                    ],
                    if (lab.lastResult!.stdout.isEmpty &&
                        lab.lastResult!.stderr.isEmpty)
                      Text(
                        '(Program exited with code ${lab.lastResult!.exitCode} and no output)',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11.5.sp,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _tierColor(String tier) {
    return switch (tier) {
      'Basic' => AppColor.mastered,
      'Intermediate' => AppColor.needsImprovement,
      _ => const Color(0xFFC084FC),
    };
  }
}
