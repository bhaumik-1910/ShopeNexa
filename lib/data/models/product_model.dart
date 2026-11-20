import 'package:cloud_firestore/cloud_firestore.dart';

class ProductVariant {
  final String id;
  final String name;
  final double price;
  final int stock;
  final String? sku;

  const ProductVariant({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    this.sku,
  });

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      sku: map['sku'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'stock': stock,
      'sku': sku,
    };
  }
}

class ProductModel {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final String? subcategoryId;
  final String? subcategoryName;
  final String brand;
  final String? sku;
  final double price;
  final double discountPrice;
  final int stock;
  final int minStock;
  final List<String> images;
  final List<String> colors;
  final List<String> sizes;
  final List<ProductVariant> variants;
  final Map<String, dynamic> specifications;
  final String? deliveryInfo;
  final String? sellerInfo;
  final double rating;
  final int reviewCount;
  final bool isFeatured;
  final bool isBestSeller;
  final bool isNewArrival;
  final bool isFlashSale;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> searchKeywords;

  const ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    this.subcategoryId,
    this.subcategoryName,
    required this.brand,
    this.sku,
    required this.price,
    required this.discountPrice,
    required this.stock,
    this.minStock = 10,
    required this.images,
    this.colors = const [],
    this.sizes = const [],
    this.variants = const [],
    this.specifications = const {},
    this.deliveryInfo,
    this.sellerInfo,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.isFeatured = false,
    this.isBestSeller = false,
    this.isNewArrival = false,
    this.isFlashSale = false,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.searchKeywords = const [],
  });

  bool get isInStock => stock > 0;
  bool get inStock => isInStock;
  bool get isLowStock => stock > 0 && stock <= minStock;
  bool get isOutOfStock => stock == 0;
  bool get hasDiscount => discountPrice < price;
  double get discountPercentage => hasDiscount
      ? ((price - discountPrice) / price * 100)
      : 0.0;
  String get displayPrice => hasDiscount ? discountPrice.toString() : price.toString();
  double get effectivePrice => (discountPrice > 0 && discountPrice < price) ? discountPrice : price;
  String get title => name;
  String? get primaryImage => images.isNotEmpty ? images.first : null;

  factory ProductModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ProductModel(
      id: id ?? map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      categoryId: map['categoryId'] ?? '',
      categoryName: map['categoryName'] ?? '',
      subcategoryId: map['subcategoryId'],
      subcategoryName: map['subcategoryName'],
      brand: map['brand'] ?? '',
      sku: map['sku'],
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      discountPrice: (map['discountPrice'] as num?)?.toDouble() ??
          (map['price'] as num?)?.toDouble() ?? 0.0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      minStock: (map['minStock'] as num?)?.toInt() ?? 10,
      images: List<String>.from(map['images'] ?? []),
      colors: List<String>.from(map['colors'] ?? []),
      sizes: List<String>.from(map['sizes'] ?? []),
      variants: (map['variants'] as List<dynamic>?)
              ?.map((v) => ProductVariant.fromMap(v as Map<String, dynamic>))
              .toList() ??
          [],
      specifications: Map<String, dynamic>.from(map['specifications'] ?? {}),
      deliveryInfo: map['deliveryInfo'],
      sellerInfo: map['sellerInfo'],
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (map['reviewCount'] as num?)?.toInt() ?? 0,
      isFeatured: map['isFeatured'] ?? false,
      isBestSeller: map['isBestSeller'] ?? false,
      isNewArrival: map['isNewArrival'] ?? false,
      isFlashSale: map['isFlashSale'] ?? false,
      isActive: map['isActive'] ?? true,
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
      searchKeywords: List<String>.from(map['searchKeywords'] ?? []),
    );
  }

  static DateTime _parseDateTime(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
    if (val is DateTime) return val;
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'subcategoryId': subcategoryId,
      'subcategoryName': subcategoryName,
      'brand': brand,
      'sku': sku,
      'price': price,
      'discountPrice': discountPrice,
      'stock': stock,
      'minStock': minStock,
      'images': images,
      'colors': colors,
      'sizes': sizes,
      'variants': variants.map((v) => v.toMap()).toList(),
      'specifications': specifications,
      'deliveryInfo': deliveryInfo,
      'sellerInfo': sellerInfo,
      'rating': rating,
      'reviewCount': reviewCount,
      'isFeatured': isFeatured,
      'isBestSeller': isBestSeller,
      'isNewArrival': isNewArrival,
      'isFlashSale': isFlashSale,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'searchKeywords': searchKeywords,
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['createdAt'] = createdAt.toIso8601String();
    map['updatedAt'] = updatedAt.toIso8601String();
    return map;
  }

  ProductModel copyWith({
    String? id,
    String? name,
    String? description,
    String? categoryId,
    String? categoryName,
    String? subcategoryId,
    String? subcategoryName,
    String? brand,
    String? sku,
    double? price,
    double? discountPrice,
    int? stock,
    int? minStock,
    List<String>? images,
    List<String>? colors,
    List<String>? sizes,
    List<ProductVariant>? variants,
    Map<String, dynamic>? specifications,
    String? deliveryInfo,
    String? sellerInfo,
    double? rating,
    int? reviewCount,
    bool? isFeatured,
    bool? isBestSeller,
    bool? isNewArrival,
    bool? isFlashSale,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? searchKeywords,
  }) {
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      subcategoryName: subcategoryName ?? this.subcategoryName,
      brand: brand ?? this.brand,
      sku: sku ?? this.sku,
      price: price ?? this.price,
      discountPrice: discountPrice ?? this.discountPrice,
      stock: stock ?? this.stock,
      minStock: minStock ?? this.minStock,
      images: images ?? this.images,
      colors: colors ?? this.colors,
      sizes: sizes ?? this.sizes,
      variants: variants ?? this.variants,
      specifications: specifications ?? this.specifications,
      deliveryInfo: deliveryInfo ?? this.deliveryInfo,
      sellerInfo: sellerInfo ?? this.sellerInfo,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isFeatured: isFeatured ?? this.isFeatured,
      isBestSeller: isBestSeller ?? this.isBestSeller,
      isNewArrival: isNewArrival ?? this.isNewArrival,
      isFlashSale: isFlashSale ?? this.isFlashSale,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      searchKeywords: searchKeywords ?? this.searchKeywords,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ProductModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
