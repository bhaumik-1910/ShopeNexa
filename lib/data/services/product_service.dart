import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/local_storage_service.dart';
import '../../data/models/product_model.dart';
import '../mock/sample_ecommerce_data.dart';

final productServiceProvider = Provider<ProductService>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return ProductService(
    firestore: FirebaseFirestore.instance,
    storage: storage,
  );
});

class ProductFilter {
  final String? categoryId;
  final String? subcategoryId;
  final String? brand;
  final double? minPrice;
  final double? maxPrice;
  final double? minRating;
  final bool? inStockOnly;
  final bool? hasDiscount;
  final String sortBy; // 'price_asc', 'price_desc', 'newest', 'popular', 'rating'

  const ProductFilter({
    this.categoryId,
    this.subcategoryId,
    this.brand,
    this.minPrice,
    this.maxPrice,
    this.minRating,
    this.inStockOnly,
    this.hasDiscount,
    this.sortBy = 'newest',
  });

  ProductFilter copyWith({
    String? categoryId,
    String? subcategoryId,
    String? brand,
    double? minPrice,
    double? maxPrice,
    double? minRating,
    bool? inStockOnly,
    bool? hasDiscount,
    String? sortBy,
  }) {
    return ProductFilter(
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      brand: brand ?? this.brand,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minRating: minRating ?? this.minRating,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      hasDiscount: hasDiscount ?? this.hasDiscount,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

class ProductService {
  final FirebaseFirestore _firestore;
  final LocalStorageService _storage;
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  final List<ProductModel> _customProducts = [];
  final Map<String, ProductModel> _firestoreProducts = {};
  final Map<String, ProductModel> _updatedProducts = {};
  final Set<String> _deletedProductIds = {};
  StreamSubscription? _firestoreSubscription;

  ProductService({
    required FirebaseFirestore firestore,
    required LocalStorageService storage,
  })  : _firestore = firestore,
        _storage = storage {
    _loadFromStorage();
    _listenToFirestore();
  }

  CollectionReference get _productsRef =>
      _firestore.collection(AppConstants.productsCollection);

  void _listenToFirestore() {
    try {
      _firestoreSubscription?.cancel();
      _firestoreSubscription = _productsRef.snapshots().listen(
        (snapshot) {
          if (snapshot.docs.isNotEmpty) {
            _firestoreProducts.clear();
            for (final doc in snapshot.docs) {
              final data = doc.data() as Map<String, dynamic>?;
              if (data != null) {
                _firestoreProducts[doc.id] =
                    ProductModel.fromMap(data, id: doc.id);
              }
            }
            _notifyChanges();
          }
        },
        onError: (_) {},
      );
    } catch (_) {}
  }

  void _loadFromStorage() {
    try {
      final rawCustom = _storage.getString('local_custom_products');
      if (rawCustom != null && rawCustom.isNotEmpty) {
        final List decoded = jsonDecode(rawCustom);
        _customProducts.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            _customProducts.add(ProductModel.fromMap(item, id: item['id'] as String?));
          }
        }
      }

      final rawUpdated = _storage.getString('local_updated_products');
      if (rawUpdated != null && rawUpdated.isNotEmpty) {
        final Map<String, dynamic> decoded = jsonDecode(rawUpdated);
        _updatedProducts.clear();
        decoded.forEach((key, value) {
          if (value is Map<String, dynamic>) {
            _updatedProducts[key] = ProductModel.fromMap(value, id: key);
          }
        });
      }

      final deletedList = _storage.getString('local_deleted_product_ids');
      if (deletedList != null && deletedList.isNotEmpty) {
        final List decoded = jsonDecode(deletedList);
        _deletedProductIds.clear();
        _deletedProductIds.addAll(decoded.map((e) => e.toString()));
      }
    } catch (_) {}
  }

  void _saveToStorage() {
    try {
      final customJson = jsonEncode(_customProducts.map((p) => p.toJson()).toList());
      _storage.setString('local_custom_products', customJson);

      final updatedMap = <String, dynamic>{};
      _updatedProducts.forEach((k, v) => updatedMap[k] = v.toJson());
      _storage.setString('local_updated_products', jsonEncode(updatedMap));

      final deletedJson = jsonEncode(_deletedProductIds.toList());
      _storage.setString('local_deleted_product_ids', deletedJson);
    } catch (_) {}
  }

  void _notifyChanges() {
    if (!_changesController.isClosed) {
      _changesController.add(null);
    }
  }

  /// Expose all combined active products
  List<ProductModel> getAllProducts() => _getAllCombinedProducts();

  /// Combine sample catalog + Firestore live database + custom admin products
  List<ProductModel> _getAllCombinedProducts() {
    final Map<String, ProductModel> allMap = {};

    // 1. Base sample catalog (offline fallback)
    for (final p in SampleEcommerceData.sampleProducts) {
      if (!_deletedProductIds.contains(p.id)) {
        allMap[p.id] = _updatedProducts[p.id] ?? p;
      }
    }

    // 2. Cloud Firestore live products (real-time cloud database)
    for (final entry in _firestoreProducts.entries) {
      if (!_deletedProductIds.contains(entry.key)) {
        allMap[entry.key] = _updatedProducts[entry.key] ?? entry.value;
      }
    }

    // 3. Custom admin-added products (optimistic local additions)
    for (final p in _customProducts) {
      if (!_deletedProductIds.contains(p.id)) {
        allMap[p.id] = _updatedProducts[p.id] ?? p;
      }
    }

    final list = allMap.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<ProductModel> _filterProducts(
    List<ProductModel> source, {
    String? categoryId,
    bool? isFeatured,
    bool? isBestSeller,
    bool? isNewArrival,
    bool? isFlashSale,
    int limit = 100,
    ProductFilter? filter,
  }) {
    var list = List<ProductModel>.from(source).where((p) => p.isActive).toList();

    if (categoryId != null) {
      list = list.where((p) => p.categoryId == categoryId).toList();
    }
    if (isFeatured == true) {
      list = list.where((p) => p.isFeatured).toList();
    }
    if (isBestSeller == true) {
      list = list.where((p) => p.isBestSeller).toList();
    }
    if (isNewArrival == true) {
      list = list.where((p) => p.isNewArrival).toList();
    }
    if (isFlashSale == true) {
      list = list.where((p) => p.isFlashSale).toList();
    }

    if (filter != null) {
      if (filter.categoryId != null) {
        list = list.where((p) => p.categoryId == filter.categoryId).toList();
      }
      if (filter.subcategoryId != null) {
        list = list.where((p) => p.subcategoryId == filter.subcategoryId).toList();
      }
      if (filter.brand != null) {
        list = list.where((p) => p.brand.toLowerCase() == filter.brand!.toLowerCase()).toList();
      }
      if (filter.minRating != null) {
        list = list.where((p) => p.rating >= filter.minRating!).toList();
      }
      if (filter.minPrice != null) {
        list = list.where((p) => p.effectivePrice >= filter.minPrice!).toList();
      }
      if (filter.maxPrice != null) {
        list = list.where((p) => p.effectivePrice <= filter.maxPrice!).toList();
      }
      if (filter.inStockOnly == true) {
        list = list.where((p) => p.inStock).toList();
      }
      if (filter.hasDiscount == true) {
        list = list.where((p) => p.hasDiscount).toList();
      }

      switch (filter.sortBy) {
        case 'price_asc':
          list.sort((a, b) => a.effectivePrice.compareTo(b.effectivePrice));
          break;
        case 'price_desc':
          list.sort((a, b) => b.effectivePrice.compareTo(a.effectivePrice));
          break;
        case 'popular':
          list.sort((a, b) => b.reviewCount.compareTo(a.reviewCount));
          break;
        case 'rating':
          list.sort((a, b) => b.rating.compareTo(a.rating));
          break;
        case 'newest':
        default:
          list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    } else {
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return list.take(limit).toList();
  }

  // Get products (paginated/filtered)
  Future<List<ProductModel>> getProducts({
    DocumentSnapshot? lastDocument,
    int limit = 50,
    ProductFilter? filter,
  }) async {
    return _filterProducts(
      _getAllCombinedProducts(),
      categoryId: filter?.categoryId,
      limit: limit,
      filter: filter,
    );
  }

  // Stream products real-time (reactive to admin additions/edits)
  Stream<List<ProductModel>> streamProducts({
    String? categoryId,
    bool? isFeatured,
    bool? isBestSeller,
    bool? isNewArrival,
    bool? isFlashSale,
    int limit = 50,
  }) async* {
    yield _filterProducts(
      _getAllCombinedProducts(),
      categoryId: categoryId,
      isFeatured: isFeatured,
      isBestSeller: isBestSeller,
      isNewArrival: isNewArrival,
      isFlashSale: isFlashSale,
      limit: limit,
    );

    await for (final _ in _changesController.stream) {
      yield _filterProducts(
        _getAllCombinedProducts(),
        categoryId: categoryId,
        isFeatured: isFeatured,
        isBestSeller: isBestSeller,
        isNewArrival: isNewArrival,
        isFlashSale: isFlashSale,
        limit: limit,
      );
    }
  }

  // Get product by ID
  Future<ProductModel?> getProductById(String productId) async {
    final all = _getAllCombinedProducts();
    final found = all.where((p) => p.id == productId).firstOrNull;
    if (found != null) return found;

    try {
      final doc = await _productsRef.doc(productId).get();
      if (doc.exists && doc.data() != null) {
        return ProductModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      }
    } catch (_) {}
    return null;
  }

  // Stream single product
  Stream<ProductModel?> streamProduct(String productId) async* {
    yield await getProductById(productId);
    await for (final _ in _changesController.stream) {
      yield await getProductById(productId);
    }
  }

  // Search products
  Future<List<ProductModel>> searchProducts(String query) async {
    final searchTerm = query.toLowerCase().trim();
    if (searchTerm.isEmpty) return [];

    final list = _getAllCombinedProducts().where((p) => p.isActive);
    return list.where((p) =>
        p.name.toLowerCase().contains(searchTerm) ||
        p.brand.toLowerCase().contains(searchTerm) ||
        p.categoryName.toLowerCase().contains(searchTerm) ||
        p.description.toLowerCase().contains(searchTerm) ||
        p.searchKeywords.any((k) => k.toLowerCase().contains(searchTerm))).toList();
  }

  // Create product (Admin) - dynamic, local-first, synced with Firestore
  Future<String> createProduct(ProductModel product) async {
    final productId = (product.id.isNotEmpty && product.id != 'new')
        ? product.id
        : const Uuid().v4();

    final searchKeywords = _generateSearchKeywords(product.name, product.brand);
    final newProduct = product.copyWith(
      id: productId,
      searchKeywords: searchKeywords,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _customProducts.removeWhere((p) => p.id == productId);
    _customProducts.insert(0, newProduct);
    _deletedProductIds.remove(productId);
    _saveToStorage();
    _notifyChanges();

    // Background push to Firestore (safely catch permission/offline)
    try {
      await _productsRef.doc(productId).set(newProduct.toMap());
    } catch (_) {}

    return productId;
  }

  // Update product (Admin)
  Future<void> updateProduct(ProductModel product) async {
    final searchKeywords = _generateSearchKeywords(product.name, product.brand);
    final updatedProduct = product.copyWith(
      searchKeywords: searchKeywords,
      updatedAt: DateTime.now(),
    );

    final idx = _customProducts.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _customProducts[idx] = updatedProduct;
    } else {
      _updatedProducts[product.id] = updatedProduct;
    }

    _saveToStorage();
    _notifyChanges();

    try {
      await _productsRef.doc(product.id).update(updatedProduct.toMap());
    } catch (_) {}
  }

  // Delete product (Admin)
  Future<void> deleteProduct(String productId) async {
    _customProducts.removeWhere((p) => p.id == productId);
    _updatedProducts.remove(productId);
    _deletedProductIds.add(productId);

    _saveToStorage();
    _notifyChanges();

    try {
      await _productsRef.doc(productId).delete();
    } catch (_) {}
  }

  // Update stock
  Future<void> updateStock(String productId, int newStock) async {
    final all = _getAllCombinedProducts();
    final p = all.where((item) => item.id == productId).firstOrNull;
    if (p != null) {
      await updateProduct(p.copyWith(stock: newStock));
    }
  }

  // Decrement stock
  Future<void> decrementStock(String productId, int quantity) async {
    final all = _getAllCombinedProducts();
    final p = all.where((item) => item.id == productId).firstOrNull;
    if (p != null) {
      final updatedStock = (p.stock - quantity).clamp(0, 999999);
      await updateProduct(p.copyWith(stock: updatedStock));
    }
  }

  // Toggle product flag
  Future<void> toggleProductFlag(String productId, String flag, bool value) async {
    final all = _getAllCombinedProducts();
    final p = all.where((item) => item.id == productId).firstOrNull;
    if (p != null) {
      ProductModel updated = p;
      if (flag == 'isActive') updated = p.copyWith(isActive: value);
      if (flag == 'isFeatured') updated = p.copyWith(isFeatured: value);
      if (flag == 'isBestSeller') updated = p.copyWith(isBestSeller: value);
      if (flag == 'isNewArrival') updated = p.copyWith(isNewArrival: value);
      if (flag == 'isFlashSale') updated = p.copyWith(isFlashSale: value);
      await updateProduct(updated);
    }
  }

  // Update product rating
  Future<void> updateProductRating(String productId, double newRating, int newCount) async {
    final all = _getAllCombinedProducts();
    final p = all.where((item) => item.id == productId).firstOrNull;
    if (p != null) {
      await updateProduct(p.copyWith(rating: newRating, reviewCount: newCount));
    }
  }

  // Stream all products for admin screen
  Stream<List<ProductModel>> streamAllProductsForAdmin() async* {
    yield _getAllCombinedProducts();
    await for (final _ in _changesController.stream) {
      yield _getAllCombinedProducts();
    }
  }

  // Get all products for admin
  Future<List<ProductModel>> getAllProductsForAdmin({
    DocumentSnapshot? lastDocument,
    int limit = 100,
    String? searchQuery,
  }) async {
    var list = _getAllCombinedProducts();
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = searchQuery.toLowerCase().trim();
      list = list.where((p) =>
          p.name.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.categoryName.toLowerCase().contains(q)).toList();
    }
    return list.take(limit).toList();
  }

  // Low stock products
  Future<List<ProductModel>> getLowStockProducts() async {
    return _getAllCombinedProducts()
        .where((p) => p.isActive && p.stock <= AppConstants.lowStockThreshold)
        .toList();
  }

  List<String> _generateSearchKeywords(String title, String brand) {
    final keywords = <String>{};
    final full = '$title $brand'.toLowerCase();
    for (int i = 1; i <= full.length; i++) {
      keywords.add(full.substring(0, i));
    }
    final words = full.split(' ');
    for (final word in words) {
      for (int i = 1; i <= word.length; i++) {
        keywords.add(word.substring(0, i));
      }
    }
    return keywords.toList();
  }

  void dispose() {
    _firestoreSubscription?.cancel();
    _changesController.close();
  }
}
