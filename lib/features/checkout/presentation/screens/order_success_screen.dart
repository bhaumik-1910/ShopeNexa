import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/checkout_provider.dart';

class OrderSuccessScreen extends ConsumerWidget {
  final String orderId;
  const OrderSuccessScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: orderAsync.when(
          data: (order) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                      order?.paymentStatus == 'paid' ||
                              order?.paymentMethod == 'cod'
                          ? Icons.check_rounded
                          : Icons.hourglass_top_rounded,
                      color: Colors.white,
                      size: 64),
                ),
                const SizedBox(height: 28),
                Text(
                    order?.paymentStatus == 'paid' ||
                            order?.paymentMethod == 'cod'
                        ? 'Order Placed!'
                        : order?.paymentStatus == 'failed' ||
                                order?.paymentStatus == 'refunded'
                            ? 'Payment not completed'
                            : 'Payment processing',
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text(
                  order?.paymentStatus == 'paid' ||
                          order?.paymentMethod == 'cod'
                      ? 'Your order has been placed successfully.'
                      : order?.paymentStatus == 'failed' ||
                              order?.paymentStatus == 'refunded'
                          ? 'Your order was not confirmed. Please return to checkout.'
                          : 'Waiting for payment confirmation. This page will update automatically.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: AppColors.grey500),
                ),
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color:
                        theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _InfoRow(
                          'Order ID', AppFormatters.formatOrderId(orderId)),
                      const SizedBox(height: 12),
                      _InfoRow(
                          'Amount',
                          AppFormatters.formatCurrency(
                              order?.totalAmount ?? 0)),
                      const SizedBox(height: 12),
                      _InfoRow(
                          'Payment',
                          AppFormatters.paymentMethodToText(
                              order?.paymentMethod ?? 'cod')),
                      const SizedBox(height: 12),
                      _InfoRow(
                        'Estimated Delivery',
                        order?.estimatedDelivery != null
                            ? AppFormatters.formatDate(
                                order!.estimatedDelivery!)
                            : AppFormatters.formatDate(
                                DateTime.now().add(const Duration(days: 7))),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () =>
                        context.go('${RouteNames.orderTracking}/$orderId'),
                    child: const Text('Track Order',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: OutlinedButton(
                    onPressed: () => context.go(RouteNames.home),
                    child: const Text('Continue Shopping',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () =>
                      context.go('${RouteNames.orderDetail}/$orderId'),
                  child: const Text('View Order Details'),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle,
                    color: AppColors.success, size: 80),
                const SizedBox(height: 20),
                Text('Order Placed Successfully!',
                    style: theme.textTheme.headlineSmall),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go(RouteNames.home),
                  child: const Text('Continue Shopping'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.grey500, fontSize: 13)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
