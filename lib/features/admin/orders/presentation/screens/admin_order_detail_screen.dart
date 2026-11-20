import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:shopnexa/core/constants/app_constants.dart';
import 'package:shopnexa/features/checkout/presentation/providers/checkout_provider.dart';
import 'package:shopnexa/data/services/order_service.dart';
import 'package:shopnexa/data/services/customer_service.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class AdminOrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const AdminOrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go(RouteNames.adminOrders);
            }
          },
        ),
        title: const Text('Order Detail'),
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return const EmptyStateWidget(
              icon: Icons.receipt_outlined,
              title: 'Order not found',
              subtitle: '',
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Status update card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('#${AppFormatters.formatOrderId(order.id)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        StatusBadge(status: order.orderStatus),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(order.userName,
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9))),
                    Text(AppFormatters.formatDateTime(order.createdAt),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Update Status
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Update Status',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AppConstants.orderStatuses
                          .where((s) =>
                              s != 'cancelled' && s != order.orderStatus)
                          .map((status) => GestureDetector(
                                onTap: () => _updateStatus(
                                    context, ref, order, status),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.3)),
                                  ),
                                  child: Text(
                                    AppFormatters.statusToDisplayText(status),
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                    if (order.orderStatus != 'cancelled') ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => _cancelOrder(context, ref, order),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error)),
                          child: const Text('Cancel Order'),
                        ),
                      ),
                    ],

                    // Tracking number input
                    if (order.orderStatus == 'shipped' ||
                        order.orderStatus == 'out_for_delivery') ...[
                      const SizedBox(height: 12),
                      _TrackingInput(orderId: orderId, currentTracking: order.trackingNumber),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Customer Info
              _InfoCard('Customer', [
                _Row('Name', order.userName),
                _Row('Email', order.userEmail),
              ]),
              const SizedBox(height: 12),

              // Items
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Items (${order.items.length})',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    ...order.items.map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.productName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500)),
                                    Text(
                                      'Qty: ${item.quantity} × ${AppFormatters.formatCurrency(item.price)}',
                                      style: const TextStyle(
                                          color: AppColors.grey500,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                AppFormatters.formatCurrency(
                                    item.price * item.quantity),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        )),
                    const Divider(),
                    _Row('Total',
                        AppFormatters.formatCurrency(order.totalAmount)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Delivery Address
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
                          ? customer!.phone
                          : (fallbackAddress?.phone.isNotEmpty == true
                              ? fallbackAddress!.phone
                              : order.shippingAddress.phone))
                      : order.shippingAddress.phone;

                  final displayAddress = isDummy && fallbackAddress != null
                      ? fallbackAddress.fullAddress
                      : order.shippingAddress.fullAddress;

                  return _InfoCard('Delivery Address', [
                    _Row('Name', displayName),
                    _Row('Phone', displayPhone),
                    _Row('Address', displayAddress),
                  ]);
                },
              ),
              const SizedBox(height: 24),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _updateStatus(BuildContext context, WidgetRef ref, OrderModel order,
      String newStatus) async {
    final noteCtrl = TextEditingController();
    final courierCtrl = TextEditingController(text: order.courierName ?? '');
    final trackingCtrl = TextEditingController(text: order.trackingNumber ?? '');
    final isShipping = newStatus == 'shipped' || newStatus == 'out_for_delivery';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Update to "${AppFormatters.statusToDisplayText(newStatus)}"'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Change status from "${AppFormatters.statusToDisplayText(order.orderStatus)}" to "${AppFormatters.statusToDisplayText(newStatus)}"?',
                style: const TextStyle(fontSize: 13, color: AppColors.grey600),
              ),
              const SizedBox(height: 14),
              if (isShipping) ...[
                TextField(
                  controller: courierCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Courier Partner (Optional)',
                    hintText: 'e.g. BlueDart, Delhivery, DTDC',
                    prefixIcon: Icon(Icons.local_shipping_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: trackingCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Tracking Number (Optional)',
                    hintText: 'e.g. AWB123456789',
                    prefixIcon: Icon(Icons.qr_code_outlined),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Status Note (Optional)',
                  hintText: 'Message for timeline',
                  prefixIcon: Icon(Icons.note_alt_outlined),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Update Status'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(orderServiceProvider).updateOrderStatus(
            orderId: order.id,
            newStatus: newStatus,
            note: noteCtrl.text.trim().isNotEmpty ? noteCtrl.text.trim() : null,
            courierName: courierCtrl.text.trim().isNotEmpty ? courierCtrl.text.trim() : null,
            trackingNumber: trackingCtrl.text.trim().isNotEmpty ? trackingCtrl.text.trim() : null,
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text(
                'Status updated to ${AppFormatters.statusToDisplayText(newStatus)}!'),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _cancelOrder(BuildContext context, WidgetRef ref, OrderModel order) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel Order'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Reason for cancellation'),
          maxLines: 2,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Go Back')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancel Order',
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(orderServiceProvider)
          .cancelOrder(order.id, controller.text.trim());
    }
  }
}

class _TrackingInput extends ConsumerStatefulWidget {
  final String orderId;
  final String? currentTracking;
  const _TrackingInput({required this.orderId, this.currentTracking});

  @override
  ConsumerState<_TrackingInput> createState() => _TrackingInputState();
}

class _TrackingInputState extends ConsumerState<_TrackingInput> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.currentTracking ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: _ctrl,
            decoration: const InputDecoration(
              labelText: 'Tracking Number',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () async {
            if (_ctrl.text.trim().isNotEmpty) {
              await ref.read(orderServiceProvider)
                  .updateTrackingNumber(widget.orderId, _ctrl.text.trim());
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Tracking updated')),
                );
              }
            }
          },
          style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _InfoCard(this.title, this.rows);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: theme.colorScheme.outline.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ...rows,
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.grey500, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w500, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
