import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/result_analyzer/widgets/crop_image_screen.dart';
import '../../application/class_routine_provider.dart';

class _RoutineTabNotifier extends AutoDisposeNotifier<int> {
  @override
  int build() => 0;

  void setTab(int idx) => state = idx.clamp(0, 1);
}

final _routineTabProvider =
    AutoDisposeNotifierProvider<_RoutineTabNotifier, int>(
      _RoutineTabNotifier.new,
    );

class ClassRoutineScreen extends ConsumerWidget {
  const ClassRoutineScreen({super.key});

  Future<void> _pickAndScanRoutine(
    BuildContext context,
    WidgetRef ref,
    ImageSource source,
  ) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 92,
        maxWidth: 2000,
      );
      if (picked == null || !context.mounted) return;

      final croppedPath = await Navigator.of(context, rootNavigator: true)
          .push<String>(
            MaterialPageRoute<String>(
              builder: (_) => CropImageScreen(
                imagePath: picked.path,
                sourceName: 'Class Routine',
                returnCroppedPathOnly: true,
              ),
            ),
          );

      if (croppedPath == null || croppedPath.isEmpty) return;
      await ref
          .read(classRoutineProvider.notifier)
          .scanRoutinePhoto(croppedPath);
    } catch (_) {}
  }

  Future<void> _showAddClassDialog(
    BuildContext context,
    WidgetRef ref,
    String initialDay,
  ) async {
    final codeCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '02:00 PM - 03:30 PM');
    final roomCtrl = TextEditingController(text: 'Room 403');
    final profCtrl = TextEditingController(text: 'Prof. ');
    final dayNotifier = ValueNotifier<String>(initialDay);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Add Class to Routine'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: dayNotifier,
                builder: (_, val, _) => DropdownButtonFormField<String>(
                  initialValue: val,
                  decoration: const InputDecoration(labelText: 'Day'),
                  items: ClassRoutineNotifier.weekDays
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) dayNotifier.value = v;
                  },
                ),
              ),
              8.verticalSpace,
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Course Code (e.g. CSE311)',
                ),
              ),
              8.verticalSpace,
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Course Title'),
              ),
              8.verticalSpace,
              TextField(
                controller: timeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Time (e.g. 02:00 PM - 03:30 PM)',
                ),
              ),
              8.verticalSpace,
              TextField(
                controller: roomCtrl,
                decoration: const InputDecoration(labelText: 'Room #'),
              ),
              8.verticalSpace,
              TextField(
                controller: profCtrl,
                decoration: const InputDecoration(labelText: 'Professor Name'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Add Class'),
          ),
        ],
      ),
    );

    if (saved == true && codeCtrl.text.trim().isNotEmpty) {
      await ref.read(classRoutineProvider.notifier).addClass(
            RoutineClassSlot(
              id: 'cls_${DateTime.now().millisecondsSinceEpoch}',
              day: dayNotifier.value,
              courseCode: codeCtrl.text.trim(),
              courseTitle: titleCtrl.text.trim().isEmpty
                  ? codeCtrl.text.trim()
                  : titleCtrl.text.trim(),
              timeSlot: timeCtrl.text.trim(),
              room: roomCtrl.text.trim(),
              professor: profCtrl.text.trim(),
            ),
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      codeCtrl.dispose();
      titleCtrl.dispose();
      timeCtrl.dispose();
      roomCtrl.dispose();
      profCtrl.dispose();
      dayNotifier.dispose();
    });
  }

  Future<void> _showAddExamDialog(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final codeCtrl = TextEditingController(text: 'CSE311');
    final noteCtrl = TextEditingController();
    final typeNotifier = ValueNotifier<String>('Midterm');
    final dateNotifier = ValueNotifier<DateTime>(
      DateTime.now().add(const Duration(days: 5)),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Add Exam / Deadline'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Title (e.g. Algorithms Midterm)',
                ),
              ),
              8.verticalSpace,
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(labelText: 'Course Code'),
              ),
              8.verticalSpace,
              ValueListenableBuilder<String>(
                valueListenable: typeNotifier,
                builder: (_, val, _) => DropdownButtonFormField<String>(
                  initialValue: val,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const ['Midterm', 'Final', 'Assignment', 'Quiz']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) typeNotifier.value = v;
                  },
                ),
              ),
              10.verticalSpace,
              ValueListenableBuilder<DateTime>(
                valueListenable: dateNotifier,
                builder: (_, dt, _) => OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: dialogCtx,
                      initialDate: dt,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) dateNotifier.value = picked;
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text('Date: ${dt.day}/${dt.month}/${dt.year}'),
                ),
              ),
              8.verticalSpace,
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Room / Syllabus Note',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ref.read(classRoutineProvider.notifier).addExam(
            ExamCountdownItem(
              id: 'ex_${DateTime.now().millisecondsSinceEpoch}',
              title: titleCtrl.text.trim(),
              courseCode: codeCtrl.text.trim(),
              type: typeNotifier.value,
              dueDate: dateNotifier.value,
              roomOrNote: noteCtrl.text.trim(),
            ),
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      titleCtrl.dispose();
      codeCtrl.dispose();
      noteCtrl.dispose();
      typeNotifier.dispose();
      dateNotifier.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routine = ref.watch(classRoutineProvider);
    final activeTab = ref.watch(_routineTabProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    final today = ClassRoutineNotifier.todayName;
    final todayClasses = routine.classesForDay(today);
    final selectedDayClasses = routine.classesForDay(routine.selectedDay);
    final isSelectedToday = routine.selectedDay == today;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Routine & Exam Countdown'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: palette.primary,
        foregroundColor: Colors.white,
        onPressed: () => activeTab == 0
            ? _showAddClassDialog(context, ref, routine.selectedDay)
            : _showAddExamDialog(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: Text(activeTab == 0 ? 'Add Class' : 'Add Exam'),
      ),
      body: Column(
        children: [
          // Top Segmented Switcher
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
                  _segTab(
                    label: 'Class Routine (${routine.classes.length})',
                    selected: activeTab == 0,
                    color: palette.primary,
                    onTap: () =>
                        ref.read(_routineTabProvider.notifier).setTab(0),
                  ),
                  _segTab(
                    label: 'Exams (${routine.exams.length})',
                    selected: activeTab == 1,
                    color: palette.primary,
                    onTap: () =>
                        ref.read(_routineTabProvider.notifier).setTab(1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: activeTab == 0
                ? _buildRoutineBody(
                    context,
                    ref,
                    routine: routine,
                    today: today,
                    todayClasses: todayClasses,
                    selectedDayClasses: selectedDayClasses,
                    isSelectedToday: isSelectedToday,
                    palette: palette,
                  )
                : _buildExamsBody(ref, exams: routine.exams, palette: palette),
          ),
        ],
      ),
    );
  }

  Widget _segTab({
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

  Widget _buildRoutineBody(
    BuildContext context,
    WidgetRef ref, {
    required ClassRoutineState routine,
    required String today,
    required List<RoutineClassSlot> todayClasses,
    required List<RoutineClassSlot> selectedDayClasses,
    required bool isSelectedToday,
    required CareerTrackThemePalette palette,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 86.h),
      children: [
        // Hero Next-Class Card + Upload Routine OCR
        Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            gradient: palette.heroGradient,
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LearnovaBadgePill(
                label: 'TODAY • ${today.toUpperCase()}',
                foregroundColor: palette.accent,
                backgroundColor: Colors.white.withValues(alpha: 0.14),
                icon: Icons.schedule_rounded,
              ),
              10.verticalSpace,
              Text(
                todayClasses.isNotEmpty
                    ? todayClasses.first.flashcardSentence(isToday: true)
                    : 'No classes scheduled for $today. Upload your semester routine photo to auto-build your flashcards!',
                style: TextStyle(
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.4,
                ),
              ),
              14.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: routine.isScanningRoutine
                          ? null
                          : () => _pickAndScanRoutine(
                              context,
                              ref,
                              ImageSource.gallery,
                            ),
                      icon: const Icon(Icons.upload_file_rounded, size: 17),
                      label: const Text('Upload Routine'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: routine.isScanningRoutine
                          ? null
                          : () => _pickAndScanRoutine(
                              context,
                              ref,
                              ImageSource.camera,
                            ),
                      icon: const Icon(
                        Icons.camera_alt_rounded,
                        size: 17,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Snap Photo',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        if (routine.isScanningRoutine || routine.scanStatusMessage != null) ...[
          12.verticalSpace,
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: palette.primarySubtle,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Row(
              children: [
                if (routine.isScanningRoutine)
                  SizedBox(
                    width: 16.r,
                    height: 16.r,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.primary,
                    ),
                  )
                else
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 18.r,
                    color: palette.primary,
                  ),
                10.horizontalSpace,
                Expanded(
                  child: Text(
                    routine.scanStatusMessage ?? '',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColor.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        14.verticalSpace,

        // Day-Wise Horizontal Selector
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ClassRoutineNotifier.weekDays.map((day) {
              final selected = day == routine.selectedDay;
              final count = routine.classesForDay(day).length;
              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: ChoiceChip(
                  label: Text(
                    '${day.substring(0, 3)}${count > 0 ? ' ($count)' : ''}',
                    style: TextStyle(fontSize: 11.5.sp),
                  ),
                  selected: selected,
                  selectedColor: palette.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColor.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) =>
                      ref.read(classRoutineProvider.notifier).selectDay(day),
                ),
              );
            }).toList(),
          ),
        ),
        14.verticalSpace,

        // Day-Wise Class Flashcards
        if (selectedDayClasses.isEmpty)
          Container(
            padding: EdgeInsets.all(24.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  size: 38.r,
                  color: AppColor.textMuted,
                ),
                8.verticalSpace,
                Text(
                  'No classes on ${routine.selectedDay}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  'Tap "+ Add Class" or upload your routine photo above.',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ...selectedDayClasses.map(
            (slot) => Container(
              margin: EdgeInsets.only(bottom: 12.h),
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: AppColor.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: AppColor.shadow,
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 6.w,
                          runSpacing: 6.h,
                          children: [
                            LearnovaBadgePill(
                              label: slot.timeSlot,
                              foregroundColor: palette.primary,
                              backgroundColor: palette.primarySubtle,
                              icon: Icons.access_time_rounded,
                            ),
                            LearnovaBadgePill(
                              label: slot.room,
                              foregroundColor: AppColor.mastered,
                              backgroundColor: AppColor.masteredLight,
                            ),
                          ],
                        ),
                      ),
                      4.horizontalSpace,
                      IconButton(
                        onPressed: () => ref
                            .read(classRoutineProvider.notifier)
                            .deleteClass(slot.id),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18.r,
                          color: AppColor.missing,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  8.verticalSpace,
                  Text(
                    slot.flashcardSentence(isToday: isSelectedToday),
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  6.verticalSpace,
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline_rounded,
                        size: 14.r,
                        color: AppColor.textSecondary,
                      ),
                      5.horizontalSpace,
                      Text(
                        slot.professor,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildExamsBody(
    WidgetRef ref, {
    required List<ExamCountdownItem> exams,
    required CareerTrackThemePalette palette,
  }) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 86.h),
      itemCount: exams.length,
      itemBuilder: (context, idx) {
        final e = exams[idx];
        final urgent = e.daysRemaining <= 3 && e.daysRemaining >= 0;
        final badgeColor = urgent ? AppColor.missing : palette.primary;
        return Container(
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.all(15.r),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: urgent
                  ? AppColor.missing.withValues(alpha: 0.45)
                  : AppColor.cardBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 64.w,
                padding: EdgeInsets.symmetric(vertical: 10.h),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Column(
                  children: [
                    Text(
                      e.countdownBadge,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w900,
                        color: badgeColor,
                      ),
                    ),
                    2.verticalSpace,
                    Text(
                      e.type,
                      style: TextStyle(
                        fontSize: 9.5.sp,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${e.courseCode} • ${e.title}',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    3.verticalSpace,
                    Text(
                      '${e.dueDate.day}/${e.dueDate.month}/${e.dueDate.year}${e.roomOrNote.isNotEmpty ? ' • ${e.roomOrNote}' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () =>
                    ref.read(classRoutineProvider.notifier).deleteExam(e.id),
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18.r,
                  color: AppColor.missing,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
