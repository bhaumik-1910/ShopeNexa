import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:debounce_throttle/debounce_throttle.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../features/products/presentation/providers/product_provider.dart';
import '../../../../shared/widgets/section_header.dart';
import '../../../../shared/widgets/product_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _searchController = TextEditingController();
  final _debouncer = Debouncer<String>(
    const Duration(milliseconds: 500),
    initialValue: '',
    onChanged: (v) {},
  );
  String _query = '';

  final List<String> _recentSearches = [
    'iPhone', 'Nike shoes', 'Samsung TV', 'Kurta',
  ];

  @override
  void initState() {
    super.initState();
    _debouncer.values.listen((value) {
      if (mounted) {
        setState(() => _query = value);
        ref.read(searchQueryProvider.notifier).state = value;
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = ref.watch(searchResultsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          autofocus: true,
          style: TextStyle(
              color: theme.colorScheme.onSurface,
              fontSize: 16,
              fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            hintText: 'Search products, brands...',
            border: InputBorder.none,
            hintStyle: TextStyle(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                fontSize: 15),
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          onChanged: (v) => _debouncer.value = v,
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _searchController.clear();
                _debouncer.value = '';
                setState(() => _query = '');
                ref.read(searchQueryProvider.notifier).state = '';
              },
            ),
        ],
      ),
      body: _query.isEmpty
          ? _buildSuggestions(context, theme)
          : _buildResults(context, results),
    );
  }

  Widget _buildSuggestions(BuildContext context, ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_recentSearches.isNotEmpty) ...[
            Text('Recent Searches',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recentSearches
                  .map((s) => GestureDetector(
                        onTap: () {
                          _searchController.text = s;
                          _debouncer.value = s;
                        },
                        child: Chip(
                          label: Text(s),
                          labelStyle: TextStyle(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          backgroundColor: theme.colorScheme.surfaceContainerHighest,
                          avatar: Icon(Icons.history,
                              size: 16, color: theme.colorScheme.primary),
                          deleteIcon: Icon(Icons.close,
                              size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
                          side: BorderSide(
                              color: theme.colorScheme.outline.withValues(alpha: 0.3), width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          onDeleted: () =>
                              setState(() => _recentSearches.remove(s)),
                        ),
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 24),
          Text('Popular Searches',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                'Electronics', 'Fashion', 'Beauty', 'Mobiles',
                'Laptops', 'Shoes', 'Watches', 'Toys',
              ]
                  .map((s) => GestureDetector(
                        onTap: () {
                          _searchController.text = s;
                          _debouncer.value = s;
                        },
                        child: Chip(
                          label: Text(s),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.08),
                          labelStyle: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          side: BorderSide(
                              color: AppColors.primary.withValues(alpha: 0.2)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ))
                  .toList(),
            ),
          ],
        ),
      );
  }

  Widget _buildResults(
      BuildContext context, AsyncValue<List<dynamic>> results) {
    return results.when(
      data: (products) {
        if (products.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.search_off_rounded,
            title: 'No results for "$_query"',
            subtitle: 'Try different keywords or browse categories',
            buttonText: 'Browse Categories',
            onButton: () => context.go(RouteNames.categories),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.63,
          ),
          itemCount: products.length,
          itemBuilder: (ctx, i) => ProductCard(product: products[i]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => AppErrorWidget(message: e.toString()),
    );
  }
}
