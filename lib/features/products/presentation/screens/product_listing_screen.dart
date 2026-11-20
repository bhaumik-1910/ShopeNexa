import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/category_model.dart';
import '../providers/product_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/section_header.dart';

class ProductListingScreen extends ConsumerStatefulWidget {
  final String? type;
  final String? title;
  final String? categoryId;

  const ProductListingScreen({
    super.key,
    this.type,
    this.title,
    this.categoryId,
  });

  @override
  ConsumerState<ProductListingScreen> createState() => _ProductListingScreenState();
}

class _ProductListingScreenState extends ConsumerState<ProductListingScreen> {
  String _selectedCategory = 'all';
  String _selectedSort = 'newest';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    if (widget.categoryId != null && widget.categoryId!.isNotEmpty) {
      _selectedCategory = widget.categoryId!;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cartCount = ref.watch(cartCountProvider).valueOrNull ?? 0;

    // Get products stream based on section type
    AsyncValue<List<ProductModel>> productsAsync;
    switch (widget.type) {
      case 'flash_sale':
        productsAsync = ref.watch(flashSaleProvider);
        break;
      case 'best_seller':
        productsAsync = ref.watch(bestSellersProvider);
        break;
      case 'new_arrival':
        productsAsync = ref.watch(newArrivalsProvider);
        break;
      case 'featured':
        productsAsync = ref.watch(featuredProductsProvider);
        break;
      default:
        productsAsync = ref.watch(allProductsProvider);
        break;
    }

    final categoriesAsync = ref.watch(categoriesProvider);

    final displayTitle = widget.title ??
        (widget.type == 'flash_sale'
            ? '⚡ Flash Sale'
            : widget.type == 'best_seller'
                ? '🏆 Best Sellers'
                : widget.type == 'new_arrival'
                    ? '✨ New Arrivals'
                    : widget.type == 'featured'
                        ? '⭐ Featured Products'
                        : 'All Products');

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).canPop() ? Navigator.of(context).pop() : context.go(RouteNames.home),
        ),
        title: Text(
          displayTitle,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () => context.push(RouteNames.search),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_bag_outlined),
                tooltip: 'Cart',
                onPressed: () => context.push(RouteNames.cart),
              ),
              if (cartCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$cartCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: productsAsync.when(
        data: (allProducts) {
          // Filter by category
          var filtered = allProducts;
          if (_selectedCategory != 'all') {
            filtered = filtered.where((p) => p.categoryId == _selectedCategory).toList();
          }

          // Filter by search query
          if (_searchQuery.trim().isNotEmpty) {
            final query = _searchQuery.trim().toLowerCase();
            filtered = filtered.where((p) =>
                p.name.toLowerCase().contains(query) ||
                p.brand.toLowerCase().contains(query) ||
                p.categoryName.toLowerCase().contains(query)).toList();
          }

          // Apply sort
          final sortedList = List<ProductModel>.from(filtered);
          switch (_selectedSort) {
            case 'price_low':
              sortedList.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
              break;
            case 'price_high':
              sortedList.sort((a, b) => b.effectivePrice.compareTo(a.effectivePrice));
              break;
            case 'rating':
              sortedList.sort((a, b) => b.rating.compareTo(a.rating));
              break;
            case 'popular':
              sortedList.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
              break;
            case 'newest':
            default:
              sortedList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
              break;
          }

          return Column(
            children: [
              // Search input
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Search in $displayTitle...',
                    hintStyle: const TextStyle(color: AppColors.grey400, fontSize: 14),
                    prefixIcon: const Icon(Icons.search, color: AppColors.grey500, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.grey100,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // Horizontal Categories Filter
              categoriesAsync.when(
                data: (categories) {
                  return SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: [
                        _buildFilterChip('All', 'all', allProducts.length),
                        ...categories.map((cat) {
                          final count = allProducts.where((p) => p.categoryId == cat.id).length;
                          return _buildFilterChip(cat.name, cat.id, count);
                        }),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),

              const SizedBox(height: 8),

              // Results count and sorting
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${sortedList.length} Products found',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.grey700,
                      ),
                    ),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedSort,
                        icon: const Icon(Icons.tune_rounded, size: 18, color: AppColors.primary),
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        items: const [
                          DropdownMenuItem(value: 'newest', child: Text('Sort: Newest')),
                          DropdownMenuItem(value: 'price_low', child: Text('Price: Low to High')),
                          DropdownMenuItem(value: 'price_high', child: Text('Price: High to Low')),
                          DropdownMenuItem(value: 'rating', child: Text('Highest Rated')),
                          DropdownMenuItem(value: 'popular', child: Text('Most Popular')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedSort = val);
                        },
                      ),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1),

              // Products Grid
              Expanded(
                child: sortedList.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.search_off_rounded,
                        title: 'No products match your filter',
                        subtitle: 'Try selecting a different category or search term',
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.63,
                        ),
                        itemCount: sortedList.length,
                        itemBuilder: (ctx, i) => ProductCard(product: sortedList[i]),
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

  Widget _buildFilterChip(String label, String value, int count) {
    final isSelected = _selectedCategory == value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(
          count > 0 ? '$label ($count)' : label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.grey800,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        selected: isSelected,
        selectedColor: AppColors.primary,
        backgroundColor: AppColors.grey100,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.grey300,
          ),
        ),
        onSelected: (_) => setState(() => _selectedCategory = value),
      ),
    );
  }
}
