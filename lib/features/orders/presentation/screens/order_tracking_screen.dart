import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../features/checkout/presentation/providers/checkout_provider.dart';
import '../../../../shared/widgets/section_header.dart';

class OrderTrackingScreen extends ConsumerWidget {
  final String orderId;
  const OrderTrackingScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Track Order')),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const EmptyStateWidget(
              icon: Icons.local_shipping_outlined,
              title: 'Order not found',
              subtitle: '',
            );
          }

          final steps = [
            const _TrackingStep('Order Placed', AppConstants.statusPending, Icons.receipt_outlined),
            const _TrackingStep('Confirmed', AppConstants.statusConfirmed, Icons.check_circle_outline),
            const _TrackingStep('Packed', AppConstants.statusPacked, Icons.inventory_2_outlined),
            const _TrackingStep('Shipped', AppConstants.statusShipped, Icons.local_shipping_outlined),
            const _TrackingStep('Out for Delivery', AppConstants.statusOutForDelivery,
                Icons.delivery_dining_outlined),
            const _TrackingStep('Delivered', AppConstants.statusDelivered, Icons.home_outlined),
          ];

          final currentStep = _getCurrentStep(order.orderStatus, steps);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Order ID + Estimated
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.local_shipping_outlined,
                          color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Order #${AppFormatters.formatOrderId(orderId)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15)),
                            if (order.estimatedDelivery != null)
                              Text(
                                'Est. ${AppFormatters.formatDate(order.estimatedDelivery!)}',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 13),
                              ),
                            if (order.courierName != null && order.courierName!.isNotEmpty)
                              Text(
                                'Courier: ${order.courierName}',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 12),
                              ),
                            if (order.trackingNumber != null && order.trackingNumber!.isNotEmpty)
                              Text(
                                'Tracking: ${order.trackingNumber}',
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.85),
                                    fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                      StatusBadge(status: order.orderStatus),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                if (order.orderStatus == 'cancelled') ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cancel_outlined, color: AppColors.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            order.cancellationReason != null && order.cancellationReason!.isNotEmpty
                                ? 'Cancelled: ${order.cancellationReason}'
                                : 'This order has been cancelled.',
                            style: const TextStyle(
                                color: AppColors.error, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Text('Order Status',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 20),

                // Timeline
                ...List.generate(steps.length, (i) {
                  final step = steps[i];
                  final isDone = i <= currentStep;
                  final isActive = i == currentStep;
                  final isLast = i == steps.length - 1;

                  // Find the actual history entry for this step
                  final historyEntry = order.statusHistory.where((h) =>
                      h.status == step.status).firstOrNull;

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Timeline column
                      Column(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDone ? AppColors.primary : AppColors.grey100,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDone ? AppColors.primary : AppColors.grey300,
                                width: isActive ? 3 : 2,
                              ),
                            ),
                            child: Icon(
                              step.icon,
                              size: 18,
                              color: isDone ? Colors.white : AppColors.grey400,
                            ),
                          ),
                          if (!isLast)
                            Container(
                              width: 2,
                              height: 40,
                              color: isDone && i < currentStep
                                  ? AppColors.primary
                                  : AppColors.grey200,
                            ),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 6),
                              Text(
                                step.label,
                                style: TextStyle(
                                  fontWeight: isActive
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isDone ? null : AppColors.grey400,
                                ),
                              ),
                              if (historyEntry != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  AppFormatters.formatDateTime(
                                      historyEntry.timestamp),
                                  style: const TextStyle(
                                      color: AppColors.grey400, fontSize: 12),
                                ),
                                if (historyEntry.note != null &&
                                    historyEntry.note!.isNotEmpty)
                                  Text(
                                    historyEntry.note!,
                                    style: const TextStyle(
                                        color: AppColors.grey500, fontSize: 12),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  int _getCurrentStep(String status, List<_TrackingStep> steps) {
    for (int i = 0; i < steps.length; i++) {
      if (steps[i].status == status) return i;
    }
    return 0;
  }
}

class _TrackingStep {
  final String label;
  final String status;
  final IconData icon;
  const _TrackingStep(this.label, this.status, this.icon);
}
