import 'package:cloud_firestore/cloud_firestore.dart';
export 'wishlist_item_model.dart';
export 'notification_model.dart';

class ReviewModel {
  final String id;
  final String productId;
  final String userId;
  final String userName;
  final String? userImage;
  final String orderId;
  final double rating;
  final String review;
  final List<String> images;
  final bool isApproved;
  final bool isHidden;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const ReviewModel({
    required this.id,
    required this.productId,
    required this.userId,
    required this.userName,
    this.userImage,
    required this.orderId,
    required this.rating,
    required this.review,
    this.images = const [],
    this.isApproved = false,
    this.isHidden = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ReviewModel(
      id: id ?? map['id'] ?? '',
      productId: map['productId'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      userImage: map['userImage'],
      orderId: map['orderId'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      review: map['review'] ?? '',
      images: List<String>.from(map['images'] ?? []),
      isApproved: map['isApproved'] ?? false,
      isHidden: map['isHidden'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'userId': userId,
      'userName': userName,
      'userImage': userImage,
      'orderId': orderId,
      'rating': rating,
      'review': review,
      'images': images,
      'isApproved': isApproved,
      'isHidden': isHidden,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  ReviewModel copyWith({
    String? id,
    String? productId,
    String? userId,
    String? userName,
    String? userImage,
    String? orderId,
    double? rating,
    String? review,
    List<String>? images,
    bool? isApproved,
    bool? isHidden,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReviewModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userImage: userImage ?? this.userImage,
      orderId: orderId ?? this.orderId,
      rating: rating ?? this.rating,
      review: review ?? this.review,
      images: images ?? this.images,
      isApproved: isApproved ?? this.isApproved,
      isHidden: isHidden ?? this.isHidden,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ReviewModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
