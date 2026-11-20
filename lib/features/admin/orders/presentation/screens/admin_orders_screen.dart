import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:shopnexa/features/admin/dashboard/presentation/providers/admin_provider.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _tabs = ['All', 'Pending', 'Confirmed', 'Shipped', 'Delivered', 'Cancelled'];
  final _statuses = ['all', 'pending', 'confirmed', 'shipped', 'delivered', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
          isScrollable: true,
          tabAlignment: TabAlignment.start,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _statuses
            .map((s) => _AdminOrderList(status: s))
            .toList(),
      ),
    );
  }
}

class _AdminOrderList extends ConsumerWidget {
  final String status;
  const _AdminOrderList({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(adminOrdersProvider(status));

    return ordersAsync.when(
      data: (orders) => orders.isEmpty
          ? const EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'No orders',
              subtitle: '',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              itemBuilder: (ctx, i) => _AdminOrderTile(order: orders[i]),
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AppErrorWidget(message: e.toString()),
    );
  }
}

class _AdminOrderTile extends StatelessWidget {
  final OrderModel order;
  const _AdminOrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: () =>
          context.push('${RouteNames.adminOrderDetail}/${order.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('#${AppFormatters.formatOrderId(order.id)}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                StatusBadge(status: order.orderStatus, isSmall: true),
              ],
            ),
            const SizedBox(height: 4),
            Text(order.userName,
                style: const TextStyle(
                    color: AppColors.grey500, fontSize: 13)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${order.items.length} item${order.items.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: AppColors.grey500, fontSize: 12),
                ),
                Text(
                  AppFormatters.formatCurrency(order.totalAmount),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                      fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              AppFormatters.formatDateTime(order.createdAt),
              style: const TextStyle(
                  color: AppColors.grey400, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
