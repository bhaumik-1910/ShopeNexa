import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/data/models/category_model.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/features/products/presentation/providers/product_provider.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class AdminCategoriesScreen extends ConsumerWidget {
  const AdminCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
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
        title: const Text('Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push(RouteNames.adminAddCategory),
          ),
        ],
      ),
      body: categoriesAsync.when(
        data: (categories) => categories.isEmpty
            ? EmptyStateWidget(
                icon: Icons.category_outlined,
                title: 'No categories',
                subtitle: 'Create your first category',
                buttonText: 'Add Category',
                onButton: () => context.push(RouteNames.adminAddCategory),
              )
            : ReorderableListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: categories.length,
                // onReorderItem passes the already-adjusted newIndex.
                onReorderItem: (oldIndex, newIndex) async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await ref.read(categoryServiceProvider).reorderCategories(
                          categories.map((c) => c.id).toList(),
                          oldIndex,
                          newIndex,
                        );
                  } catch (e) {
                    messenger.showSnackBar(
                        SnackBar(content: Text('Could not reorder: $e')));
                  }
                },
                itemBuilder: (ctx, i) {
                  final cat = categories[i];
                  return Container(
                    key: Key(cat.id),
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                            color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: cat.image != null
                            ? CachedNetworkImage(
                                imageUrl: cat.image!,
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Container(
                                    width: 48,
                                    height: 48,
                                    color: AppColors.grey100,
                                    child: const Icon(Icons.category_outlined,
                                        color: AppColors.grey300)),
                              )
                            : Container(
                                width: 48,
                                height: 48,
                                color: AppColors.primary.withValues(alpha: 0.1),
                                child: const Icon(Icons.category_outlined,
                                    color: AppColors.primary),
                              ),
                      ),
                      title: Text(cat.name,
                          style:
                              const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${cat.productCount} products',
                          style: const TextStyle(
                              color: AppColors.grey400, fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: cat.isActive
                                  ? AppColors.successLight
                                  : AppColors.grey100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              cat.isActive ? 'Active' : 'Hidden',
                              style: TextStyle(
                                  color: cat.isActive
                                      ? AppColors.success
                                      : AppColors.grey400,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          PopupMenuButton<String>(
                            onSelected: (action) => _handleAction(
                                context, ref, action, cat),
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                  value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(cat.isActive
                                    ? 'Hide'
                                    : 'Show'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete',
                                    style: TextStyle(color: AppColors.error)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      onTap: () => context.push(
                          '${RouteNames.adminEditCategory}/${cat.id}'),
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

  void _handleAction(BuildContext context, WidgetRef ref, String action,
      CategoryModel cat) async {
    final service = ref.read(categoryServiceProvider);
    switch (action) {
      case 'edit':
        context.push('${RouteNames.adminEditCategory}/${cat.id}');
        break;
      case 'toggle':
        await service.toggleCategory(cat.id, !cat.isActive);
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete Category'),
            content: Text('Delete "${cat.name}"?'),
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
        if (confirmed == true) await service.deleteCategory(cat.id);
        break;
    }
  }
}
