import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../features/cart/presentation/providers/cart_provider.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/section_header.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartAsync = ref.watch(cartProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cart'),
        actions: [
          cartAsync.whenData((items) => items.isEmpty
              ? const SizedBox.shrink()
              : TextButton(
                  onPressed: () => _clearCart(context, ref),
                  child: const Text('Clear',
                      style: TextStyle(color: AppColors.error)),
                )).valueOrNull ?? const SizedBox.shrink(),
        ],
      ),
      body: cartAsync.when(
        data: (items) {
          if (items.isEmpty) {
            return EmptyStateWidget(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              subtitle: 'Add products to get started',
              buttonText: 'Start Shopping',
              onButton: () => context.go(RouteNames.home),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    return Dismissible(
                      key: Key(item.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.delete_outline,
                            color: AppColors.error),
                      ),
                      onDismissed: (_) async {
                        await ref
                            .read(cartNotifierProvider.notifier)
                            .removeItem(item.id);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: item.productImage.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: item.productImage,
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 80,
                                      height: 80,
                                      color: AppColors.grey100,
                                      child: const Icon(Icons.image_outlined,
                                          color: AppColors.grey300),
                                    ),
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
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13)),
                                  const SizedBox(height: 4),
                                  if (item.selectedSize != null ||
                                      item.selectedColor != null)
                                    Text(
                                      [
                                        if (item.selectedSize != null)
                                          'Size: ${item.selectedSize}',
                                        if (item.selectedColor != null)
                                          'Color: ${item.selectedColor}',
                                      ].join(' • '),
                                      style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.grey400),
                                    ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        AppFormatters.formatCurrency(item.price),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primary,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const Spacer(),
                                      QuantitySelector(
                                        quantity: item.quantity,
                                        maxQuantity: 10,
                                        onIncrease: () => ref
                                            .read(cartNotifierProvider.notifier)
                                            .updateQuantity(
                                                item.id, item.quantity + 1),
                                        onDecrease: () => ref
                                            .read(cartNotifierProvider.notifier)
                                            .updateQuantity(
                                                item.id, item.quantity - 1),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Order Summary
              Container(
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20, MediaQuery.of(context).padding.bottom + 20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 20,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${items.length} items',
                            style: const TextStyle(color: AppColors.grey500)),
                        Text(
                          AppFormatters.formatCurrency(
                            items.fold(0.0, (s, i) => s + i.subtotal),
                          ),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () => _handleProceedToCheckout(context, ref),
                        child: const Text('Proceed to Checkout',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _handleProceedToCheckout(BuildContext context, WidgetRef ref) async {
    final authState = ref.read(authStateProvider);
    final isLocalAdmin = ref.read(localAdminSessionProvider);
    final localUser = ref.read(localUserSessionProvider);
    final isAuthenticated =
        (authState.valueOrNull != null) || isLocalAdmin || (localUser != null);

    if (!isAuthenticated) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.grey900,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          content: const Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppColors.secondaryLight, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Please sign in to place your order.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );

      final loggedIn = await context.push<bool>(
        '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.checkout)}',
      );
      if (!context.mounted) return;

      final nowAuthed = (ref.read(authStateProvider).valueOrNull != null) ||
          ref.read(localAdminSessionProvider) ||
          (ref.read(localUserSessionProvider) != null);
      if (nowAuthed || loggedIn == true) {
        context.push(RouteNames.checkout);
      }
      return;
    }

    context.push(RouteNames.checkout);
  }

  void _clearCart(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear Cart'),
        content: const Text('Remove all items from your cart?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(cartNotifierProvider.notifier).clearCart();
            },
            child: const Text('Clear',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
