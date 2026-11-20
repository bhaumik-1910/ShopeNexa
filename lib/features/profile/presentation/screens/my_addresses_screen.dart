import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../features/checkout/presentation/providers/checkout_provider.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/models/address_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../shared/widgets/section_header.dart';

class MyAddressesScreen extends ConsumerWidget {
  const MyAddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(addressesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Addresses')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteNames.addAddress),
        icon: const Icon(Icons.add),
        label: const Text('Add Address'),
      ),
      body: addressesAsync.when(
        data: (addresses) => addresses.isEmpty
            ? EmptyStateWidget(
                icon: Icons.location_on_outlined,
                title: 'No saved addresses',
                subtitle: 'Add your delivery addresses here',
                buttonText: 'Add Address',
                onButton: () => context.push(RouteNames.addAddress),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: addresses.length,
                itemBuilder: (ctx, i) {
                  final addr = addresses[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: addr.isDefault
                            ? AppColors.primary
                            : theme.colorScheme.outline.withValues(alpha: 0.3),
                        width: addr.isDefault ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                addr.addressType.toUpperCase(),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (addr.isDefault) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text('DEFAULT',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    )),
                              ),
                            ],
                            const Spacer(),
                            PopupMenuButton<String>(
                              onSelected: (value) =>
                                  _handleAction(context, ref, value, addr),
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                    value: 'edit', child: Text('Edit')),
                                const PopupMenuItem(
                                    value: 'default',
                                    child: Text('Set as Default')),
                                const PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete',
                                        style:
                                            TextStyle(color: AppColors.error))),
                              ],
                              child: const Icon(Icons.more_vert,
                                  color: AppColors.grey400),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(addr.fullName,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text(addr.phone,
                            style: const TextStyle(
                                color: AppColors.grey500, fontSize: 13)),
                        Text(addr.fullAddress,
                            style: const TextStyle(
                                color: AppColors.grey600,
                                fontSize: 13,
                                height: 1.4)),
                      ],
                    ),
                  );
                },
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => AppErrorWidget(message: e.toString()),
      ),
    );
  }

  void _handleAction(
      BuildContext context, WidgetRef ref, String action, AddressModel addr) async {
    final localUser = ref.read(localUserSessionProvider);
    final userId = FirebaseAuth.instance.currentUser?.uid ??
        (localUser != null && localUser.uid.isNotEmpty ? localUser.uid : 'guest');
    final service = ref.read(addressServiceProvider);

    switch (action) {
      case 'edit':
        context.push('${RouteNames.addAddress}?addressId=${addr.id}', extra: addr);
        break;
      case 'default':
        await service.setDefaultAddress(userId, addr.id);
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete Address'),
            content: const Text('Are you sure you want to delete this address?'),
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
        if (confirmed == true) {
          await service.deleteAddress(userId, addr.id);
        }
        break;
    }
  }
}
