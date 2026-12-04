import 'package:cloud_firestore/cloud_firestore.dart';

class WishlistItemModel {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final double discountPrice;
  final bool isInStock;
  final DateTime addedAt;

  const WishlistItemModel({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.discountPrice,
    required this.isInStock,
    required this.addedAt,
  });

  factory WishlistItemModel.fromMap(Map<String, dynamic> map, {String? id}) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is int) return DateTime.fromMillisecondsSinceEpoch(val);
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return WishlistItemModel(
      productId: id ?? (map['productId'] as String? ?? ''),
      productName: map['productName'] as String? ?? '',
      productImage: map['productImage'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      discountPrice: (map['discountPrice'] as num?)?.toDouble() ?? 0.0,
      isInStock: map['isInStock'] as bool? ?? true,
      addedAt: parseDate(map['addedAt']),
    );
  }

  factory WishlistItemModel.fromJson(Map<String, dynamic> json) {
    return WishlistItemModel.fromMap(json, id: json['productId'] as String?);
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'discountPrice': discountPrice,
      'isInStock': isInStock,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'discountPrice': discountPrice,
      'isInStock': isInStock,
      'addedAt': addedAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is WishlistItemModel && productId == other.productId;

  @override
  int get hashCode => productId.hashCode;
}
