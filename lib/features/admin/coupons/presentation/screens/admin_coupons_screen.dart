import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:shopnexa/data/models/coupon_model.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final adminCouponsProvider = StreamProvider<List<CouponModel>>((ref) {
  return ref.watch(couponServiceProvider).streamCoupons();
});

class AdminCouponsScreen extends ConsumerWidget {
  const AdminCouponsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final couponsAsync = ref.watch(adminCouponsProvider);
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
              context.go(RouteNames.adminMore);
            }
          },
        ),
        title: const Text('Coupons'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push(RouteNames.adminAddCoupon),
          ),
        ],
      ),
      body: couponsAsync.when(
        data: (coupons) => coupons.isEmpty
            ? EmptyStateWidget(
                icon: Icons.local_offer_outlined,
                title: 'No coupons',
                subtitle: 'Create your first coupon',
                buttonText: 'Add Coupon',
                onButton: () => context.push(RouteNames.adminAddCoupon),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: coupons.length,
                itemBuilder: (ctx, i) {
                  final coupon = coupons[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: coupon.isActive
                            ? AppColors.primary.withValues(alpha: 0.3)
                            : theme.colorScheme.outline.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(coupon.code,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          letterSpacing: 1)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: coupon.isActive
                                          ? AppColors.successLight
                                          : AppColors.grey100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      coupon.isActive ? 'Active' : 'Inactive',
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: coupon.isActive
                                              ? AppColors.success
                                              : AppColors.grey400),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(coupon.description,
                                  style: const TextStyle(
                                      color: AppColors.grey500, fontSize: 12)),
                              const SizedBox(height: 2),
                              Text(
                                '${coupon.discountType == 'percentage' ? '${coupon.discountValue.toInt()}% off' : AppFormatters.formatCurrency(coupon.discountValue)}'
                                ' • Min: ${AppFormatters.formatCurrency(coupon.minimumOrderAmount)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                'Used: ${coupon.usageCount}/${coupon.usageLimit} • Expires: ${AppFormatters.formatDate(coupon.expiryDate)}',
                                style: const TextStyle(
                                    color: AppColors.grey400, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) =>
                              _handleAction(context, ref, action, coupon),
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(coupon.isActive ? 'Deactivate' : 'Activate'),
                            ),
                            const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete',
                                    style: TextStyle(color: AppColors.error))),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _handleAction(BuildContext context, WidgetRef ref, String action,
      CouponModel coupon) async {
    final service = ref.read(couponServiceProvider);
    switch (action) {
      case 'edit':
        context.push('${RouteNames.adminAddCoupon}/${coupon.id}');
        break;
      case 'toggle':
        await service.toggleCoupon(coupon.id, !coupon.isActive);
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete Coupon'),
            content: Text('Delete coupon "${coupon.code}"?'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete',
                      style: TextStyle(color: AppColors.error))),
            ],
          ),
        );
        if (confirmed == true) await service.deleteCoupon(coupon.id);
        break;
    }
  }
}
