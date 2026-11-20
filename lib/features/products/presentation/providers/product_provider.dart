import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/services/product_service.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/banner_model.dart';
import '../../../../core/errors/app_exception.dart';

// Categories stream
final categoriesProvider = StreamProvider<List<CategoryModel>>((ref) {
  return ref.read(categoryServiceProvider).streamActiveCategories();
});

// Banners stream
final bannersProvider = StreamProvider<List<BannerModel>>((ref) {
  return ref.read(bannerServiceProvider).streamActiveBanners();
});

// Featured products
final featuredProductsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.read(productServiceProvider).streamProducts(isFeatured: true, limit: 10);
});

// Best sellers
final bestSellersProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.read(productServiceProvider).streamProducts(isBestSeller: true, limit: 10);
});

// New arrivals
final newArrivalsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.read(productServiceProvider).streamProducts(isNewArrival: true, limit: 10);
});

// Flash sale
final flashSaleProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.read(productServiceProvider).streamProducts(isFlashSale: true, limit: 20);
});

// All products stream
final allProductsProvider = StreamProvider<List<ProductModel>>((ref) {
  return ref.read(productServiceProvider).streamProducts(limit: 100);
});

// Single product stream (real-time)
final productStreamProvider = StreamProvider.family<ProductModel?, String>((ref, productId) {
  return ref.read(productServiceProvider).streamProduct(productId);
});

// Subcategories for category
final subcategoriesProvider = StreamProvider.family<List<SubcategoryModel>, String>((ref, categoryId) {
  return ref.read(categoryServiceProvider).streamSubcategories(categoryId);
});

// Product search results
final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  if (query.length < 2) return [];
  return ref.read(productServiceProvider).searchProducts(query);
});

// Product filter state
final productFilterProvider = StateProvider<ProductFilter>((ref) => const ProductFilter());

// Paginated products for listing
class ProductsNotifier extends StateNotifier<AsyncValue<List<ProductModel>>> {
  final ProductService _productService;
  bool _hasMore = true;
  bool _isFetching = false;
  List<ProductModel> _products = [];
  dynamic _lastDoc;
  ProductFilter? _filter;

  ProductsNotifier(this._productService) : super(const AsyncValue.loading());

  bool get hasMore => _hasMore;

  Future<void> loadProducts({ProductFilter? filter}) async {
    if (_isFetching) return;
    _isFetching = true;
    _filter = filter;
    _products = [];
    _lastDoc = null;
    _hasMore = true;
    state = const AsyncValue.loading();

    try {
      final products = await _productService.getProducts(filter: filter);
      _products = products;
      _hasMore = products.length >= 20;
      state = AsyncValue.data(List.from(_products));
    } catch (e) {
      state = AsyncValue.error(AppException.fromException(e), StackTrace.current);
    } finally {
      _isFetching = false;
    }
  }

  Future<void> loadMore() async {
    if (!_hasMore || _isFetching) return;
    _isFetching = true;

    try {
      final more = await _productService.getProducts(
        lastDocument: _lastDoc,
        filter: _filter,
      );
      if (more.isEmpty) {
        _hasMore = false;
      } else {
        _products.addAll(more);
        state = AsyncValue.data(List.from(_products));
        _hasMore = more.length >= 20;
      }
    } catch (e) {
      // Don't change state on load more error
    } finally {
      _isFetching = false;
    }
  }
}

final productsNotifierProvider =
    StateNotifierProvider<ProductsNotifier, AsyncValue<List<ProductModel>>>((ref) {
  return ProductsNotifier(ref.read(productServiceProvider));
});

// Category-specific products
final categoryProductsProvider = StreamProvider.family<List<ProductModel>, String>(
    (ref, categoryId) {
  return ref.read(productServiceProvider).streamProducts(
        categoryId: categoryId,
        limit: 30,
      );
});
