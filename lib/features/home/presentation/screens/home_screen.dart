import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../features/products/presentation/providers/product_provider.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../data/services/firestore_services.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentBannerIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider).valueOrNull;
    final banners = ref.watch(bannersProvider);
    final categories = ref.watch(categoriesProvider);
    final flashSale = ref.watch(flashSaleProvider);
    final bestSellers = ref.watch(bestSellersProvider);
    final newArrivals = ref.watch(newArrivalsProvider);
    final featured = ref.watch(featuredProductsProvider);
    final unreadNotifCount =
        ref.watch(unreadNotificationCountProvider).valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            floating: true,
            pinned: false,
            snap: true,
            backgroundColor: theme.colorScheme.surface,
            elevation: 0,
            toolbarHeight: 70,
            title: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                  backgroundImage: user?.profileImage != null
                      ? CachedNetworkImageProvider(user!.profileImage!)
                      : null,
                  child: user?.profileImage == null
                      ? Text(
                          (user?.fullName.isNotEmpty == true)
                              ? user!.fullName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _getGreeting(),
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.grey400),
                      ),
                      Text(
                        user?.fullName.split(' ').first ?? 'Shopper',
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.notifications_outlined),
                    if (unreadNotifCount > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 1.5,
                            ),
                          ),
                          constraints:
                              const BoxConstraints(minWidth: 16, minHeight: 16),
                          child: Text(
                            unreadNotifCount > 99
                                ? '99+'
                                : '$unreadNotifCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => context.push(RouteNames.notifications),
              ),
              IconButton(
                icon: const Icon(Icons.auto_awesome, color: AppColors.primary),
                tooltip: '24×7 AI Support Assistant',
                onPressed: () => context.push(RouteNames.supportChat),
              ),
              const SizedBox(width: 4),
            ],
          ),

          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: GestureDetector(
                onTap: () => context.push(RouteNames.search),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded,
                          color: AppColors.grey400, size: 22),
                      const SizedBox(width: 12),
                      Text(
                        'Search products, brands...',
                        style: TextStyle(
                            color: AppColors.grey400, fontSize: 14),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            size: 16, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Banners Carousel
          SliverToBoxAdapter(
            child: banners.when(
              data: (bannerList) {
                if (bannerList.isEmpty) return const SizedBox.shrink();
                return Column(
                  children: [
                    CarouselSlider.builder(
                      itemCount: bannerList.length,
                      options: CarouselOptions(
                        height: 180,
                        viewportFraction: 0.92,
                        enlargeCenterPage: true,
                        autoPlay: true,
                        autoPlayInterval: const Duration(seconds: 4),
                        autoPlayCurve: Curves.fastOutSlowIn,
                        onPageChanged: (index, _) =>
                            setState(() => _currentBannerIndex = index),
                      ),
                      itemBuilder: (ctx, index, realIdx) {
                        final banner = bannerList[index];
                        return GestureDetector(
                          onTap: () {
                            if (banner.targetType == 'category' &&
                                banner.targetId != null) {
                              context.push(
                                  '${RouteNames.categoryProducts}/${banner.targetId}');
                            }
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: AppColors.primaryGradient,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CachedNetworkImage(
                                  imageUrl: banner.imageUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (ctx, url) => Container(
                                    color: AppColors.primaryLight.withValues(alpha: 0.3),
                                  ),
                                  errorWidget: (ctx, url, error) => Container(
                                    decoration: const BoxDecoration(
                                      gradient: AppColors.primaryGradient,
                                    ),
                                    child: const Icon(
                                        Icons.image_outlined,
                                        color: Colors.white54,
                                        size: 48),
                                  ),
                                ),
                                // Overlay gradient
                                Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        Colors.black.withValues(alpha: 0.5),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 16,
                                  left: 16,
                                  right: 16,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(banner.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 16,
                                          )),
                                      if (banner.subtitle != null)
                                        Text(banner.subtitle!,
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.8),
                                              fontSize: 12,
                                            )),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        bannerList.length,
                        (index) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: _currentBannerIndex == index ? 20 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: _currentBannerIndex == index
                                ? AppColors.primary
                                : AppColors.grey300,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
              loading: () => _buildBannerShimmer(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),

          // Categories
          SliverToBoxAdapter(
            child: Column(
              children: [
                const SizedBox(height: 24),
                SectionHeader(
                  title: 'Categories',
                  onSeeAll: () => context.go(RouteNames.categories),
                ),
                const SizedBox(height: 12),
                categories.when(
                  data: (cats) => SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: cats.length,
                      itemBuilder: (ctx, i) => _CategoryChip(
                        category: cats[i],
                        onTap: () => context.push(
                            '${RouteNames.categoryProducts}/${cats[i].id}'),
                      ),
                    ),
                  ),
                  loading: () => _buildCategoryShimmer(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),

          // Flash Sale
          flashSale.when(
            data: (products) {
              if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: _ProductSection(
                  title: '⚡ Flash Sale',
                  products: products,
                  titleColor: AppColors.flashSaleColor,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // Best Sellers
          bestSellers.when(
            data: (products) {
              if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: _ProductSection(
                  title: '🏆 Best Sellers',
                  products: products,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // New Arrivals
          newArrivals.when(
            data: (products) {
              if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: _ProductSection(
                  title: '✨ New Arrivals',
                  products: products,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // Featured
          featured.when(
            data: (products) {
              if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverToBoxAdapter(
                child: _ProductSection(
                  title: '⭐ Featured',
                  products: products,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  Widget _buildBannerShimmer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.shimmerBaseDark : AppColors.shimmerBase,
      highlightColor: isDark ? AppColors.shimmerHighlightDark : AppColors.shimmerHighlight,
      child: Container(
        height: 180,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildCategoryShimmer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fillColor = isDark ? AppColors.darkSurface : Colors.white;
    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.shimmerBaseDark : AppColors.shimmerBase,
      highlightColor: isDark ? AppColors.shimmerHighlightDark : AppColors.shimmerHighlight,
      child: SizedBox(
        height: 100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: 6,
          itemBuilder: (_, __) => Container(
            width: 72,
            margin: const EdgeInsets.only(right: 12),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: fillColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(height: 6),
                Container(width: 50, height: 10, color: fillColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final dynamic category;
  final VoidCallback onTap;

  const _CategoryChip({required this.category, required this.onTap});

  static const List<Color> _colors = [
    Color(0xFF6C3CE1),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFFEF4444),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
    Color(0xFF84CC16),
  ];

  @override
  Widget build(BuildContext context) {
    final colorIndex = category.name.hashCode % _colors.length;
    final color = _colors[colorIndex.abs()];

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
              ),
              child: category.image != null
                  ? ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: category.image!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) =>
                            Icon(_getCategoryIcon(category.name),
                                color: color, size: 28),
                      ),
                    )
                  : Icon(_getCategoryIcon(category.name),
                      color: color, size: 28),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String name) {
    final n = name.toLowerCase();
    if (n.contains('electron')) return Icons.devices_rounded;
    if (n.contains('fashion') || n.contains('cloth')) return Icons.checkroom_rounded;
    if (n.contains('shoe') || n.contains('footwear')) return Icons.manage_search;
    if (n.contains('beauty') || n.contains('cosmetic')) return Icons.face_retouching_natural;
    if (n.contains('grocery') || n.contains('food')) return Icons.local_grocery_store_rounded;
    if (n.contains('sport')) return Icons.sports_tennis_rounded;
    if (n.contains('furniture') || n.contains('home')) return Icons.chair_rounded;
    if (n.contains('access')) return Icons.watch_rounded;
    if (n.contains('toy')) return Icons.toys_rounded;
    if (n.contains('book')) return Icons.menu_book_rounded;
    return Icons.category_rounded;
  }
}

class _ProductSection extends StatelessWidget {
  final String title;
  final List<dynamic> products;
  final Color? titleColor;

  const _ProductSection({
    required this.title,
    required this.products,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 24),
        SectionHeader(
          title: title,
          titleColor: titleColor,
          onSeeAll: () {
            String type = 'all';
            if (title.contains('Flash')) {
              type = 'flash_sale';
            } else if (title.contains('Best')) {
              type = 'best_seller';
            } else if (title.contains('New')) {
              type = 'new_arrival';
            } else if (title.contains('Featured')) {
              type = 'featured';
            }
            final encodedTitle = Uri.encodeComponent(title);
            context.push('${RouteNames.productListing}?type=$type&title=$encodedTitle');
          },
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 260,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            itemBuilder: (ctx, i) => Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ProductCard(product: products[i], width: 160),
            ),
          ),
        ),
      ],
    );
  }
}
