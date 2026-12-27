import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../application/student_hub_provider.dart';

class _HubUiState {
  final int activeTab; // 0: Social Feed, 1: Wallet
  final String category;
  final Set<String> expandedGigIds;

  const _HubUiState({
    this.activeTab = 0,
    this.category = 'All',
    this.expandedGigIds = const {'gig_01', 'gig_02'},
  });

  _HubUiState copyWith({
    int? activeTab,
    String? category,
    Set<String>? expandedGigIds,
  }) => _HubUiState(
    activeTab: activeTab ?? this.activeTab,
    category: category ?? this.category,
    expandedGigIds: expandedGigIds ?? this.expandedGigIds,
  );
}

class _HubUiNotifier extends AutoDisposeNotifier<_HubUiState> {
  @override
  _HubUiState build() => const _HubUiState();

  void setTab(int idx) => state = state.copyWith(activeTab: idx.clamp(0, 1));
  void setCategory(String cat) => state = state.copyWith(category: cat);

  void toggleBidsExpanded(String gigId) {
    final next = {...state.expandedGigIds};
    if (next.contains(gigId)) {
      next.remove(gigId);
    } else {
      next.add(gigId);
    }
    state = state.copyWith(expandedGigIds: next);
  }
}

final _hubUiProvider = AutoDisposeNotifierProvider<_HubUiNotifier, _HubUiState>(
  _HubUiNotifier.new,
);

class StudentHubScreen extends ConsumerWidget {
  final int initialTab;

  const StudentHubScreen({super.key, this.initialTab = 0});

  Future<void> _showPostGigSheet(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final budgetCtrl = TextEditingController(text: '1000');
    final deadlineCtrl = TextEditingController(text: '3 days');
    final catNotifier = ValueNotifier<String>('Tuition');
    final imagePathNotifier = ValueNotifier<String?>(null);

    Future<void> pickPhoto(ImageSource source) async {
      try {
        final picked = await ImagePicker().pickImage(
          source: source,
          imageQuality: 85,
        );
        if (picked != null) {
          imagePathNotifier.value = picked.path;
        }
      } catch (_) {}
    }

    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      builder: (sheetCtx) {
        final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomInset + 20.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColor.cardBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                12.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Create Student Job Post',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                10.verticalSpace,
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Post Title (e.g. DSA Tuition / Flutter Debug)',
                  ),
                ),
                10.verticalSpace,
                ValueListenableBuilder<String>(
                  valueListenable: catNotifier,
                  builder: (_, val, _) => DropdownButtonFormField<String>(
                    initialValue: val,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: StudentHubNotifier.gigCategories
                        .where((c) => c != 'All' && c != 'My Posts')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) catNotifier.value = v;
                    },
                  ),
                ),
                10.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: budgetCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Budget (৳)',
                        ),
                      ),
                    ),
                    10.horizontalSpace,
                    Expanded(
                      child: TextField(
                        controller: deadlineCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Deadline',
                        ),
                      ),
                    ),
                  ],
                ),
                10.verticalSpace,
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Describe your task or tuition need...',
                  ),
                ),
                12.verticalSpace,
                // Image Attachment Picker & Preview
                Text(
                  'Attach Post Photo (Assignment / Whiteboard / Screenshot)',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColor.textPrimary,
                  ),
                ),
                8.verticalSpace,
                ValueListenableBuilder<String?>(
                  valueListenable: imagePathNotifier,
                  builder: (_, path, _) {
                    return Column(
                      children: [
                        if (path != null) ...[
                          Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14.r),
                                child: Image.file(
                                  File(path),
                                  height: 150.h,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 8.h,
                                right: 8.w,
                                child: GestureDetector(
                                  onTap: () => imagePathNotifier.value = null,
                                  child: Container(
                                    padding: EdgeInsets.all(6.r),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.close_rounded,
                                      color: Colors.white,
                                      size: 16.r,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          8.verticalSpace,
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickPhoto(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_rounded),
                                label: const Text('Gallery'),
                              ),
                            ),
                            10.horizontalSpace,
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => pickPhoto(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_rounded),
                                label: const Text('Camera'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                16.verticalSpace,
                LearnovaPrimaryButton(
                  id: 'publish_student_gig_btn',
                  label: 'Publish Post to Feed',
                  leadingIcon: Icons.send_rounded,
                  onPressed: () => Navigator.of(sheetCtx).pop(true),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (submitted == true && titleCtrl.text.trim().isNotEmpty) {
      final student = ref.read(studentProfileProvider);
      ref.read(studentHubProvider.notifier).postGig(
            title: titleCtrl.text,
            category: catNotifier.value,
            description: descCtrl.text.trim().isEmpty
                ? 'Looking for a reliable student peer to help complete this task.'
                : descCtrl.text,
            budgetBdt: double.tryParse(budgetCtrl.text.trim()) ?? 800,
            deadline: deadlineCtrl.text,
            posterName: student.name,
            posterUniversity: '${student.university} • ${student.semester}',
            localImagePath: imagePathNotifier.value,
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      titleCtrl.dispose();
      descCtrl.dispose();
      budgetCtrl.dispose();
      deadlineCtrl.dispose();
      catNotifier.dispose();
      imagePathNotifier.dispose();
    });
  }

  Future<void> _showPlaceBidDialog(
    BuildContext context,
    WidgetRef ref,
    StudentGig gig,
  ) async {
    final amountCtrl = TextEditingController(
      text: gig.budgetBdt.toStringAsFixed(0),
    );
    final timeCtrl = TextEditingController(text: '2 days');
    final pitchCtrl = TextEditingController();

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Place Bid • ${gig.title}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Your Bid Amount (৳)',
                ),
              ),
              10.verticalSpace,
              TextField(
                controller: timeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Delivery Time / Sessions',
                ),
              ),
              10.verticalSpace,
              TextField(
                controller: pitchCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Proposal — why should they assign you?',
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
            child: const Text('Submit Bid'),
          ),
        ],
      ),
    );

    if (submitted == true) {
      final student = ref.read(studentProfileProvider);
      ref.read(studentHubProvider.notifier).placeBid(
            gigId: gig.id,
            bidderName: student.name,
            bidderUniversity: '${student.university} (CGPA ${student.cgpa})',
            amountBdt: double.tryParse(amountCtrl.text.trim()) ?? gig.budgetBdt,
            deliveryTime: timeCtrl.text,
            proposal: pitchCtrl.text.trim().isEmpty
                ? 'I can complete this cleanly with full explanations and support.'
                : pitchCtrl.text,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your bid has been posted!')),
        );
      }
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      amountCtrl.dispose();
      timeCtrl.dispose();
      pitchCtrl.dispose();
    });
  }

  Future<void> _showWalletActionDialog(
    BuildContext context,
    WidgetRef ref, {
    required bool isTopUp,
  }) async {
    final amountCtrl = TextEditingController(text: '1000');
    final accountCtrl = TextEditingController(text: '017XXXXXXXX');
    final methodNotifier = ValueNotifier<String>('bKash');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(isTopUp ? 'Top Up Learnova Wallet' : 'Withdraw Funds'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ValueListenableBuilder<String>(
              valueListenable: methodNotifier,
              builder: (_, val, _) => DropdownButtonFormField<String>(
                initialValue: val,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: const ['bKash', 'Nagad', 'Rocket', 'Bank / Card']
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) methodNotifier.value = v;
                },
              ),
            ),
            10.verticalSpace,
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (৳)'),
            ),
            if (!isTopUp) ...[
              10.verticalSpace,
              TextField(
                controller: accountCtrl,
                decoration: const InputDecoration(
                  labelText: 'Account / Mobile Number',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(isTopUp ? 'Add Funds' : 'Withdraw'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final amount = double.tryParse(amountCtrl.text.trim()) ?? 0;
      if (isTopUp) {
        ref.read(studentHubProvider.notifier).topUpWallet(
              amountBdt: amount,
              method: methodNotifier.value,
            );
      } else {
        final err = ref.read(studentHubProvider.notifier).withdrawFromWallet(
              amountBdt: amount,
              method: methodNotifier.value,
              accountNumber: accountCtrl.text.trim(),
            );
        if (err != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: AppColor.missing, content: Text(err)),
          );
        }
      }
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      amountCtrl.dispose();
      accountCtrl.dispose();
      methodNotifier.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(studentHubProvider);
    final ui = ref.watch(_hubUiProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final student = ref.watch(studentProfileProvider);

    final filteredGigs = switch (ui.category) {
      'All' => hub.gigs,
      'My Posts' => hub.gigs.where((g) => g.isMine).toList(),
      _ => hub.gigs.where((g) => g.category == ui.category).toList(),
    };

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Student Hub & Wallet'),
        actions: [
          GestureDetector(
            onTap: () => ref.read(_hubUiProvider.notifier).setTab(1),
            child: Container(
              margin: EdgeInsets.only(right: 12.w),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: AppColor.masteredLight,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '৳${hub.availableBalanceBdt.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w900,
                  color: AppColor.mastered,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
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
                    label: 'Campus Feed (${hub.gigs.length})',
                    selected: ui.activeTab == 0,
                    color: palette.primary,
                    onTap: () => ref.read(_hubUiProvider.notifier).setTab(0),
                  ),
                  _segTab(
                    label: 'My Wallet',
                    selected: ui.activeTab == 1,
                    color: palette.primary,
                    onTap: () => ref.read(_hubUiProvider.notifier).setTab(1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ui.activeTab == 0
                ? _buildSocialFeedBody(
                    context,
                    ref,
                    gigs: filteredGigs,
                    ui: ui,
                    palette: palette,
                    studentName: student.name,
                  )
                : _buildWalletBody(context, ref, hub: hub, palette: palette),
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

  Widget _buildSocialFeedBody(
    BuildContext context,
    WidgetRef ref, {
    required List<StudentGig> gigs,
    required _HubUiState ui,
    required CareerTrackThemePalette palette,
    required String studentName,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 32.h),
      children: [
        // Facebook-style "Create Post" Composer Card
        GestureDetector(
          onTap: () => _showPostGigSheet(context, ref),
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 19.r,
                  backgroundColor: palette.primarySubtle,
                  child: Text(
                    studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.primary,
                    ),
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.surfaceLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Post tuition, assignment, or debug task...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ),
                ),
                8.horizontalSpace,
                Icon(
                  Icons.add_photo_alternate_rounded,
                  color: AppColor.mastered,
                  size: 24.r,
                ),
              ],
            ),
          ),
        ),
        12.verticalSpace,

        // Category Filter Strip
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: StudentHubNotifier.gigCategories.map((cat) {
              final selected = cat == ui.category;
              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: ChoiceChip(
                  label: Text(cat, style: TextStyle(fontSize: 11.sp)),
                  selected: selected,
                  selectedColor: palette.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColor.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) =>
                      ref.read(_hubUiProvider.notifier).setCategory(cat),
                ),
              );
            }).toList(),
          ),
        ),
        12.verticalSpace,

        // Facebook / Reddit Style Feed Posts
        ...gigs.map((gig) {
          final isBidsExpanded = ui.expandedGigIds.contains(gig.id);
          return _buildFeedPostCard(
            context,
            ref,
            gig: gig,
            isBidsExpanded: isBidsExpanded,
            palette: palette,
          );
        }),
      ],
    );
  }

  Widget _buildFeedPostCard(
    BuildContext context,
    WidgetRef ref, {
    required StudentGig gig,
    required bool isBidsExpanded,
    required CareerTrackThemePalette palette,
  }) {
    final hasLocalImg =
        gig.localImagePath != null && File(gig.localImagePath!).existsSync();
    final hasNetImg = gig.imageUrl != null && gig.imageUrl!.isNotEmpty;

    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColor.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post Author Header
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 10.h),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 19.r,
                  backgroundColor: palette.primarySubtle,
                  child: Text(
                    gig.posterName.isNotEmpty
                        ? gig.posterName[0].toUpperCase()
                        : 'S',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: palette.primary,
                    ),
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              gig.posterName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColor.textPrimary,
                              ),
                            ),
                          ),
                          if (gig.isMine) ...[
                            6.horizontalSpace,
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 6.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: palette.primarySubtle,
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                'YOU',
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontWeight: FontWeight.w800,
                                  color: palette.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        '${gig.posterUniversity} • Due in ${gig.deadline}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColor.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: AppColor.masteredLight,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    '৳${gig.budgetBdt.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w900,
                      color: AppColor.mastered,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category & Status Pills + Post Copy
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    LearnovaBadgePill(
                      label: gig.category.toUpperCase(),
                      foregroundColor: palette.primary,
                      backgroundColor: palette.primarySubtle,
                    ),
                    LearnovaBadgePill(
                      label: gig.status.label,
                      foregroundColor: gig.status == GigStatus.completed
                          ? AppColor.mastered
                          : (gig.status == GigStatus.inProgress
                                ? AppColor.info
                                : AppColor.warning),
                      backgroundColor: gig.status == GigStatus.completed
                          ? AppColor.masteredLight
                          : (gig.status == GigStatus.inProgress
                                ? AppColor.infoLight
                                : AppColor.warningLight),
                    ),
                  ],
                ),
                8.verticalSpace,
                Text(
                  gig.title,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  gig.description,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          10.verticalSpace,

          // Full-Width Facebook-Style Post Image
          if (hasLocalImg || hasNetImg)
            SizedBox(
              height: 185.h,
              width: double.infinity,
              child: hasLocalImg
                  ? Image.file(
                      File(gig.localImagePath!),
                      fit: BoxFit.cover,
                    )
                  : CachedNetworkImage(
                      imageUrl: gig.imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(
                        color: AppColor.surfaceLight,
                      ),
                      errorWidget: (_, _, _) => Container(
                        color: AppColor.surfaceLight,
                        child: Icon(
                          Icons.image_outlined,
                          color: AppColor.textMuted,
                          size: 32.r,
                        ),
                      ),
                    ),
            ),

          // Upvote / Downvote / Bids / Bid Action Bar
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
            child: Row(
              children: [
                // Upvote & Downvote Pill
                Container(
                  decoration: BoxDecoration(
                    color: AppColor.surfaceLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => ref
                            .read(studentHubProvider.notifier)
                            .voteGig(gigId: gig.id, direction: 1),
                        icon: Icon(
                          Icons.arrow_upward_rounded,
                          size: 18.r,
                          color: gig.userVote == 1
                              ? AppColor.mastered
                              : AppColor.textSecondary,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                      Text(
                        '${gig.netVotes}',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w800,
                          color: gig.userVote == 1
                              ? AppColor.mastered
                              : (gig.userVote == -1
                                    ? AppColor.missing
                                    : AppColor.textPrimary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref
                            .read(studentHubProvider.notifier)
                            .voteGig(gigId: gig.id, direction: -1),
                        icon: Icon(
                          Icons.arrow_downward_rounded,
                          size: 18.r,
                          color: gig.userVote == -1
                              ? AppColor.missing
                              : AppColor.textSecondary,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
                8.horizontalSpace,
                // Toggle Bids List
                GestureDetector(
                  onTap: () => ref
                      .read(_hubUiProvider.notifier)
                      .toggleBidsExpanded(gig.id),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 11.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: isBidsExpanded
                          ? palette.primarySubtle
                          : AppColor.surfaceLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.people_alt_outlined,
                          size: 15.r,
                          color: isBidsExpanded
                              ? palette.primary
                              : AppColor.textSecondary,
                        ),
                        5.horizontalSpace,
                        Text(
                          '${gig.bids.length} Bids',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w700,
                            color: isBidsExpanded
                                ? palette.primary
                                : AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                if (gig.status == GigStatus.open)
                  ElevatedButton.icon(
                    onPressed: () => _showPlaceBidDialog(context, ref, gig),
                    icon: Icon(Icons.gavel_rounded, size: 15.r),
                    label: Text(
                      'Bid Now',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Live Task Progress & Milestone Tracker (When Assigned / Completed)
          if (gig.status != GigStatus.open && gig.acceptedBid != null) ...[
            Divider(height: 1, color: AppColor.cardBorder),
            Padding(
              padding: EdgeInsets.all(14.r),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.track_changes_rounded,
                        size: 17.r,
                        color: palette.primary,
                      ),
                      6.horizontalSpace,
                      Expanded(
                        child: Text(
                          'Assigned to ${gig.acceptedBid!.bidderName}',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        '${gig.progressPercent}% Done',
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w900,
                          color: AppColor.mastered,
                        ),
                      ),
                    ],
                  ),
                  8.verticalSpace,
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: gig.progressRatio,
                      minHeight: 7.h,
                      backgroundColor: AppColor.surfaceLight,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        gig.status == GigStatus.completed
                            ? AppColor.mastered
                            : palette.primary,
                      ),
                    ),
                  ),
                  8.verticalSpace,
                  ...List.generate(gig.milestones.length, (mIdx) {
                    final m = gig.milestones[mIdx];
                    return InkWell(
                      onTap: gig.status == GigStatus.inProgress
                          ? () => ref
                                .read(studentHubProvider.notifier)
                                .toggleTaskMilestone(
                                  gigId: gig.id,
                                  milestoneIndex: mIdx,
                                )
                          : null,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 4.h),
                        child: Row(
                          children: [
                            Icon(
                              m.isDone
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 18.r,
                              color: m.isDone
                                  ? AppColor.mastered
                                  : AppColor.textMuted,
                            ),
                            8.horizontalSpace,
                            Expanded(
                              child: Text(
                                m.title,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: m.isDone
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: m.isDone
                                      ? AppColor.textPrimary
                                      : AppColor.textSecondary,
                                  decoration: m.isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  if (gig.status == GigStatus.inProgress) ...[
                    10.verticalSpace,
                    LearnovaPrimaryButton(
                      id: 'complete_gig_${gig.id}',
                      label:
                          'Approve & Release ৳${gig.acceptedBid!.amountBdt.toStringAsFixed(0)} Payout',
                      backgroundColor: AppColor.mastered,
                      leadingIcon: Icons.payments_rounded,
                      onPressed: () {
                        ref
                            .read(studentHubProvider.notifier)
                            .completeGigAndRelease(gigId: gig.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Task approved & escrow payout released!',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],

          // Expandable Bidders & Assign Panel
          if (isBidsExpanded && gig.bids.isNotEmpty) ...[
            Divider(height: 1, color: AppColor.cardBorder),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bidders (${gig.bids.length})',
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  8.verticalSpace,
                  ...gig.bids.map((bid) {
                    final isAssigned = gig.acceptedBidId == bid.id;
                    return Container(
                      margin: EdgeInsets.only(bottom: 8.h),
                      padding: EdgeInsets.all(11.r),
                      decoration: BoxDecoration(
                        color: isAssigned
                            ? AppColor.masteredLight
                            : AppColor.surfaceLight,
                        borderRadius: BorderRadius.circular(13.r),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${bid.bidderName} • ${bid.bidderUniversity}',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w800,
                                    color: AppColor.textPrimary,
                                  ),
                                ),
                              ),
                              Text(
                                '৳${bid.amountBdt.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w900,
                                  color: palette.primary,
                                ),
                              ),
                            ],
                          ),
                          3.verticalSpace,
                          Text(
                            '${bid.deliveryTime} — ${bid.proposal}',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: AppColor.textSecondary,
                            ),
                          ),
                          if (gig.status == GigStatus.open) ...[
                            6.verticalSpace,
                            Align(
                              alignment: Alignment.centerRight,
                              child: FilledButton.tonalIcon(
                                onPressed: () {
                                  final err = ref
                                      .read(studentHubProvider.notifier)
                                      .acceptBid(gigId: gig.id, bidId: bid.id);
                                  if (err != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppColor.missing,
                                        content: Text(err),
                                      ),
                                    );
                                  }
                                },
                                icon: Icon(
                                  Icons.assignment_turned_in_rounded,
                                  size: 15.r,
                                ),
                                label: const Text('Assign Task'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWalletBody(
    BuildContext context,
    WidgetRef ref, {
    required StudentHubState hub,
    required CareerTrackThemePalette palette,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      children: [
        Container(
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            gradient: palette.heroGradient,
            borderRadius: BorderRadius.circular(22.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LEARNOVA STUDENT WALLET',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                  letterSpacing: 0.7,
                ),
              ),
              8.verticalSpace,
              Text(
                '৳${hub.availableBalanceBdt.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 30.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              4.verticalSpace,
              Text(
                'In Escrow: ৳${hub.escrowBalanceBdt.toStringAsFixed(0)}  •  Lifetime Earned: ৳${hub.totalEarnedBdt.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
              16.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _showWalletActionDialog(context, ref, isTopUp: true),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Top Up'),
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
                      onPressed: () =>
                          _showWalletActionDialog(context, ref, isTopUp: false),
                      icon: const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Withdraw',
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
        18.verticalSpace,
        Text(
          'Transaction History',
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        10.verticalSpace,
        ...hub.transactions.map(
          (tx) => Container(
            margin: EdgeInsets.only(bottom: 10.h),
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(15.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18.r,
                  backgroundColor: tx.isCredit
                      ? AppColor.masteredLight
                      : AppColor.missingLight,
                  child: Icon(
                    tx.isCredit
                        ? Icons.arrow_downward_rounded
                        : Icons.arrow_upward_rounded,
                    size: 18.r,
                    color: tx.isCredit ? AppColor.mastered : AppColor.missing,
                  ),
                ),
                12.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.title,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      2.verticalSpace,
                      Text(
                        tx.subtitle,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${tx.isCredit ? '+' : '-'}৳${tx.amountBdt.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w900,
                    color: tx.isCredit ? AppColor.mastered : AppColor.missing,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
