import '../../../../core/errors/app_exception.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../features/cart/presentation/providers/cart_provider.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../providers/checkout_provider.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../data/models/cart_item_model.dart';
import '../../../../data/models/address_model.dart';
import '../../../../data/models/coupon_model.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/services/order_service.dart';

final checkoutCouponsProvider = StreamProvider<List<CouponModel>>((ref) {
  return ref.watch(couponServiceProvider).streamCoupons().map(
        (list) => list.where((c) => c.isActive && !c.isExpired).toList(),
      );
});

class CheckoutScreen extends ConsumerWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkoutState = ref.watch(checkoutProvider);
    final cartAsync = ref.watch(cartProvider);
    final currentUser = ref.watch(currentUserProvider).valueOrNull;
    final addressesAsync = ref.watch(addressesProvider);
    final theme = Theme.of(context);

    // Auto-select default or first address if none selected yet
    final savedAddresses = addressesAsync.valueOrNull ?? [];
    final selectedAddress = checkoutState.selectedAddress ??
        (savedAddresses.isNotEmpty
            ? (savedAddresses.where((a) => a.isDefault).firstOrNull ??
                savedAddresses.first)
            : null);

    ref.listen<AsyncValue<List<AddressModel>>>(addressesProvider, (prev, next) {
      next.whenData((addresses) {
        if (addresses.isNotEmpty &&
            ref.read(checkoutProvider).selectedAddress == null) {
          final def = addresses.where((a) => a.isDefault).firstOrNull ??
              addresses.first;
          ref.read(checkoutProvider.notifier).setAddress(def);
        }
      });
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: cartAsync.when(
        data: (cartItems) {
          if (cartItems.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.shopping_cart_outlined,
              title: 'Cart is Empty',
              subtitle: 'Add items to your cart first',
            );
          }

          final summary = ref.read(orderServiceProvider).calculateOrderSummary(
                items: cartItems,
                coupon: checkoutState.appliedCoupon,
              );

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Error banner
                    if (checkoutState.error != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(checkoutState.error!,
                            style: const TextStyle(color: AppColors.error)),
                      ),

                    // Delivery Address
                    _CheckoutSection(
                      title: 'Delivery Address',
                      icon: Icons.location_on_outlined,
                      action: selectedAddress != null
                          ? TextButton(
                              onPressed: () =>
                                  context.push(RouteNames.addressSelection),
                              child: const Text('Change'),
                            )
                          : null,
                      child: selectedAddress != null
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      selectedAddress.fullName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        selectedAddress.addressType
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  selectedAddress.phone,
                                  style: const TextStyle(
                                      color: AppColors.grey600, fontSize: 13),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  selectedAddress.fullAddress,
                                  style: const TextStyle(
                                      color: AppColors.grey700,
                                      height: 1.4,
                                      fontSize: 13),
                                ),
                              ],
                            )
                          : Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color:
                                    AppColors.warning.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      AppColors.warning.withValues(alpha: 0.3),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.warning_amber_rounded,
                                          color: AppColors.warning, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        'No Address Selected',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.warning,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Please add or select your delivery address to place the order.',
                                    style: TextStyle(
                                        color: AppColors.grey600, fontSize: 13),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      if (savedAddresses.isNotEmpty) {
                                        context
                                            .push(RouteNames.addressSelection);
                                      } else {
                                        context.push(RouteNames.addAddress);
                                      }
                                    },
                                    icon: const Icon(
                                        Icons.add_location_alt_outlined,
                                        size: 18),
                                    label: Text(savedAddresses.isNotEmpty
                                        ? 'Select Address'
                                        : '+ Add Delivery Address'),
                                    style: ElevatedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 10),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Payment Method
                    _CheckoutSection(
                      title: 'Payment Method',
                      icon: Icons.payment_outlined,
                      child: Column(
                        children: [
                          _PaymentOption(
                            label: 'Cash on Delivery',
                            icon: Icons.money_outlined,
                            value: 'cod',
                            groupValue: checkoutState.paymentMethod,
                            onChanged: (v) => ref
                                .read(checkoutProvider.notifier)
                                .setPaymentMethod(v!),
                          ),
                          if (!kIsWeb &&
                              (defaultTargetPlatform ==
                                      TargetPlatform.android ||
                                  defaultTargetPlatform == TargetPlatform.iOS))
                            _PaymentOption(
                              label: 'Pay securely with Stripe',
                              icon: Icons.credit_card_outlined,
                              value: 'stripe',
                              groupValue: checkoutState.paymentMethod,
                              onChanged: (v) => ref
                                  .read(checkoutProvider.notifier)
                                  .setPaymentMethod(v!),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Coupon
                    _CheckoutSection(
                      title: 'Apply Coupon',
                      icon: Icons.local_offer_outlined,
                      child: checkoutState.appliedCoupon != null
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppColors.successLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: AppColors.success
                                        .withValues(alpha: 0.4)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.check_circle,
                                      color: AppColors.success, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          checkoutState.appliedCoupon!.code,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.success,
                                          ),
                                        ),
                                        Text(
                                          'You save ${AppFormatters.formatCurrency(checkoutState.appliedCoupon!.calculateDiscount(summary.subtotal))}',
                                          style: const TextStyle(
                                              color: AppColors.success,
                                              fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close,
                                        color: AppColors.success, size: 18),
                                    onPressed: () => ref
                                        .read(checkoutProvider.notifier)
                                        .removeCoupon(),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _CouponInput(
                                  onApply: (code) async {
                                    final success = await ref
                                        .read(checkoutProvider.notifier)
                                        .applyCoupon(
                                          code.trim().toUpperCase(),
                                          summary.subtotal,
                                          currentUser?.uid ?? 'guest_user',
                                        );
                                    if (context.mounted) {
                                      if (success) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            backgroundColor: AppColors.success,
                                            content: Text(
                                                'Coupon "${code.trim().toUpperCase()}" applied successfully!'),
                                          ),
                                        );
                                      } else {
                                        final err =
                                            ref.read(checkoutProvider).error ??
                                                'Invalid coupon code';
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            backgroundColor: AppColors.error,
                                            content: Text(err),
                                          ),
                                        );
                                      }
                                    }
                                  },
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  borderRadius: BorderRadius.circular(6),
                                  onTap: () => _showAvailableCouponsSheet(
                                    context,
                                    ref,
                                    summary.subtotal,
                                    currentUser?.uid ?? 'guest_user',
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                        vertical: 4, horizontal: 2),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.local_offer_outlined,
                                            size: 15, color: AppColors.primary),
                                        SizedBox(width: 6),
                                        Text(
                                          'View Available Coupons',
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                        SizedBox(width: 4),
                                        Icon(Icons.arrow_forward_ios,
                                            size: 11, color: AppColors.primary),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),

                    // Order Summary Card
                    _CheckoutSection(
                      title: 'Order Summary',
                      icon: Icons.receipt_outlined,
                      child: Column(
                        children: [
                          _SummaryRow('Subtotal',
                              AppFormatters.formatCurrency(summary.subtotal)),
                          if (summary.discount > 0)
                            _SummaryRow(
                              'Discount',
                              '- ${AppFormatters.formatCurrency(summary.discount)}',
                              valueColor: AppColors.success,
                            ),
                          if (summary.couponDiscount > 0)
                            _SummaryRow(
                              'Coupon Discount',
                              '- ${AppFormatters.formatCurrency(summary.couponDiscount)}',
                              valueColor: AppColors.success,
                            ),
                          _SummaryRow('Tax (18%)',
                              AppFormatters.formatCurrency(summary.tax)),
                          _SummaryRow(
                            'Delivery',
                            summary.deliveryCharge == 0
                                ? 'FREE'
                                : AppFormatters.formatCurrency(
                                    summary.deliveryCharge),
                            valueColor: summary.deliveryCharge == 0
                                ? AppColors.success
                                : null,
                          ),
                          const Divider(height: 24),
                          _SummaryRow(
                            'Total',
                            AppFormatters.formatCurrency(summary.totalAmount),
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Place Order Button
              Container(
                padding: EdgeInsets.fromLTRB(
                    20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, -2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total: ${AppFormatters.formatCurrency(summary.totalAmount)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                    const SizedBox(height: 12),
                    GradientButton(
                      label: checkoutState.paymentMethod == 'stripe'
                          ? 'Pay with Stripe'
                          : 'Place Order',
                      isLoading: checkoutState.isLoading,
                      onPressed: () => _placeOrder(
                          context, ref, cartItems, currentUser, summary),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  Future<void> _placeOrder(BuildContext context, WidgetRef ref,
      List<CartItemModel> cartItems, dynamic user, dynamic summary) async {
    final authState = ref.read(authStateProvider);
    final isLocalAdmin = ref.read(localAdminSessionProvider);
    final localUser = ref.read(localUserSessionProvider);
    final isAuthenticated =
        (authState.valueOrNull != null) || isLocalAdmin || (localUser != null);

    if (!isAuthenticated || user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please log in to complete your order.'),
        ),
      );
      context.push(
          '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.checkout)}');
      return;
    }

    final savedAddresses = ref.read(addressesProvider).valueOrNull ?? [];
    var selectedAddress = ref.read(checkoutProvider).selectedAddress;

    if (selectedAddress == null && savedAddresses.isNotEmpty) {
      selectedAddress = savedAddresses.where((a) => a.isDefault).firstOrNull ??
          savedAddresses.first;
      ref.read(checkoutProvider.notifier).setAddress(selectedAddress);
    }

    if (selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text(
              'Please add or select a delivery address before placing order!'),
        ),
      );
      if (savedAddresses.isNotEmpty) {
        context.push(RouteNames.addressSelection);
      } else {
        context.push(RouteNames.addAddress);
      }
      return;
    }

    try {
      final userId = user?.uid ?? 'guest';
      final submission = await ref.read(checkoutProvider.notifier).placeOrder(
            userId: userId,
            cartItems: cartItems,
            userEmail: user?.email ?? '',
            userName: user?.fullName ?? user?.name ?? 'Customer',
          );

      await ref.read(cartNotifierProvider.notifier).clearCart();

      if (context.mounted) {
        context.go('${RouteNames.orderSuccess}/${submission.orderId}');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is PaymentCancelledException
                ? 'Payment cancelled. You can try again whenever you are ready.'
                : 'Failed to place order: ${e is AppException ? e.message : e}'),
          ),
        );
      }
    }
  }

  void _showAvailableCouponsSheet(
    BuildContext context,
    WidgetRef ref,
    double subtotal,
    String userId,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => Consumer(
        builder: (ctx, ref, _) {
          final couponsAsync = ref.watch(checkoutCouponsProvider);
          final theme = Theme.of(ctx);

          return SafeArea(
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.7,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.grey300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.local_offer,
                                color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Available Coupons',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => Navigator.pop(sheetCtx),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: couponsAsync.when(
                      data: (coupons) {
                        if (coupons.isEmpty) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text(
                                'No coupons available right now',
                                style: TextStyle(color: AppColors.grey500),
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: coupons.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (c, idx) {
                            final coupon = coupons[idx];
                            final isEligible =
                                subtotal >= coupon.minimumOrderAmount;
                            final discountAmount =
                                coupon.calculateDiscount(subtotal);

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isEligible
                                      ? AppColors.primary
                                          .withValues(alpha: 0.35)
                                      : AppColors.grey300,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border: Border.all(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.3)),
                                        ),
                                        child: Text(
                                          coupon.code,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.2,
                                            color: AppColors.primary,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      ElevatedButton(
                                        onPressed: isEligible
                                            ? () async {
                                                Navigator.pop(sheetCtx);
                                                final ok = await ref
                                                    .read(checkoutProvider
                                                        .notifier)
                                                    .applyCoupon(
                                                      coupon.code,
                                                      subtotal,
                                                      userId,
                                                    );
                                                if (context.mounted) {
                                                  if (ok) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        backgroundColor:
                                                            AppColors.success,
                                                        content: Text(
                                                            'Coupon "${coupon.code}" applied! You save ${AppFormatters.formatCurrency(discountAmount)}'),
                                                      ),
                                                    );
                                                  } else {
                                                    final err = ref
                                                            .read(
                                                                checkoutProvider)
                                                            .error ??
                                                        'Could not apply coupon';
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        backgroundColor:
                                                            AppColors.error,
                                                        content: Text(err),
                                                      ),
                                                    );
                                                  }
                                                }
                                              }
                                            : null,
                                        style: ElevatedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                          elevation: 0,
                                        ),
                                        child: const Text('Apply'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    coupon.description,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Text(
                                        coupon.displayDiscount,
                                        style: const TextStyle(
                                          color: AppColors.success,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '•  Min. Order: ${AppFormatters.formatCurrency(coupon.minimumOrderAmount)}',
                                        style: const TextStyle(
                                          color: AppColors.grey500,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!isEligible) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      'Add items worth ${AppFormatters.formatCurrency(coupon.minimumOrderAmount - subtotal)} more to unlock',
                                      style: const TextStyle(
                                        color: AppColors.warning,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (e, _) => Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text('Failed to load coupons: $e'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CheckoutSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final Widget? action;

  const _CheckoutSection({
    required this.title,
    required this.icon,
    required this.child,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final String value;
  final String groupValue;
  final Function(String?) onChanged;

  const _PaymentOption({
    required this.label,
    required this.icon,
    required this.value,
    required this.groupValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.grey200,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 20,
                color: isSelected ? AppColors.primary : AppColors.grey500),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? AppColors.primary : null)),
            ),
            // The whole tile is the tap target; this is just the indicator.
            Icon(
              isSelected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: isSelected ? AppColors.primary : AppColors.grey500,
            ),
          ],
        ),
      ),
    );
  }
}

class _CouponInput extends StatefulWidget {
  final Function(String) onApply;
  const _CouponInput({required this.onApply});

  @override
  State<_CouponInput> createState() => _CouponInputState();
}

class _CouponInputState extends State<_CouponInput> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: _controller,
            decoration: const InputDecoration(
              hintText: 'Enter coupon code',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
            textCapitalization: TextCapitalization.characters,
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: () {
            if (_controller.text.trim().isNotEmpty) {
              widget.onApply(_controller.text.trim());
            }
          },
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;

  const _SummaryRow(this.label, this.value,
      {this.isBold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: isBold ? null : AppColors.grey500,
                  fontWeight: isBold ? FontWeight.w700 : FontWeight.w400)),
          Text(value,
              style: TextStyle(
                  fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
                  fontSize: isBold ? 16 : 14,
                  color: valueColor)),
        ],
      ),
    );
  }
}
