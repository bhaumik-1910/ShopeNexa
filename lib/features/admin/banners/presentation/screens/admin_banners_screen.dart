import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/data/models/banner_model.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/data/services/storage_service.dart';
import 'package:shopnexa/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shopnexa/shared/widgets/section_header.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:cached_network_image/cached_network_image.dart';

final adminBannersProvider = StreamProvider<List<BannerModel>>((ref) {
  return FirebaseFirestore.instance
      .collection('banners')
      .orderBy('sortOrder')
      .snapshots()
      .map((s) => s.docs
          .map((d) => BannerModel.fromMap(d.data(), id: d.id))
          .toList());
});

class AdminBannersScreen extends ConsumerWidget {
  const AdminBannersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bannersAsync = ref.watch(adminBannersProvider);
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
        title: const Text('Banners'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => context.push(RouteNames.adminAddBanner),
          ),
        ],
      ),
      body: bannersAsync.when(
        data: (banners) => banners.isEmpty
            ? EmptyStateWidget(
                icon: Icons.image_outlined,
                title: 'No banners',
                subtitle: 'Add banners for the home carousel',
                buttonText: 'Add Banner',
                onButton: () => context.push(RouteNames.adminAddBanner),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: banners.length,
                itemBuilder: (ctx, i) {
                  final banner = banners[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                            color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                          child: AspectRatio(
                            aspectRatio: 3,
                            child: CachedNetworkImage(
                              imageUrl: banner.imageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Container(
                                color: AppColors.grey100,
                                child: const Icon(Icons.image_not_supported_outlined,
                                    color: AppColors.grey300, size: 36),
                              ),
                            ),
                          ),
                        ),
                        ListTile(
                          title: Text(banner.title.isNotEmpty ? banner.title : 'Banner ${i + 1}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: banner.isActive ? AppColors.successLight : AppColors.grey100,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  banner.isActive ? 'Active' : 'Hidden',
                                  style: TextStyle(
                                      color: banner.isActive ? AppColors.success : AppColors.grey400,
                                      fontSize: 11, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) =>
                                _handleAction(context, ref, action, banner),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(banner.isActive ? 'Hide' : 'Show'),
                              ),
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete',
                                    style: TextStyle(color: AppColors.error)),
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

  void _handleAction(BuildContext context, WidgetRef ref, String action, BannerModel banner) async {
    final service = ref.read(bannerServiceProvider);
    switch (action) {
      case 'toggle':
        await service.toggleBanner(banner.id, !banner.isActive);
        break;
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Delete Banner'),
            content: const Text('Delete this banner?'),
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
        if (confirmed == true) await service.deleteBanner(banner.id);
        break;
    }
  }
}

class AddBannerScreen extends ConsumerStatefulWidget {
  const AddBannerScreen({super.key});

  @override
  ConsumerState<AddBannerScreen> createState() => _AddBannerScreenState();
}

class _AddBannerScreenState extends ConsumerState<AddBannerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _subtitleCtrl = TextEditingController();
  final _actionUrlCtrl = TextEditingController();
  File? _imageFile;
  bool _isActive = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _actionUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
        source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _save() async {
    if (_imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a banner image')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final bannerId = const Uuid().v4();
      final imageUrl = await ref
          .read(storageServiceProvider)
          .uploadBannerImage(bannerId: bannerId, file: _imageFile!);

      final banner = BannerModel(
        id: bannerId,
        imageUrl: imageUrl,
        title: _titleCtrl.text.trim().isEmpty ? 'Banner' : _titleCtrl.text.trim(),
        subtitle: _subtitleCtrl.text.trim().isEmpty
            ? null
            : _subtitleCtrl.text.trim(),
        targetUrl: _actionUrlCtrl.text.trim().isEmpty
            ? null
            : _actionUrlCtrl.text.trim(),
        isActive: _isActive,
        sortOrder: 0,
        createdAt: DateTime.now(),
      );

      await ref.read(bannerServiceProvider).createBanner(banner);

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Banner created!'),
          ),
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.adminBanners);
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        if (e.toString().contains('There is nothing to pop')) {
          context.go(RouteNames.adminBanners);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
              context.go(RouteNames.adminBanners);
            }
          },
        ),
        title: const Text('Add Banner'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image picker
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    color: AppColors.grey100,
                    image: _imageFile != null
                        ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                        : null,
                  ),
                  child: _imageFile == null
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined,
                                color: AppColors.grey400, size: 48),
                            SizedBox(height: 8),
                            Text('Tap to add banner image',
                                style: TextStyle(color: AppColors.grey400)),
                            Text('Recommended: 3:1 aspect ratio',
                                style: TextStyle(
                                    color: AppColors.grey300, fontSize: 12)),
                          ],
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              AuthTextField(controller: _titleCtrl, label: 'Title (Optional)',
                  hint: 'Summer Sale', prefixIcon: Icons.title,
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              AuthTextField(controller: _subtitleCtrl, label: 'Subtitle (Optional)',
                  hint: 'Up to 50% off', prefixIcon: Icons.subtitles_outlined,
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              AuthTextField(controller: _actionUrlCtrl, label: 'Action URL (Optional)',
                  hint: '/products or /category/electronics',
                  prefixIcon: Icons.link_outlined,
                  textInputAction: TextInputAction.done),
              const SizedBox(height: 14),
              SwitchListTile(
                title: const Text('Active'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Upload Banner',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
