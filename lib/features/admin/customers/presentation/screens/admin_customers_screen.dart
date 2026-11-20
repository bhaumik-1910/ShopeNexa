import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/core/utils/formatters.dart';
import 'package:shopnexa/features/admin/dashboard/presentation/providers/admin_provider.dart';
import 'package:shopnexa/data/models/user_model.dart';
import 'package:shopnexa/data/services/customer_service.dart';
import 'package:shopnexa/data/services/auth_service.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';

class AdminCustomersScreen extends ConsumerStatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  ConsumerState<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends ConsumerState<AdminCustomersScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context, ) {
    final customersAsync = ref.watch(adminCustomersProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync with Firebase',
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Syncing registered customers with Firebase...'),
                  duration: Duration(seconds: 1),
                ),
              );
              await ref.read(customerServiceProvider).syncWithFirebase();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search customers...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: customersAsync.when(
              data: (customers) {
                final filtered = _searchQuery.isEmpty
                    ? customers
                    : customers.where((c) =>
                        c.fullName.toLowerCase().contains(_searchQuery) ||
                        c.email.toLowerCase().contains(_searchQuery) ||
                        c.phone.contains(_searchQuery)).toList();

                if (filtered.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.people_outline,
                    title: 'No customers',
                    subtitle: 'Registered users will appear here',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final customer = filtered[i];
                    return ListTile(
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 4),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        backgroundImage: customer.profileImage != null
                            ? CachedNetworkImageProvider(
                                customer.profileImage!)
                            : null,
                        child: customer.profileImage == null
                            ? Text(
                                customer.fullName.isNotEmpty
                                    ? customer.fullName[0].toUpperCase()
                                    : 'U',
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700),
                              )
                            : null,
                      ),
                      title: Text(customer.fullName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(customer.email,
                          style: const TextStyle(
                              color: AppColors.grey500, fontSize: 12)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                AppFormatters.formatRelativeTime(
                                    customer.createdAt),
                                style: const TextStyle(
                                    color: AppColors.grey400, fontSize: 11),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: customer.isBlocked
                                      ? AppColors.errorLight
                                      : AppColors.successLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  customer.isBlocked ? 'Blocked' : 'Active',
                                  style: TextStyle(
                                      color: customer.isBlocked
                                          ? AppColors.error
                                          : AppColors.success,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 10),
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.error, size: 20),
                            tooltip: 'Delete User',
                            onPressed: () =>
                                _confirmDeleteCustomer(context, customer),
                          ),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.grey400, size: 20),
                        ],
                      ),
                      onTap: () => context.push(
                          '${RouteNames.adminCustomerDetail}/${customer.uid}'),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) {
                final fallback = ref.read(customerServiceProvider).getAllCustomers();
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: fallback.length,
                  itemBuilder: (ctx, i) {
                    final customer = fallback[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        child: Text(
                          customer.fullName.isNotEmpty ? customer.fullName[0].toUpperCase() : 'U',
                          style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text(customer.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(customer.email, style: const TextStyle(color: AppColors.grey500, fontSize: 12)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Active', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w700, fontSize: 10)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCustomer(BuildContext context, UserModel customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 28),
            SizedBox(width: 8),
            Text('Delete Customer'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to permanently delete "${customer.fullName}"?',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              customer.email,
              style: const TextStyle(color: AppColors.grey500, fontSize: 13),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will permanently remove this customer from the platform and revoke their access. This action cannot be undone.',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Delete Permanently',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(customerServiceProvider).deleteCustomer(customer.uid);
        await ref.read(authServiceProvider).deleteCustomerByAdmin(uid: customer.uid);

        ref.invalidate(adminCustomerProvider(customer.uid));
        ref.invalidate(adminCustomersProvider);
        ref.invalidate(adminStatsProvider);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.grey900,
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Customer "${customer.fullName}" deleted successfully.',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text('Failed to delete customer: $e'),
            ),
          );
        }
      }
    }
  }
}
