import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../data/models/product_model.dart';
import '../../../../features/products/presentation/providers/product_provider.dart';
import '../../../../shared/widgets/product_card.dart';
import '../../../../shared/widgets/section_header.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: categories.when(
        data: (cats) => cats.isEmpty
            ? const EmptyStateWidget(
                icon: Icons.category_outlined,
                title: 'No Categories',
                subtitle: 'Categories will appear here',
              )
            : GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.4,
                ),
                itemCount: cats.length,
                itemBuilder: (ctx, i) {
                  final cat = cats[i];
                  return GestureDetector(
                    onTap: () => context
                        .push('${RouteNames.categoryProducts}/${cat.id}'),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _getCategoryColor(cat.name),
                            _getCategoryColor(cat.name).withValues(alpha: 0.7),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(
                        children: [
                          if (cat.image != null)
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  cat.image!,
                                  fit: BoxFit.cover,
                                  color: Colors.black.withValues(alpha: 0.3),
                                  colorBlendMode: BlendMode.darken,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Text(
                                  cat.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  Color _getCategoryColor(String name) {
    final n = name.toLowerCase();
    if (n.contains('electron')) return const Color(0xFF6C3CE1);
    if (n.contains('fashion')) return const Color(0xFFEC4899);
    if (n.contains('shoe')) return const Color(0xFFF97316);
    if (n.contains('beauty')) return const Color(0xFFF59E0B);
    if (n.contains('grocery')) return const Color(0xFF10B981);
    if (n.contains('sport')) return const Color(0xFF3B82F6);
    if (n.contains('furniture')) return const Color(0xFF8B5CF6);
    if (n.contains('access')) return const Color(0xFF06B6D4);
    return AppColors.primary;
  }
}
