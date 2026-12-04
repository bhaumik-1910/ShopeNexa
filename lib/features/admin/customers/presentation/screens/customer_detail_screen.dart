import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:shopnexa/features/admin/dashboard/presentation/providers/admin_provider.dart';
import 'package:shopnexa/data/services/auth_service.dart';
import 'package:shopnexa/data/services/customer_service.dart';
import 'package:shopnexa/data/models/user_model.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;
  const CustomerDetailScreen({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(adminCustomerProvider(customerId));
    final allOrdersAsync = ref.watch(adminOrdersProvider('all'));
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
              context.go(RouteNames.adminCustomers);
            }
          },
        ),
        title: const Text('Customer Detail'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever_rounded, color: AppColors.error),
            tooltip: 'Delete User',
            onPressed: customerAsync.valueOrNull == null
                ? null
                : () => _deleteCustomer(context, ref, customerAsync.valueOrNull!),
          ),
        ],
      ),
      body: customerAsync.when(
        data: (customer) {
          if (customer == null) {
            return const EmptyStateWidget(
              icon: Icons.person_outline,
              title: 'Customer not found',
              subtitle: '',
            );
          }

          // Filter orders for this customer by UID or Email
          final customerOrders = allOrdersAsync.valueOrNull?.where((o) =>
              o.userId == customer.uid ||
              (customer.email.isNotEmpty &&
                  o.userEmail.toLowerCase() == customer.email.toLowerCase())
          ).toList() ?? [];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Profile header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          backgroundImage: customer.profileImage != null
                              ? CachedNetworkImageProvider(
                                  customer.profileImage!)
                              : null,
                          child: customer.profileImage == null
                              ? Text(
                                  customer.fullName.isNotEmpty
                                      ? customer.fullName[0].toUpperCase()
                                      : 'U',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      customer.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      customer.email,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 13,
                      ),
                    ),
                    if (customer.phone.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        customer.phone,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.7),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Stats row in profile header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Stat(
                          'Joined',
                          AppFormatters.formatDate(customer.createdAt),
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: customer.isBlocked
                                    ? AppColors.error
                                    : AppColors.success,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    customer.isBlocked
                                        ? Icons.block
                                        : Icons.check_circle,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    customer.isBlocked ? 'Blocked' : 'Active',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Status',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Actions (Block / Unblock & Delete User buttons)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _toggleBlock(context, ref, customer),
                      icon: Icon(
                        customer.isBlocked
                            ? Icons.check_circle_outline
                            : Icons.block_outlined,
                        color: customer.isBlocked
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      label: Text(
                        customer.isBlocked ? 'Activate' : 'Block User',
                        style: TextStyle(
                          color: customer.isBlocked
                              ? AppColors.success
                              : AppColors.warning,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(
                          color: customer.isBlocked
                              ? AppColors.success
                              : AppColors.warning,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _deleteCustomer(context, ref, customer),
                      icon: const Icon(Icons.delete_outline, color: Colors.white, size: 20),
                      label: const Text(
                        'Delete User',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Customer Order History
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order History (${customerOrders.length})',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (allOrdersAsync.isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (customerOrders.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.15),
                    ),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.receipt_long_outlined,
                          size: 40, color: AppColors.grey400),
                      SizedBox(height: 8),
                      Text(
                        'No orders found for this customer.',
                        style: TextStyle(color: AppColors.grey500, fontSize: 13),
                      ),
                    ],
                  ),
                )
              else
                ...customerOrders.map((order) => Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: theme.colorScheme.outline.withValues(alpha: 0.2),
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => context
                            .push('${RouteNames.adminOrderDetail}/${order.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.receipt_outlined,
                                          size: 16, color: AppColors.primary),
                                      const SizedBox(width: 6),
                                      Text(
                                        '#${AppFormatters.formatOrderId(order.id)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  StatusBadge(status: order.orderStatus),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                order.items
                                    .map((it) =>
                                        '${it.productName} × ${it.quantity}')
                                    .join(', '),
                                style: const TextStyle(
                                  color: AppColors.grey700,
                                  fontSize: 13,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    AppFormatters.formatDateTime(order.createdAt),
                                    style: const TextStyle(
                                      color: AppColors.grey400,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    AppFormatters.formatCurrency(order.totalAmount),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    )),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _toggleBlock(
      BuildContext context, WidgetRef ref, UserModel customer) async {
    final willBlock = !customer.isBlocked;
    final action = willBlock ? 'Block' : 'Unblock';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$action User'),
        content: Text(
          willBlock
              ? 'Are you sure you want to block ${customer.fullName}? They will not be able to log in to their account.'
              : 'Are you sure you want to unblock / activate ${customer.fullName}? They will be able to log in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: willBlock ? AppColors.error : AppColors.success,
            ),
            child: Text(
              action,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(customerServiceProvider).toggleUserBlock(
              uid: customer.uid,
              isBlocked: willBlock,
            );
        await ref.read(authServiceProvider).toggleUserBlock(
              uid: customer.uid,
              isBlocked: willBlock,
            );

        ref.invalidate(adminCustomerProvider(customer.uid));
        ref.invalidate(adminCustomersProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: willBlock ? AppColors.error : AppColors.success,
              content: Text(
                'User ${customer.fullName} is now ${willBlock ? "Blocked" : "Active"}!',
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to update status: $e')),
          );
        }
      }
    }
  }

  void _deleteCustomer(
      BuildContext context, WidgetRef ref, UserModel customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 28),
            SizedBox(width: 8),
            Text('Delete Customer'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to permanently delete "${customer.fullName}"?',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              customer.email,
              style: const TextStyle(color: AppColors.grey500, fontSize: 13),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will permanently remove this customer from the platform and revoke their access. This action cannot be undone.',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Delete Permanently',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(customerServiceProvider).deleteCustomer(customer.uid);
        await ref.read(authServiceProvider).deleteCustomerByAdmin(uid: customer.uid);

        ref.invalidate(adminCustomerProvider(customer.uid));
        ref.invalidate(adminCustomersProvider);
        ref.invalidate(adminStatsProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.grey900,
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Customer "${customer.fullName}" deleted successfully.',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          );

          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else if (context.canPop()) {
            context.pop();
          } else {
            context.go(RouteNames.adminCustomers);
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text('Failed to delete customer: $e'),
            ),
          );
        }
      }
    }
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}
