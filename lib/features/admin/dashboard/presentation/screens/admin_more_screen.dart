import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/features/auth/presentation/providers/auth_provider.dart';
import 'package:shopnexa/data/services/database_seeder_service.dart';

class AdminMoreScreen extends ConsumerWidget {
  const AdminMoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('More')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _MenuItem(
            icon: Icons.storefront_outlined,
            label: 'View Customer Store',
            route: RouteNames.home,
          ),
          const _MenuItem(
            icon: Icons.category_outlined,
            label: 'Categories',
            route: RouteNames.adminCategories,
          ),
          const _MenuItem(
            icon: Icons.local_offer_outlined,
            label: 'Coupons',
            route: RouteNames.adminCoupons,
          ),
          const _MenuItem(
            icon: Icons.image_outlined,
            label: 'Banners',
            route: RouteNames.adminBanners,
          ),
          const _MenuItem(
            icon: Icons.star_outline_rounded,
            label: 'Reviews',
            route: RouteNames.adminReviews,
          ),
          const _MenuItem(
            icon: Icons.notifications_outlined,
            label: 'Send Notifications',
            route: RouteNames.adminNotifications,
          ),
          const _MenuItem(
            icon: Icons.support_agent_rounded,
            label: 'Customer Support Inbox',
            route: RouteNames.adminSupportInbox,
          ),
          const _MenuItem(
            icon: Icons.bar_chart_outlined,
            label: 'Reports & Analytics',
            route: RouteNames.adminReports,
          ),
          const SizedBox(height: 12),
          // ─── Firebase Database Sync Action ──────────────────────────────
          const _SyncFirebaseCard(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authNotifierProvider.notifier).logout();
              if (context.mounted) context.go(RouteNames.login);
            },
            icon: const Icon(Icons.logout, color: AppColors.error),
            label: const Text('Admin Logout',
                style: TextStyle(color: AppColors.error)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size(double.infinity, 50),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3)),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          title: Text(label,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.grey300),
          onTap: () => context.go(route),
        ),
      ),
    );
  }
}

class _SyncFirebaseCard extends ConsumerStatefulWidget {
  const _SyncFirebaseCard();

  @override
  ConsumerState<_SyncFirebaseCard> createState() => _SyncFirebaseCardState();
}

class _SyncFirebaseCardState extends ConsumerState<_SyncFirebaseCard> {
  bool _isSyncing = false;
  String _currentStage = '';
  double _progress = 0.0;

  Future<void> _handleSync() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.cloud_upload_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Sync to Firebase?'),
          ],
        ),
        content: const Text(
          'This will upload all 60+ new 2026 products, categories, and banners directly into your live Firebase Firestore database.\n\nContinue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Start Sync'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() {
      _isSyncing = true;
      _currentStage = 'Starting sync...';
      _progress = 0.05;
    });

    final seeder = ref.read(databaseSeederServiceProvider);
    final result = await seeder.seedAll(
      onProgress: (stage, progress) {
        if (mounted) {
          setState(() {
            _currentStage = stage;
            _progress = progress;
          });
        }
      },
    );

    if (!mounted) return;

    setState(() {
      _isSyncing = false;
    });

    if (result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Text(
            '🔥 Successfully synced ${result.productsCount} products, ${result.categoriesCount} categories & ${result.bannersCount} banners to Firebase Firestore!',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Text('Sync failed: ${result.errorMessage}'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.secondary.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.cloud_upload_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sync 2026 Catalog to Firebase',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Push all 2026 products & categories to Firestore',
                      style: TextStyle(fontSize: 12, color: AppColors.grey500),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_isSyncing) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: _progress,
              backgroundColor: AppColors.primary.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 6),
            Text(
              _currentStage,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
          ] else ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _handleSync,
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: const Text('Sync Catalog to Firebase Now'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

