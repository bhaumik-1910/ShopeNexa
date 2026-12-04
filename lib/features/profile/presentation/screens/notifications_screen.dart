import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/models/notification_model.dart';
import '../../../../shared/widgets/section_header.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final notificationsAsync = ref.watch(_notificationsProvider(userId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () => ref.read(notificationDataServiceProvider)
                .markAllRead(userId),
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) => notifications.isEmpty
            ? const EmptyStateWidget(
                icon: Icons.notifications_none_rounded,
                title: 'No notifications',
                subtitle: 'You\'re all caught up!',
              )
            : ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (ctx, i) {
                  final notif = notifications[i];
                  return Dismissible(
                    key: Key(notif.id),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) {
                      ref
                          .read(notificationDataServiceProvider)
                          .deleteNotification(userId, notif.id);
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      color: AppColors.errorLight,
                      child: const Icon(Icons.delete_outline,
                          color: AppColors.error),
                    ),
                    child: InkWell(
                      onTap: () {
                        ref
                            .read(notificationDataServiceProvider)
                            .markAsRead(userId, notif.id);
                        if (notif.type == 'order' &&
                            notif.targetId != null &&
                            notif.targetId!.isNotEmpty) {
                          context.push(
                              '${RouteNames.orderDetail}/${notif.targetId}');
                        } else if (notif.type == 'product' &&
                            notif.targetId != null &&
                            notif.targetId!.isNotEmpty) {
                          context.push(
                              '${RouteNames.productDetail}/${notif.targetId}');
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: notif.isRead
                              ? null
                              : AppColors.primary.withValues(alpha: 0.04),
                          border: Border(
                            bottom: BorderSide(
                                color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getNotifIcon(notif.type),
                                size: 20,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(notif.title,
                                      style: TextStyle(
                                        fontWeight: notif.isRead
                                            ? FontWeight.w500
                                            : FontWeight.w700,
                                        fontSize: 14,
                                      )),
                                  const SizedBox(height: 3),
                                  Text(notif.body,
                                      style: const TextStyle(
                                          color: AppColors.grey500,
                                          fontSize: 13,
                                          height: 1.3)),
                                  const SizedBox(height: 4),
                                  Text(
                                    AppFormatters.formatRelativeTime(
                                        notif.createdAt),
                                    style: const TextStyle(
                                        color: AppColors.grey400, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            if (!notif.isRead)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  IconData _getNotifIcon(String? type) {
    switch (type) {
      case 'order':
        return Icons.shopping_bag_outlined;
      case 'delivery':
        return Icons.local_shipping_outlined;
      case 'offer':
        return Icons.local_offer_outlined;
      case 'payment':
        return Icons.payment_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }
}

final _notificationsProvider =
    StreamProvider.family<List<NotificationModel>, String>((ref, userId) {
  if (userId.isEmpty) return const Stream.empty();
  return ref.read(notificationDataServiceProvider).streamNotifications(userId);
});
