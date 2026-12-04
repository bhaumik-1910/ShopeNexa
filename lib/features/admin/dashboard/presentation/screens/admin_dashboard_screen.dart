import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import '../providers/admin_provider.dart';
import 'package:shopnexa/data/services/product_service.dart';
import 'package:shopnexa/data/services/customer_service.dart';
import 'package:shopnexa/data/models/order_model.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);
    final recentOrders = ref.watch(adminOrdersProvider('all'));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminStatsProvider);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 60, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text('Admin Dashboard',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 22)),
                      Text(
                        AppFormatters.formatDate(DateTime.now()),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.storefront_outlined,
                      color: Colors.white),
                  tooltip: 'View Customer Store',
                  onPressed: () => context.go(RouteNames.home),
                ),
                IconButton(
                  icon: const Icon(Icons.notifications_outlined,
                      color: Colors.white),
                  onPressed: () {},
                ),
              ],
            ),

            // Stats Cards
            SliverToBoxAdapter(
              child: statsAsync.when(
                data: (stats) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Revenue cards
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              title: "Today's Revenue",
                              value: AppFormatters.formatCurrency(stats.todayRevenue),
                              icon: Icons.today_outlined,
                              color: AppColors.success,
                              subtitle: '${stats.todayOrders} orders today',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              title: 'Monthly Revenue',
                              value: AppFormatters.formatCurrency(stats.monthlyRevenue),
                              icon: Icons.trending_up_rounded,
                              color: AppColors.primary,
                              subtitle: 'This month',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              title: 'Total Orders',
                              value: stats.totalOrders.toString(),
                              icon: Icons.receipt_long_outlined,
                              color: AppColors.info,
                              subtitle: '${stats.pendingOrders} pending',
                              onTap: () => context.go(RouteNames.adminOrders),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              title: 'Products',
                              value: stats.totalProducts.toString(),
                              icon: Icons.inventory_2_outlined,
                              color: AppColors.warning,
                              subtitle: '${stats.lowStockProducts} low stock',
                              onTap: () => context.go(RouteNames.adminProducts),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Total Customers',
                        value: stats.totalCustomers.toString(),
                        icon: Icons.people_outline,
                        color: const Color(0xFF8B5CF6),
                        subtitle: 'Registered users',
                        onTap: () => context.go(RouteNames.adminCustomers),
                        wide: true,
                      ),

                      if (stats.pendingOrders > 0) ...[
                        const SizedBox(height: 16),
                        _AlertBanner(
                          icon: Icons.access_time_rounded,
                          message: '${stats.pendingOrders} order${stats.pendingOrders > 1 ? 's' : ''} waiting for confirmation',
                          color: AppColors.warning,
                          onTap: () => context.go(RouteNames.adminOrders),
                        ),
                      ],

                      if (stats.lowStockProducts > 0) ...[
                        const SizedBox(height: 8),
                        _AlertBanner(
                          icon: Icons.warning_amber_rounded,
                          message: '${stats.lowStockProducts} product${stats.lowStockProducts > 1 ? 's' : ''} low on stock',
                          color: AppColors.error,
                          onTap: () => context.go(RouteNames.adminProducts),
                        ),
                      ],
                    ],
                  ),
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              title: "Today's Revenue",
                              value: AppFormatters.formatCurrency(0),
                              icon: Icons.today_outlined,
                              color: AppColors.success,
                              subtitle: '0 orders today',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              title: 'Monthly Revenue',
                              value: AppFormatters.formatCurrency(0),
                              icon: Icons.trending_up_rounded,
                              color: AppColors.primary,
                              subtitle: 'This month',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              title: 'Total Orders',
                              value: '0',
                              icon: Icons.receipt_long_outlined,
                              color: AppColors.info,
                              subtitle: '0 pending',
                              onTap: () => context.go(RouteNames.adminOrders),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _StatCard(
                              title: 'Products',
                              value: ref.read(productServiceProvider).getAllProducts().length.toString(),
                              icon: Icons.inventory_2_outlined,
                              color: AppColors.secondary,
                              subtitle: 'In catalog',
                              onTap: () => context.go(RouteNames.adminProducts),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _StatCard(
                        title: 'Total Customers',
                        value: ref.read(customerServiceProvider).getAllCustomers().length.toString(),
                        icon: Icons.people_outline,
                        color: const Color(0xFF8B5CF6),
                        subtitle: 'Registered users',
                        onTap: () => context.go(RouteNames.adminCustomers),
                        wide: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Quick Actions
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quick Actions',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _QuickAction(
                          icon: Icons.add_box_outlined,
                          label: 'Add Product',
                          color: AppColors.primary,
                          onTap: () => context.push(RouteNames.adminAddProduct),
                        ),
                        _QuickAction(
                          icon: Icons.category_outlined,
                          label: 'Categories',
                          color: const Color(0xFF10B981),
                          onTap: () => context.go(RouteNames.adminCategories),
                        ),
                        _QuickAction(
                          icon: Icons.local_offer_outlined,
                          label: 'Coupons',
                          color: const Color(0xFFF59E0B),
                          onTap: () => context.go(RouteNames.adminCoupons),
                        ),
                        _QuickAction(
                          icon: Icons.image_outlined,
                          label: 'Banners',
                          color: const Color(0xFF8B5CF6),
                          onTap: () => context.go(RouteNames.adminBanners),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Recent Orders
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent Orders',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    TextButton(
                      onPressed: () => context.go(RouteNames.adminOrders),
                      child: const Text('See All'),
                    ),
                  ],
                ),
              ),
            ),

            recentOrders.when(
              data: (orders) => orders.isEmpty
                  ? const SliverToBoxAdapter(
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('No orders yet',
                              style: TextStyle(color: AppColors.grey400)),
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) {
                          if (i >= orders.take(10).length) return null;
                          final order = orders[i];
                          return _RecentOrderTile(order: order);
                        },
                        childCount: orders.take(10).length,
                      ),
                    ),
              loading: () => const SliverToBoxAdapter(
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, __) =>
                  const SliverToBoxAdapter(child: SizedBox.shrink()),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool wide;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.subtitle,
    this.onTap,
    this.wide = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: theme.colorScheme.outline.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2)),
          ],
        ),
        child: wide
            ? Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: const TextStyle(
                                color: AppColors.grey500, fontSize: 12)),
                        Text(value,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, fontSize: 24)),
                        if (subtitle != null)
                          Text(subtitle!,
                              style: const TextStyle(
                                  color: AppColors.grey400, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  const SizedBox(height: 10),
                  Text(value,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 22)),
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.grey500, fontSize: 12)),
                  if (subtitle != null)
                    Text(subtitle!,
                        style: const TextStyle(
                            color: AppColors.grey400, fontSize: 11)),
                ],
              ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  final VoidCallback onTap;

  const _AlertBanner({
    required this.icon,
    required this.message,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w600, fontSize: 13)),
            ),
            Icon(Icons.chevron_right, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  final OrderModel order;
  const _RecentOrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      title: Text(
        '#${AppFormatters.formatOrderId(order.id)} — ${order.userName}',
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
      ),
      subtitle: Text(
        '${AppFormatters.formatCurrency(order.totalAmount)} • ${AppFormatters.formatRelativeTime(order.createdAt)}',
        style: const TextStyle(fontSize: 12, color: AppColors.grey500),
      ),
      trailing: StatusBadge(status: order.orderStatus, isSmall: true),
      onTap: () =>
          context.push('${RouteNames.adminOrderDetail}/${order.id}'),
    );
  }
}
