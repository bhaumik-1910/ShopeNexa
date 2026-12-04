import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/core/errors/app_exception.dart';
import 'package:shopnexa/data/models/category_model.dart';
import 'package:shopnexa/data/services/firestore_services.dart';
import 'package:shopnexa/data/services/storage_service.dart';
import 'package:shopnexa/core/routes/route_names.dart';
import 'package:shopnexa/features/auth/presentation/widgets/auth_text_field.dart';

class AddEditCategoryScreen extends ConsumerStatefulWidget {
  final String? categoryId;
  const AddEditCategoryScreen({super.key, this.categoryId});

  @override
  ConsumerState<AddEditCategoryScreen> createState() => _AddEditCategoryScreenState();
}

class _AddEditCategoryScreenState extends ConsumerState<AddEditCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  File? _imageFile;
  String? _existingImageUrl;
  bool _isActive = true;
  bool _isFeatured = false;
  bool _isLoading = false;
  String? _error;

  bool get isEditing => widget.categoryId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) _loadCategory();
  }

  Future<void> _loadCategory() async {
    try {
      final cat = await ref.read(categoryServiceProvider).getCategoryById(widget.categoryId!);
      if (cat == null || !mounted) return;
      setState(() {
        _nameCtrl.text = cat.name;
        _descCtrl.text = cat.description;
        _existingImageUrl = cat.image;
        _isActive = cat.isActive;
        _isFeatured = cat.isFeatured;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _isLoading = true; _error = null; });

    try {
      final categoryId = isEditing ? widget.categoryId! : const Uuid().v4();
      String? imageUrl = _existingImageUrl;

      if (_imageFile != null) {
        imageUrl = await ref.read(storageServiceProvider)
            .uploadCategoryImage(categoryId: categoryId, file: _imageFile!);
      }

      final category = CategoryModel(
        id: categoryId,
        name: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        image: imageUrl,
        isActive: _isActive,
        isFeatured: _isFeatured,
        sortOrder: 0,
        productCount: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (isEditing) {
        await ref.read(categoryServiceProvider).updateCategory(category);
      } else {
        await ref.read(categoryServiceProvider).createCategory(category);
      }

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text(isEditing ? 'Category updated!' : 'Category created!'),
          ),
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else if (context.canPop()) {
          context.pop();
        } else {
          context.go(RouteNames.adminCategories);
        }
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() { _error = e.message; _isLoading = false; });
      }
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('There is nothing to pop')) {
          context.go(RouteNames.adminCategories);
        } else {
          setState(() { _error = e.toString(); _isLoading = false; });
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
              context.go(RouteNames.adminCategories);
            }
          },
        ),
        title: Text(isEditing ? 'Edit Category' : 'Add Category'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(10)),
                  child: Text(_error!, style: const TextStyle(color: AppColors.error)),
                ),

              // Image picker
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 160,
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: AppColors.grey100,
                      image: _imageFile != null
                          ? DecorationImage(image: FileImage(_imageFile!), fit: BoxFit.cover)
                          : (_existingImageUrl != null
                              ? DecorationImage(image: NetworkImage(_existingImageUrl!), fit: BoxFit.cover)
                              : null),
                    ),
                    child: (_imageFile == null && _existingImageUrl == null)
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined, color: AppColors.grey400, size: 36),
                              Text('Add Image', style: TextStyle(color: AppColors.grey400, fontSize: 13)),
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              AuthTextField(controller: _nameCtrl, label: 'Category Name',
                  hint: 'Electronics', prefixIcon: Icons.category_outlined,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  textInputAction: TextInputAction.next),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Active'),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile(
                title: const Text('Featured on Home'),
                value: _isFeatured,
                onChanged: (v) => setState(() => _isFeatured = v),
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
                      : Text(isEditing ? 'Update Category' : 'Create Category',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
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
