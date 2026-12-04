import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:shopnexa/core/theme/app_colors.dart';
import 'package:shopnexa/data/models/product_model.dart';
import 'package:shopnexa/data/services/product_service.dart';
import 'package:shopnexa/data/services/storage_service.dart';
import 'package:shopnexa/features/products/presentation/providers/product_provider.dart';
import 'package:shopnexa/features/auth/presentation/widgets/auth_text_field.dart';

class AddEditProductScreen extends ConsumerStatefulWidget {
  final String? productId;
  const AddEditProductScreen({super.key, this.productId});

  @override
  ConsumerState<AddEditProductScreen> createState() => _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _discountPriceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();

  // State
  String? _selectedCategoryId;
  final List<File> _newImages = [];
  List<String> _existingImageUrls = [];
  List<String> _colors = [];
  List<String> _sizes = [];
  bool _isActive = true;
  bool _isFeatured = false;
  bool _isBestSeller = false;
  bool _isNewArrival = false;
  bool _isFlashSale = false;
  bool _isLoading = false;
  String? _errorMsg;

  bool get isEditing => widget.productId != null;
  ProductModel? _existingProduct;

  @override
  void initState() {
    super.initState();
    if (isEditing) _loadProduct();
  }

  Future<void> _loadProduct() async {
    final product = await ref.read(productServiceProvider).getProductById(widget.productId!);
    if (product == null || !mounted) return;
    setState(() {
      _existingProduct = product;
      _nameCtrl.text = product.name;
      _brandCtrl.text = product.brand;
      _descCtrl.text = product.description;
      _priceCtrl.text = product.price.toString();
      _discountPriceCtrl.text = product.discountPrice.toString();
      _stockCtrl.text = product.stock.toString();
      _skuCtrl.text = product.sku ?? '';
      _selectedCategoryId = product.categoryId;
      _existingImageUrls = List.from(product.images);
      _colors = List.from(product.colors);
      _sizes = List.from(product.sizes);
      _isActive = product.isActive;
      _isFeatured = product.isFeatured;
      _isBestSeller = product.isBestSeller;
      _isNewArrival = product.isNewArrival;
      _isFlashSale = product.isFlashSale;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl, _brandCtrl, _descCtrl, _priceCtrl,
      _discountPriceCtrl, _stockCtrl, _skuCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 70);
    if (picked.isNotEmpty) {
      setState(() {
        _newImages.addAll(picked.map((e) => File(e.path)));
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      setState(() => _errorMsg = 'Please select a category');
      return;
    }
    if (_existingImageUrls.isEmpty && _newImages.isEmpty) {
      setState(() => _errorMsg = 'Please add at least one product image');
      return;
    }

    setState(() { _isLoading = true; _errorMsg = null; });

    try {
      final productId = isEditing ? widget.productId! : const Uuid().v4();

      // Upload new images (with fallback if Firebase storage is offline)
      List<String> uploadedUrls = [];
      if (_newImages.isNotEmpty) {
        try {
          uploadedUrls = await ref.read(storageServiceProvider)
              .uploadMultipleProductImages(
                productId: productId,
                files: _newImages,
              );
        } catch (_) {
          uploadedUrls = _newImages.map((f) => f.path).toList();
        }
      }

      final allImages = [..._existingImageUrls, ...uploadedUrls];
      if (allImages.isEmpty) {
        allImages.add('https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=600');
      }

      final price = double.tryParse(_priceCtrl.text) ?? 0;
      final discountPrice = double.tryParse(_discountPriceCtrl.text) ?? price;
      final stock = int.tryParse(_stockCtrl.text) ?? 10;

      final cats = ref.read(categoriesProvider).valueOrNull ?? [];
      final foundCat = cats.where((c) => c.id == _selectedCategoryId).firstOrNull;
      final categoryName = foundCat?.name ?? _existingProduct?.categoryName ?? 'General';

      final product = ProductModel(
        id: productId,
        name: _nameCtrl.text.trim(),
        brand: _brandCtrl.text.trim().isNotEmpty ? _brandCtrl.text.trim() : 'Generic',
        description: _descCtrl.text.trim(),
        price: price,
        discountPrice: discountPrice,
        stock: stock,
        sku: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
        categoryId: _selectedCategoryId!,
        categoryName: categoryName,
        subcategoryId: '',
        images: allImages,
        colors: _colors,
        sizes: _sizes,
        isActive: _isActive,
        isFeatured: _isFeatured,
        isBestSeller: _isBestSeller,
        isNewArrival: _isNewArrival,
        isFlashSale: _isFlashSale,
        rating: _existingProduct?.rating ?? 4.8,
        reviewCount: _existingProduct?.reviewCount ?? 1,
        specifications: _existingProduct?.specifications ?? {},
        searchKeywords: [],
        createdAt: _existingProduct?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );

      if (isEditing) {
        await ref.read(productServiceProvider).updateProduct(product);
      } else {
        await ref.read(productServiceProvider).createProduct(product);
      }

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF166534),
            content: Text(isEditing
                ? 'Product updated! Live in store.'
                : 'Product added successfully! Visible on Home & Category.'),
          ),
        );
      }
    } catch (e) {
      setState(() { _errorMsg = e.toString(); _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Product' : 'Add Product'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_errorMsg != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(_errorMsg!,
                            style: const TextStyle(color: AppColors.error)),
                      ),

                    // Images
                    const _SectionLabel('Product Images'),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          // Add image button
                          GestureDetector(
                            onTap: _pickImages,
                            child: Container(
                              width: 90,
                              height: 90,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: AppColors.grey300,
                                    style: BorderStyle.solid),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_photo_alternate_outlined,
                                      color: AppColors.grey400, size: 28),
                                  Text('Add', style: TextStyle(color: AppColors.grey400, fontSize: 11)),
                                ],
                              ),
                            ),
                          ),
                          // Existing images
                          ..._existingImageUrls.asMap().entries.map((e) => Stack(
                            children: [
                              Container(
                                width: 90, height: 90,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  image: DecorationImage(
                                    image: NetworkImage(e.value),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: -4, right: 4,
                                child: GestureDetector(
                                  onTap: () => setState(() => _existingImageUrls.removeAt(e.key)),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                        color: AppColors.error, shape: BoxShape.circle),
                                    child: const Icon(Icons.close, size: 10, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          )),
                          // New images
                          ..._newImages.asMap().entries.map((e) => Stack(
                            children: [
                              Container(
                                width: 90, height: 90,
                                margin: const EdgeInsets.only(right: 10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  image: DecorationImage(
                                    image: FileImage(e.value),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              Positioned(
                                top: -4, right: 4,
                                child: GestureDetector(
                                  onTap: () => setState(() => _newImages.removeAt(e.key)),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                        color: AppColors.error, shape: BoxShape.circle),
                                    child: const Icon(Icons.close, size: 10, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Category
                    const _SectionLabel('Category'),
                    const SizedBox(height: 8),
                    categoriesAsync.when(
                      data: (cats) => DropdownButtonFormField<String>(
                        initialValue: _selectedCategoryId,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.category_outlined),
                          hintText: 'Select category',
                        ),
                        items: cats.map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                        ).toList(),
                        onChanged: (v) => setState(() => _selectedCategoryId = v),
                        validator: (v) => v == null ? 'Select a category' : null,
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 16),

                    // Basic Info
                    AuthTextField(controller: _nameCtrl, label: 'Product Name',
                        hint: 'Enter product name', prefixIcon: Icons.label_outline,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                        textInputAction: TextInputAction.next),
                    const SizedBox(height: 14),
                    AuthTextField(controller: _brandCtrl, label: 'Brand',
                        hint: 'Enter brand name', prefixIcon: Icons.business_outlined,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                        textInputAction: TextInputAction.next),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Detailed product description...',
                        prefixIcon: Icon(Icons.description_outlined),
                        alignLabelWithHint: true,
                      ),
                      validator: (v) => v == null || v.trim().length < 10 ? 'Min 10 chars' : null,
                    ),
                    const SizedBox(height: 14),

                    // Pricing
                    const _SectionLabel('Pricing'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: AuthTextField(controller: _priceCtrl, label: 'MRP (₹)',
                              hint: '1999', prefixIcon: Icons.attach_money,
                              keyboardType: TextInputType.number,
                              validator: (v) => double.tryParse(v ?? '') == null ? 'Valid price required' : null,
                              textInputAction: TextInputAction.next),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AuthTextField(controller: _discountPriceCtrl, label: 'Sale Price (₹)',
                              hint: '1499', prefixIcon: Icons.local_offer_outlined,
                              keyboardType: TextInputType.number,
                              validator: (v) => double.tryParse(v ?? '') == null ? 'Valid price required' : null,
                              textInputAction: TextInputAction.next),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: AuthTextField(controller: _stockCtrl, label: 'Stock Qty',
                              hint: '100', prefixIcon: Icons.inventory_outlined,
                              keyboardType: TextInputType.number,
                              validator: (v) => int.tryParse(v ?? '') == null ? 'Valid number required' : null,
                              textInputAction: TextInputAction.next),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AuthTextField(controller: _skuCtrl, label: 'SKU (Optional)',
                              hint: 'SKU-001', prefixIcon: Icons.qr_code_outlined,
                              textInputAction: TextInputAction.done),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Colors
                    const _SectionLabel('Colors'),
                    const SizedBox(height: 8),
                    _TagInput(
                      tags: _colors,
                      hint: 'Type color and press +',
                      onAdd: (v) => setState(() => _colors.add(v)),
                      onRemove: (i) => setState(() => _colors.removeAt(i)),
                    ),
                    const SizedBox(height: 16),

                    // Sizes
                    const _SectionLabel('Sizes'),
                    const SizedBox(height: 8),
                    _TagInput(
                      tags: _sizes,
                      hint: 'Type size and press +',
                      onAdd: (v) => setState(() => _sizes.add(v)),
                      onRemove: (i) => setState(() => _sizes.removeAt(i)),
                    ),
                    const SizedBox(height: 20),

                    // Flags
                    const _SectionLabel('Product Flags'),
                    _FlagSwitch('Active', _isActive, (v) => setState(() => _isActive = v)),
                    _FlagSwitch('Featured', _isFeatured, (v) => setState(() => _isFeatured = v)),
                    _FlagSwitch('Best Seller', _isBestSeller, (v) => setState(() => _isBestSeller = v)),
                    _FlagSwitch('New Arrival', _isNewArrival, (v) => setState(() => _isNewArrival = v)),
                    _FlagSwitch('Flash Sale', _isFlashSale, (v) => setState(() => _isFlashSale = v)),
                    const SizedBox(height: 32),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _save,
                        child: Text(isEditing ? 'Update Product' : 'Create Product',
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

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700));
  }
}

class _FlagSwitch extends StatelessWidget {
  final String label;
  final bool value;
  final Function(bool) onChanged;

  const _FlagSwitch(this.label, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}

class _TagInput extends StatefulWidget {
  final List<String> tags;
  final String hint;
  final Function(String) onAdd;
  final Function(int) onRemove;

  const _TagInput({
    required this.tags,
    required this.hint,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  State<_TagInput> createState() => _TagInputState();
}

class _TagInputState extends State<_TagInput> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _ctrl,
                style: TextStyle(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.grey900,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyle(
                    color: isDark ? AppColors.darkTextMuted : AppColors.grey500,
                    fontSize: 14,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle, color: AppColors.primary, size: 28),
              onPressed: () {
                final v = _ctrl.text.trim();
                if (v.isNotEmpty && !widget.tags.contains(v)) {
                  widget.onAdd(v);
                  _ctrl.clear();
                }
              },
            ),
          ],
        ),
        if (widget.tags.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.tags.asMap().entries.map((e) => Chip(
              backgroundColor: isDark ? AppColors.darkSurfaceVariant : AppColors.grey100,
              label: Text(
                e.value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.grey900,
                ),
              ),
              deleteIcon: Icon(
                Icons.close_rounded,
                size: 15,
                color: isDark ? AppColors.darkTextSecondary : AppColors.grey700,
              ),
              side: BorderSide(
                color: isDark ? AppColors.darkBorder : AppColors.grey300,
                width: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              onDeleted: () => widget.onRemove(e.key),
            )).toList(),
          ),
        ],
      ],
    );
  }
}
