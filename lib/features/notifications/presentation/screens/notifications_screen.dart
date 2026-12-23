import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/supabase_and_dio_providers.dart';
import '../../../../core/widgets/async_state_view.dart';
import '../../../../core/widgets/responsive_layout.dart';

class NotificationRecord {
  final String id;
  final NotificationCategory category;
  final String title;
  final String body;
  final bool isRead;
  final DateTime createdAt;

  const NotificationRecord({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationRecord.fromJson(Map<String, dynamic> json) {
    return NotificationRecord(
      id: json['id'] as String,
      category: NotificationCategory.fromDb(json['category'] as String?),
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      isRead: json['is_read'] == true,
      createdAt:
          DateTime.tryParse((json['created_at'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

final notificationsListProvider =
    FutureProvider.autoDispose<List<NotificationRecord>>((ref) async {
      final client = ref.watch(supabaseClientProvider);
      final user = client?.auth.currentUser;
      if (client == null || user == null) {
        return const [];
      }

      try {
        final rows = await client
            .from('notifications')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(50);

        return (rows as List<dynamic>)
            .map((r) => NotificationRecord.fromJson(r as Map<String, dynamic>))
            .toList();
      } on PostgrestException catch (e) {
        if (e.code == 'PGRST205' || e.code == '42P01') {
          return const [];
        }
        throw DatabaseFailure(message: e.message, code: e.code, cause: e);
      }
    });

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsListProvider);

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh notifications',
            onPressed: () => ref.invalidate(notificationsListProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ResponsiveCenter(
        maxContentWidth: 680,
        padding: EdgeInsets.all(16.r),
        child: LearnovaAsyncBuilder<List<NotificationRecord>>(
          value: notificationsAsync,
          isEmpty: (items) => items.isEmpty,
          onRetry: () => ref.invalidate(notificationsListProvider),
          emptyWidget: const LearnovaEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'You are all caught up',
            description:
                'New career recommendations, OCR completions, assessment scores, and interview updates will appear here.',
          ),
          dataBuilder: (items) => ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => 10.verticalSpace,
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: item.isRead
                      ? AppColor.surface
                      : AppColor.primarySubtle,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: AppColor.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            item.category.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp.clamp(10.5, 13.0),
                              fontWeight: FontWeight.w700,
                              color: AppColor.primary,
                            ),
                          ),
                        ),
                        Text(
                          DateFormat('MMM d, h:mm a').format(item.createdAt),
                          style: TextStyle(
                            fontSize: 11.sp.clamp(10.5, 12.5),
                            color: AppColor.textMuted,
                          ),
                        ),
                      ],
                    ),
                    6.verticalSpace,
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 14.sp.clamp(13.0, 16.0),
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    4.verticalSpace,
                    Text(
                      item.body,
                      style: TextStyle(
                        fontSize: 12.5.sp.clamp(12.0, 14.5),
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
