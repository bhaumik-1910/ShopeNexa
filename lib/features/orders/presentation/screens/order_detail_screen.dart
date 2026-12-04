import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../features/checkout/presentation/providers/checkout_provider.dart';
import '../../../../data/models/order_model.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../data/services/order_service.dart';
import '../../../../data/services/customer_service.dart';
import '../../../../data/services/firestore_services.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStreamProvider(orderId));

    return Scaffold(
      appBar: AppBar(title: const Text('Order Details')),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'Order not found',
              subtitle: 'This order does not exist',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Order Status
              _StatusCard(order: order),
              const SizedBox(height: 16),

              // Items
              _SectionCard(
                title: 'Items (${order.items.length})',
                child: Column(
                  children: order.items.map((item) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: item.productImage.isNotEmpty
                              ? Image.network(item.productImage,
                                  width: 64, height: 64, fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                      width: 64, height: 64,
                                      color: AppColors.grey100))
                              : Container(width: 64, height: 64,
                                  color: AppColors.grey100),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500, fontSize: 13)),
                              if (item.selectedSize != null || item.selectedColor != null)
                                Text(
                                  [
                                    if (item.selectedSize != null) 'Size: ${item.selectedSize}',
                                    if (item.selectedColor != null) 'Color: ${item.selectedColor}',
                                  ].join(' • '),
                                  style: const TextStyle(color: AppColors.grey400, fontSize: 11),
                                ),
                              Text(
                                'Qty: ${item.quantity}  ×  ${AppFormatters.formatCurrency(item.price)}',
                                style: const TextStyle(color: AppColors.grey500, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.formatCurrency(item.price * item.quantity),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ],
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Payment Summary
              _SectionCard(
                title: 'Payment Summary',
                child: Column(
                  children: [
                    _SummaryRow('Subtotal', AppFormatters.formatCurrency(order.subtotal)),
                    if (order.discount > 0)
                      _SummaryRow('Discount',
                          '- ${AppFormatters.formatCurrency(order.discount)}',
                          valueColor: AppColors.success),
                    if (order.couponDiscount > 0)
                      _SummaryRow('Coupon (${order.couponCode})',
                          '- ${AppFormatters.formatCurrency(order.couponDiscount)}',
                          valueColor: AppColors.success),
                    _SummaryRow('Tax', AppFormatters.formatCurrency(order.tax)),
                    _SummaryRow('Delivery',
                        order.deliveryCharge == 0
                            ? 'FREE'
                            : AppFormatters.formatCurrency(order.deliveryCharge),
                        valueColor: order.deliveryCharge == 0 ? AppColors.success : null),
                    const Divider(height: 20),
                    _SummaryRow('Total', AppFormatters.formatCurrency(order.totalAmount),
                        isBold: true),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Payment Method', style: TextStyle(color: AppColors.grey500)),
                        Text(AppFormatters.paymentMethodToText(order.paymentMethod),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Payment Status', style: TextStyle(color: AppColors.grey500)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: order.paymentStatus == 'paid'
                                ? AppColors.successLight
                                : AppColors.warningLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            order.paymentStatus.toUpperCase(),
                            style: TextStyle(
                              color: order.paymentStatus == 'paid'
                                  ? AppColors.success
                                  : AppColors.warning,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Shipping Address
              Builder(
                builder: (ctx) {
                  final customers =
                      ref.watch(customerServiceProvider).getAllCustomers();
                  final customer = customers.where((c) =>
                      c.uid == order.userId ||
                      (order.userEmail.isNotEmpty &&
                          c.email.toLowerCase() ==
                              order.userEmail.toLowerCase())).firstOrNull;

                  final savedAddresses = ref
                      .watch(addressServiceProvider)
                      .getLocalAddresses(order.userId);
                  final fallbackAddress = savedAddresses.isNotEmpty
                      ? (savedAddresses
                              .where((a) => a.isDefault)
                              .firstOrNull ??
                          savedAddresses.first)
                      : null;

                  final isDummy = order.shippingAddress.fullName ==
                          'Valued Customer' ||
                      order.shippingAddress.phone == '+91 98765 43210';

                  final displayName = isDummy
                      ? (order.userName.isNotEmpty &&
                              order.userName != 'Valued Customer'
                          ? order.userName
                          : (customer?.fullName.isNotEmpty == true
                              ? customer!.fullName
                              : order.shippingAddress.fullName))
                      : order.shippingAddress.fullName;

                  final displayPhone = isDummy
                      ? (customer?.phone.isNotEmpty == true &&
                              customer!.phone != '+91 98765 43210'
                          ? customer.phone
                          : (fallbackAddress?.phone.isNotEmpty == true
                              ? fallbackAddress!.phone
                              : order.shippingAddress.phone))
                      : order.shippingAddress.phone;

                  final displayAddress = isDummy && fallbackAddress != null
                      ? fallbackAddress.fullAddress
                      : order.shippingAddress.fullAddress;

                  return _SectionCard(
                    title: 'Delivery Address',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(displayName,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(displayPhone,
                            style: const TextStyle(color: AppColors.grey500)),
                        Text(displayAddress,
                            style: const TextStyle(
                                color: AppColors.grey600, height: 1.4)),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // Tracking
              if (order.trackingNumber != null)
                _SectionCard(
                  title: 'Tracking',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (order.courierName != null)
                        Text('Courier: ${order.courierName}',
                            style: const TextStyle(fontWeight: FontWeight.w500)),
                      Text('Tracking Number: ${order.trackingNumber}',
                          style: const TextStyle(color: AppColors.grey600)),
                    ],
                  ),
                ),

              // Cancellation / Return
              if (order.isCancellable) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _cancelOrder(context, ref, order),
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.error),
                    child: const Text('Cancel Order'),
                  ),
                ),
              ],
              const SizedBox(height: 32),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _cancelOrder(BuildContext context, WidgetRef ref, OrderModel order) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order'),
        content: TextFormField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Reason for cancellation'),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep Order')),
          TextButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.pop(context);
              try {
                await ref.read(orderServiceProvider)
                    .cancelOrder(order.id, reasonController.text.trim());
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Order cancelled successfully')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to cancel: $e')),
                  );
                }
              }
            },
            child: const Text('Cancel Order', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    reasonController.dispose();
  }
}

class _StatusCard extends StatelessWidget {
  final OrderModel order;
  const _StatusCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_outlined, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Order #${AppFormatters.formatOrderId(order.id)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
              const Spacer(),
              StatusBadge(status: order.orderStatus),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            AppFormatters.formatDateTime(order.createdAt),
            style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
          ),
          if (order.estimatedDelivery != null) ...[
            const SizedBox(height: 4),
            Text(
              'Est. delivery: ${AppFormatters.formatDate(order.estimatedDelivery!)}',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  const _SummaryRow(this.label, this.value, {this.isBold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(
              color: isBold ? null : AppColors.grey500,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w400)),
          Text(value, style: TextStyle(
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              fontSize: isBold ? 16 : 14,
              color: valueColor)),
        ],
      ),
    );
  }
}
