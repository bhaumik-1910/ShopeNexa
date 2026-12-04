import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/firestore_write.dart';
import '../../data/models/product_model.dart';
import '../mock/sample_ecommerce_data.dart';

final productServiceProvider = Provider<ProductService>((ref) {
  final service = ProductService(firestore: FirebaseFirestore.instance);
  ref.onDispose(service.dispose);
  return service;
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
  final StreamController<void> _changesController =
      StreamController<void>.broadcast();

  /// Firestore is the single source of truth. Admin edits go straight to it;
  /// Firestore's own offline persistence + latency compensation make the UI
  /// update immediately, so there is no separate local override layer.
  final Map<String, ProductModel> _firestoreProducts = {};
  StreamSubscription? _firestoreSubscription;

  ProductService({required FirebaseFirestore firestore})
      : _firestore = firestore {
    _listenToFirestore();
  }

  CollectionReference get _productsRef =>
      _firestore.collection(AppConstants.productsCollection);

  void _listenToFirestore() => _subscribe(_productsRef);

  // Admins may read every product. Customers may only read active ones, and
  // the security rules reject an unfiltered query for them, so on a
  // permission error we re-subscribe with the `isActive == true` filter.
  void _subscribe(Query query, {bool isFallback = false}) {
    _firestoreSubscription?.cancel();
    _firestoreSubscription = query.snapshots().listen(
      (snapshot) {
        _firestoreProducts.clear();
        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>?;
          if (data != null) {
            _firestoreProducts[doc.id] = ProductModel.fromMap(data, id: doc.id);
          }
        }
        _notifyChanges();
      },
      onError: (Object error) {
        if (!isFallback) {
          _subscribe(_productsRef.where('isActive', isEqualTo: true),
              isFallback: true);
        }
      },
    );
  }

  void _notifyChanges() {
    if (!_changesController.isClosed) {
      _changesController.add(null);
    }
  }

  /// Expose all combined active products
  List<ProductModel> getAllProducts() => _getAllCombinedProducts();

  /// Live Firestore catalog. The bundled sample catalog is only used in debug
  /// builds while the database is empty, so release users never see fake
  /// products that cannot be bought.
  List<ProductModel> _getAllCombinedProducts() {
    final Map<String, ProductModel> allMap = {};
    if (kDebugMode && _firestoreProducts.isEmpty) {
      for (final p in SampleEcommerceData.sampleProducts) {
        allMap[p.id] = p;
      }
    }
    allMap.addAll(_firestoreProducts);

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

  // Create product (Admin)
  Future<String> createProduct(ProductModel product) async {
    final productId = (product.id.isNotEmpty && product.id != 'new')
        ? product.id
        : const Uuid().v4();

    final newProduct = product.copyWith(
      id: productId,
      searchKeywords: _generateSearchKeywords(product.name, product.brand),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await persistWrite(() => _productsRef.doc(productId).set(newProduct.toMap()));
    return productId;
  }

  // Update product (Admin). Rating/review counters and the creation date are
  // owned by the review flow / creation, so they are not overwritten here
  // with possibly stale cached values.
  Future<void> updateProduct(ProductModel product) async {
    final updated = product.copyWith(
      searchKeywords: _generateSearchKeywords(product.name, product.brand),
      updatedAt: DateTime.now(),
    );
    final data = updated.toMap()
      ..remove('rating')
      ..remove('reviewCount')
      ..remove('createdAt');
    await persistWrite(() => _productsRef.doc(product.id).update(data));
  }

  // Delete product (Admin)
  Future<void> deleteProduct(String productId) async {
    await persistWrite(() => _productsRef.doc(productId).delete());
  }

  // Writes ONLY the stock field so a concurrent order can't be overwritten
  // by a stale copy of the whole product.
  Future<void> updateStock(String productId, int newStock) async {
    await persistWrite(() => _productsRef.doc(productId).update({
          'stock': newStock < 0 ? 0 : newStock,
          'updatedAt': Timestamp.now(),
        }));
  }

  // Toggle product flag (single-field write for the same reason)
  Future<void> toggleProductFlag(String productId, String flag, bool value) async {
    const allowed = {
      'isActive', 'isFeatured', 'isBestSeller', 'isNewArrival', 'isFlashSale',
    };
    if (!allowed.contains(flag)) return;
    await persistWrite(() => _productsRef.doc(productId).update({
          flag: value,
          'updatedAt': Timestamp.now(),
        }));
  }

  // Set the aggregate rating (Admin, used when reviews are approved/removed)
  Future<void> updateProductRating(String productId, double newRating, int newCount) async {
    await persistWrite(() => _productsRef.doc(productId).update({
          'rating': newRating,
          'reviewCount': newCount,
        }));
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
