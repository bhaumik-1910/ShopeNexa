import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/cart_item_model.dart';
import '../../../../data/models/review_model.dart';
import '../../../../features/products/presentation/providers/product_provider.dart';
import '../../../../features/cart/presentation/providers/cart_provider.dart';
import '../../../../features/wishlist/presentation/providers/wishlist_provider.dart';
import '../../../../features/reviews/presentation/providers/review_provider.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/section_header.dart';
import 'package:uuid/uuid.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _currentImageIndex = 0;
  String? _selectedSize;
  int _quantity = 1;
  bool _descExpanded = false;
  bool _isAdding = false;

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productStreamProvider(widget.productId));
    final theme = Theme.of(context);

    return productAsync.when(
      data: (product) {
        if (product == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyStateWidget(
              icon: Icons.inventory_2_outlined,
              title: 'Product Not Found',
              subtitle: 'This product may no longer be available.',
            ),
          );
        }
        return _buildProductDetail(context, product, theme);
      },
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: AppErrorWidget(message: e.toString()),
      ),
    );
  }

  Widget _buildProductDetail(
      BuildContext context, ProductModel product, ThemeData theme) {
    final isClothingOrFashion = product.categoryId == 'cat_fashion' ||
        product.categoryName.toLowerCase().contains('fashion') ||
        product.categoryName.toLowerCase().contains('cloth') ||
        product.categoryName.toLowerCase().contains('apparel');

    final effectiveSizes = isClothingOrFashion
        ? (product.sizes.any((s) => s.toUpperCase().contains('UK'))
            ? const ['S', 'M', 'L', 'XL', 'XXL']
            : (product.sizes.isNotEmpty ? product.sizes : const ['S', 'M', 'L', 'XL', 'XXL']))
        : const <String>[];


    if (effectiveSizes.isEmpty) {
      _selectedSize = null;
    } else if (_selectedSize == null || !effectiveSizes.contains(_selectedSize)) {
      _selectedSize = effectiveSizes.first;
    }
    final wishlistIds = ref.watch(wishlistIdsProvider).valueOrNull ?? {};
    final isWishlisted = wishlistIds.contains(product.id);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Image Gallery App Bar
          SliverAppBar(
            expandedHeight: 380,
            pinned: true,
            actions: [
              IconButton(
                icon: Icon(
                  isWishlisted
                      ? Icons.favorite_rounded
                      : Icons.favorite_outline_rounded,
                  color: isWishlisted ? AppColors.error : null,
                ),
                onPressed: () async {
                  final wasAdded = await ref.read(wishlistNotifierProvider.notifier).toggle(
                        WishlistItemModel(
                          productId: product.id,
                          productName: product.name,
                          productImage: product.primaryImage ?? '',
                          price: product.price,
                          discountPrice: product.discountPrice,
                          isInStock: product.isInStock,
                          addedAt: DateTime.now(),
                        ),
                      );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).clearSnackBars();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(milliseconds: 1200),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        content: Text(
                          wasAdded ? 'Saved to Wishlist ❤️' : 'Removed from Wishlist',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    );
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                onPressed: () {},
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                children: [
                  if (product.images.isNotEmpty)
                    CarouselSlider.builder(
                      itemCount: product.images.length,
                      options: CarouselOptions(
                        height: 380,
                        viewportFraction: 1.0,
                        enableInfiniteScroll: product.images.length > 1,
                        onPageChanged: (i, _) =>
                            setState(() => _currentImageIndex = i),
                      ),
                      itemBuilder: (ctx, i, _) => GestureDetector(
                        onTap: () => _openImageViewer(product.images, i),
                        child: CachedNetworkImage(
                          imageUrl: product.images[i],
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (_, __) =>
                              Container(color: AppColors.grey100),
                          errorWidget: (_, __, ___) =>
                              Container(color: AppColors.grey100),
                        ),
                      ),
                    )
                  else
                    Container(
                      color: AppColors.grey100,
                      child: const Center(
                        child: Icon(Icons.image_outlined,
                            size: 80, color: AppColors.grey300),
                      ),
                    ),
                  // Image indicators
                  if (product.images.length > 1)
                    Positioned(
                      bottom: 16,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          product.images.length,
                          (i) => Container(
                            width: _currentImageIndex == i ? 20 : 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: _currentImageIndex == i
                                  ? AppColors.primary
                                  : Colors.white54,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Floating Wishlist Button on image
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: GestureDetector(
                      onTap: () async {
                        final wasAdded = await ref.read(wishlistNotifierProvider.notifier).toggle(
                          WishlistItemModel(
                            productId: product.id,
                            productName: product.name,
                            productImage: product.primaryImage ?? '',
                            price: product.price,
                            discountPrice: product.discountPrice,
                            isInStock: product.isInStock,
                            addedAt: DateTime.now(),
                          ),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(milliseconds: 1200),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              content: Text(
                                wasAdded ? 'Saved to Wishlist ❤️' : 'Removed from Wishlist',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          isWishlisted ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
                          size: 22,
                          color: isWishlisted ? AppColors.error : AppColors.grey500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Product Content
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Brand + Name
                    Text(
                      product.brand,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),

                    // Rating + Review Count
                    Row(
                      children: [
                        RatingBarIndicator(
                          rating: product.rating,
                          itemBuilder: (ctx, _) => const Icon(
                              Icons.star_rounded,
                              color: AppColors.starColor),
                          itemCount: 5,
                          itemSize: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          AppFormatters.formatRating(product.rating),
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${AppFormatters.formatCount(product.reviewCount)} reviews)',
                          style: const TextStyle(
                              color: AppColors.grey400, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Price
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          AppFormatters.formatCurrency(product.discountPrice),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        if (product.hasDiscount) ...[
                          const SizedBox(width: 12),
                          Text(
                            AppFormatters.formatCurrency(product.price),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: AppColors.grey400,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              AppFormatters.formatDiscount(
                                  product.price, product.discountPrice),
                              style: const TextStyle(
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Stock Status
                    _StockStatusBadge(product: product),
                    const SizedBox(height: 20),

                    // Sizes
                    if (effectiveSizes.isNotEmpty) ...[
                      Row(
                        children: [
                          Text('Size: ',
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          if (_selectedSize != null)
                            Text(
                              _selectedSize!,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: effectiveSizes.map((size) {
                          final isSelected = _selectedSize == size;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => setState(() => _selectedSize = size),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primary
                                    : theme.colorScheme.surface,
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.grey300,
                                  width: isSelected ? 1.5 : 1,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                size,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.grey800,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Quantity
                    Row(
                      children: [
                        Text('Quantity',
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 20),
                        QuantitySelector(
                          quantity: _quantity,
                          maxQuantity: product.stock,
                          onIncrease: () =>
                              setState(() => _quantity++),
                          onDecrease: () =>
                              setState(() => _quantity--),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Delivery info
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.infoLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.local_shipping_outlined,
                              color: AppColors.info, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              product.deliveryInfo ??
                                  AppFormatters.formatDeliveryDate(5),
                              style: const TextStyle(
                                  color: AppColors.info, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Description
                    Text('Description',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    AnimatedCrossFade(
                      duration: const Duration(milliseconds: 300),
                      crossFadeState: _descExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      firstChild: Text(
                        product.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.grey600, height: 1.6),
                      ),
                      secondChild: Text(
                        product.description,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: AppColors.grey600, height: 1.6),
                      ),
                    ),
                    if (product.description.length > 100)
                      TextButton(
                        onPressed: () =>
                            setState(() => _descExpanded = !_descExpanded),
                        style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero),
                        child: Text(
                            _descExpanded ? 'Show Less' : 'Read More'),
                      ),

                    // Specifications
                    if (product.specifications.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text('Specifications',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      ...product.specifications.entries.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 130,
                                child: Text(entry.key,
                                    style: const TextStyle(
                                        color: AppColors.grey500,
                                        fontSize: 13)),
                              ),
                              Expanded(
                                child: Text(entry.value.toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Reviews Section
                    const SizedBox(height: 24),
                    _ReviewsSection(productId: widget.productId),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),

      // Bottom Action Bar
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Add to Cart
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (product.isOutOfStock || _isAdding)
                    ? null
                    : () => _addToCart(product, false),
                icon: _isAdding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.shopping_cart_outlined, size: 20),
                label: const Text('Add to Cart'),
              ),
            ),
            const SizedBox(width: 12),
            // Buy Now
            Expanded(
              child: ElevatedButton(
                onPressed: (product.isOutOfStock || _isAdding)
                    ? null
                    : () => _addToCart(product, true),
                child: Text(
                  product.isOutOfStock ? 'Out of Stock' : 'Buy Now',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(ProductModel product, bool buyNow) async {
    if (_isAdding) return;
    setState(() => _isAdding = true);

    final isClothingOrFashion = product.categoryId == 'cat_fashion' ||
        product.categoryName.toLowerCase().contains('fashion') ||
        product.categoryName.toLowerCase().contains('cloth') ||
        product.categoryName.toLowerCase().contains('apparel');

    final effectiveSizes = isClothingOrFashion
        ? (product.sizes.any((s) => s.toUpperCase().contains('UK'))
            ? const ['S', 'M', 'L', 'XL', 'XXL']
            : (product.sizes.isNotEmpty ? product.sizes : const ['S', 'M', 'L', 'XL', 'XXL']))
        : const <String>[];

    final chosenSize = effectiveSizes.isNotEmpty ? (_selectedSize ?? effectiveSizes.first) : null;

    try {
      await ref.read(cartNotifierProvider.notifier).addToCart(
            CartItemModel(
              id: const Uuid().v4(),
              productId: product.id,
              productName: product.name,
              productImage: product.primaryImage ?? '',
              price: product.discountPrice,
              originalPrice: product.price,
              quantity: _quantity,
              selectedSize: chosenSize,
              selectedColor: null,
              addedAt: DateTime.now(),
            ),
          );

      if (mounted) {
        setState(() => _isAdding = false);
        if (buyNow) {
          context.push(RouteNames.cart);
        } else {
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.grey900,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: const Text(
                      'Added to cart!',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
              action: SnackBarAction(
                label: 'View Cart',
                textColor: AppColors.primaryLight,
                onPressed: () => context.push(RouteNames.cart),
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAdding = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add to cart: $e')),
        );
      }
    }
  }

  void _openImageViewer(List<String> images, int initialIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(
          images: images,
          initialIndex: initialIndex,
        ),
      ),
    );
  }
}

class _StockStatusBadge extends StatelessWidget {
  final ProductModel product;
  const _StockStatusBadge({required this.product});

  @override
  Widget build(BuildContext context) {
    if (product.isOutOfStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text('Out of Stock',
            style: TextStyle(
                color: AppColors.error, fontWeight: FontWeight.w600)),
      );
    }
    if (product.isLowStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('Only ${product.stock} left!',
            style: const TextStyle(
                color: AppColors.warning, fontWeight: FontWeight.w600)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text('In Stock',
          style: TextStyle(
              color: AppColors.success, fontWeight: FontWeight.w600)),
    );
  }
}

class _ReviewsSection extends ConsumerWidget {
  final String productId;
  const _ReviewsSection({required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(reviewsProvider(productId));
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Reviews',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 12),
        reviews.when(
          data: (reviewList) {
            if (reviewList.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No reviews yet. Be the first to review!',
                      style: TextStyle(color: AppColors.grey400)),
                ),
              );
            }
            return Column(
              children: reviewList
                  .take(3)
                  .map((r) => _ReviewCard(review: r))
                  .toList(),
            );
          },
          loading: () =>
              const Center(child: CircularProgressIndicator()),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final dynamic review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                child: Text(
                  review.userName.isNotEmpty ? review.userName[0] : 'U',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.userName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    RatingBarIndicator(
                      rating: review.rating.toDouble(),
                      itemBuilder: (ctx, _) => const Icon(
                          Icons.star_rounded,
                          color: AppColors.starColor),
                      itemCount: 5,
                      itemSize: 14,
                    ),
                  ],
                ),
              ),
              Text(
                AppFormatters.formatRelativeTime(review.createdAt),
                style: const TextStyle(
                    color: AppColors.grey400, fontSize: 11),
              ),
            ],
          ),
          if (review.review.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.review,
                style: const TextStyle(
                    color: AppColors.grey600, fontSize: 13, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenImageViewer(
      {required this.images, required this.initialIndex});

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text('${_currentIndex + 1} / ${widget.images.length}'),
      ),
      body: CarouselSlider.builder(
        itemCount: widget.images.length,
        options: CarouselOptions(
          height: double.infinity,
          viewportFraction: 1.0,
          initialPage: _currentIndex,
          onPageChanged: (i, _) => setState(() => _currentIndex = i),
        ),
        itemBuilder: (ctx, i, _) => InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: widget.images[i],
            fit: BoxFit.contain,
            placeholder: (_, __) => const Center(
                child: CircularProgressIndicator(color: Colors.white)),
            errorWidget: (_, __, ___) => const Icon(Icons.broken_image,
                color: Colors.white54, size: 64),
          ),
        ),
      ),
    );
  }
}
