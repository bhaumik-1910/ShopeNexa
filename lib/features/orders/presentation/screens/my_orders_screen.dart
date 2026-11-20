import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../features/checkout/presentation/providers/checkout_provider.dart';
import '../../../../shared/widgets/section_header.dart';

class MyOrdersScreen extends ConsumerStatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final List<String> _tabs = ['All', 'Active', 'Delivered', 'Cancelled'];
  final List<String> _statusFilters = ['all', 'active', 'delivered', 'cancelled'];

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
        title: const Text('My Orders'),
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
          isScrollable: true,
          tabAlignment: TabAlignment.start,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _statusFilters
            .map((status) => _OrderList(status: status))
            .toList(),
      ),
    );
  }
}

class _OrderList extends ConsumerWidget {
  final String status;
  const _OrderList({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(userOrdersProvider(status));
    final theme = Theme.of(context);

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.shopping_bag_outlined,
            title: 'No orders yet',
            subtitle: status == 'all'
                ? 'Your order history will appear here'
                : 'No ${status} orders',
            buttonText: status == 'all' ? 'Start Shopping' : null,
            onButton:
                status == 'all' ? () => context.go(RouteNames.home) : null,
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (ctx, i) {
            final order = orders[i];
            return GestureDetector(
              onTap: () =>
                  context.push('${RouteNames.orderDetail}/${order.id}'),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Order #${AppFormatters.formatOrderId(order.id)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        StatusBadge(status: order.orderStatus),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      AppFormatters.formatDateTime(order.createdAt),
                      style: const TextStyle(
                          color: AppColors.grey400, fontSize: 12),
                    ),
                    const Divider(height: 20),
                    Text(
                      '${order.items.length} item${order.items.length > 1 ? 's' : ''}'
                      ' — ${order.items.map((i) => i.productName).take(2).join(', ')}'
                      '${order.items.length > 2 ? ' +${order.items.length - 2} more' : ''}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.grey600, fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppFormatters.formatCurrency(order.totalAmount),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: AppColors.primary),
                        ),
                        Row(
                          children: [
                            if (order.orderStatus == 'delivered')
                              TextButton(
                                onPressed: () => context.push(
                                    '${RouteNames.addReview}/${order.items.first.productId}/${order.id}'),
                                style: TextButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    minimumSize: Size.zero),
                                child: const Text('Write Review'),
                              ),
                            if (order.isCancellable)
                              const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => context.push(
                                  '${RouteNames.orderTracking}/${order.id}'),
                              style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  minimumSize: Size.zero),
                              child: const Text('Track'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AppErrorWidget(message: e.toString()),
    );
  }
}
