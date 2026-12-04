import 'package:cloud_firestore/cloud_firestore.dart';
import 'address_model.dart';

class OrderItemModel {
  final String productId;
  final String productName;
  final String productImage;
  final double price;
  final double originalPrice;
  final int quantity;
  final String? selectedSize;
  final String? selectedColor;
  final String? variantId;
  final String categoryId;
  final bool isReviewed;

  const OrderItemModel({
    required this.productId,
    required this.productName,
    required this.productImage,
    required this.price,
    required this.originalPrice,
    required this.quantity,
    this.selectedSize,
    this.selectedColor,
    this.variantId,
    required this.categoryId,
    this.isReviewed = false,
  });

  double get subtotal => price * quantity;

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productImage: map['productImage'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      originalPrice: (map['originalPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      selectedSize: map['selectedSize'],
      selectedColor: map['selectedColor'],
      variantId: map['variantId'],
      categoryId: map['categoryId'] ?? '',
      isReviewed: map['isReviewed'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'productImage': productImage,
      'price': price,
      'originalPrice': originalPrice,
      'quantity': quantity,
      'selectedSize': selectedSize,
      'selectedColor': selectedColor,
      'variantId': variantId,
      'categoryId': categoryId,
      'isReviewed': isReviewed,
    };
  }

  Map<String, dynamic> toJson() => toMap();
  factory OrderItemModel.fromJson(Map<String, dynamic> json) =>
      OrderItemModel.fromMap(json);

  OrderItemModel copyWith({
    String? productId,
    String? productName,
    String? productImage,
    double? price,
    double? originalPrice,
    int? quantity,
    String? selectedSize,
    String? selectedColor,
    String? variantId,
    String? categoryId,
    bool? isReviewed,
  }) {
    return OrderItemModel(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      productImage: productImage ?? this.productImage,
      price: price ?? this.price,
      originalPrice: originalPrice ?? this.originalPrice,
      quantity: quantity ?? this.quantity,
      selectedSize: selectedSize ?? this.selectedSize,
      selectedColor: selectedColor ?? this.selectedColor,
      variantId: variantId ?? this.variantId,
      categoryId: categoryId ?? this.categoryId,
      isReviewed: isReviewed ?? this.isReviewed,
    );
  }
}

class OrderModel {
  final String id;
  final String userId;
  final String userEmail;
  final String userName;
  final List<OrderItemModel> items;
  final AddressModel shippingAddress;
  final double subtotal;
  final double discount;
  final double couponDiscount;
  final String? couponCode;
  final double tax;
  final double deliveryCharge;
  final double totalAmount;
  final String paymentMethod;
  final String paymentStatus;
  final String? paymentId;
  final String? transactionId;
  final String orderStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? cancellationReason;
  final String? returnReason;
  final DateTime? estimatedDelivery;
  final String? trackingNumber;
  final String? courierName;
  final List<OrderStatusHistory> statusHistory;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.userName,
    required this.items,
    required this.shippingAddress,
    required this.subtotal,
    this.discount = 0,
    this.couponDiscount = 0,
    this.couponCode,
    required this.tax,
    required this.deliveryCharge,
    required this.totalAmount,
    required this.paymentMethod,
    this.paymentStatus = 'pending',
    this.paymentId,
    this.transactionId,
    this.orderStatus = 'pending',
    required this.createdAt,
    required this.updatedAt,
    this.cancellationReason,
    this.returnReason,
    this.estimatedDelivery,
    this.trackingNumber,
    this.courierName,
    this.statusHistory = const [],
  });

  int get itemCount => items.fold(0, (total, item) => total + item.quantity);
  bool get isCancellable => ['pending', 'confirmed'].contains(orderStatus);
  bool get isReturnable => orderStatus == 'delivered';
  bool get isDelivered => orderStatus == 'delivered';

  static DateTime _parseDate(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return OrderModel(
      id: id ?? map['id'] ?? '',
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? '',
      userName: map['userName'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((i) => OrderItemModel.fromMap(i as Map<String, dynamic>))
              .toList() ??
          [],
      shippingAddress: AddressModel.fromMap(
          map['shippingAddress'] as Map<String, dynamic>? ?? {}),
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      couponDiscount: (map['couponDiscount'] as num?)?.toDouble() ?? 0.0,
      couponCode: map['couponCode'],
      tax: (map['tax'] as num?)?.toDouble() ?? 0.0,
      deliveryCharge: (map['deliveryCharge'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['paymentMethod'] ?? 'cod',
      paymentStatus: map['paymentStatus'] ?? 'pending',
      paymentId: map['paymentId'],
      transactionId: map['transactionId'],
      orderStatus: map['orderStatus'] ?? 'pending',
      createdAt: _parseDate(map['createdAt']),
      updatedAt: _parseDate(map['updatedAt']),
      cancellationReason: map['cancellationReason'],
      returnReason: map['returnReason'],
      estimatedDelivery: map['estimatedDelivery'] != null
          ? _parseDate(map['estimatedDelivery'])
          : null,
      trackingNumber: map['trackingNumber'],
      courierName: map['courierName'],
      statusHistory: (map['statusHistory'] as List<dynamic>?)
              ?.map((h) => OrderStatusHistory.fromMap(h as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'items': items.map((i) => i.toMap()).toList(),
      'shippingAddress': shippingAddress.toMap(),
      'subtotal': subtotal,
      'discount': discount,
      'couponDiscount': couponDiscount,
      'couponCode': couponCode,
      'tax': tax,
      'deliveryCharge': deliveryCharge,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'paymentId': paymentId,
      'transactionId': transactionId,
      'orderStatus': orderStatus,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'cancellationReason': cancellationReason,
      'returnReason': returnReason,
      'estimatedDelivery': estimatedDelivery != null
          ? Timestamp.fromDate(estimatedDelivery!)
          : null,
      'trackingNumber': trackingNumber,
      'courierName': courierName,
      'statusHistory': statusHistory.map((h) => h.toMap()).toList(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'items': items.map((i) => i.toJson()).toList(),
      'shippingAddress': shippingAddress.toJson(),
      'subtotal': subtotal,
      'discount': discount,
      'couponDiscount': couponDiscount,
      'couponCode': couponCode,
      'tax': tax,
      'deliveryCharge': deliveryCharge,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'paymentId': paymentId,
      'transactionId': transactionId,
      'orderStatus': orderStatus,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'cancellationReason': cancellationReason,
      'returnReason': returnReason,
      'estimatedDelivery': estimatedDelivery?.toIso8601String(),
      'trackingNumber': trackingNumber,
      'courierName': courierName,
      'statusHistory': statusHistory.map((h) => h.toJson()).toList(),
    };
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) =>
      OrderModel.fromMap(json);

  OrderModel copyWith({
    String? id,
    String? userId,
    String? userEmail,
    String? userName,
    List<OrderItemModel>? items,
    AddressModel? shippingAddress,
    double? subtotal,
    double? discount,
    double? couponDiscount,
    String? couponCode,
    double? tax,
    double? deliveryCharge,
    double? totalAmount,
    String? paymentMethod,
    String? paymentStatus,
    String? paymentId,
    String? transactionId,
    String? orderStatus,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? cancellationReason,
    String? returnReason,
    DateTime? estimatedDelivery,
    String? trackingNumber,
    String? courierName,
    List<OrderStatusHistory>? statusHistory,
  }) {
    return OrderModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userEmail: userEmail ?? this.userEmail,
      userName: userName ?? this.userName,
      items: items ?? this.items,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      couponDiscount: couponDiscount ?? this.couponDiscount,
      couponCode: couponCode ?? this.couponCode,
      tax: tax ?? this.tax,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentId: paymentId ?? this.paymentId,
      transactionId: transactionId ?? this.transactionId,
      orderStatus: orderStatus ?? this.orderStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      returnReason: returnReason ?? this.returnReason,
      estimatedDelivery: estimatedDelivery ?? this.estimatedDelivery,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      courierName: courierName ?? this.courierName,
      statusHistory: statusHistory ?? this.statusHistory,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is OrderModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class OrderStatusHistory {
  final String status;
  final DateTime timestamp;
  final String? note;

  const OrderStatusHistory({
    required this.status,
    required this.timestamp,
    this.note,
  });

  factory OrderStatusHistory.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return OrderStatusHistory(
      status: map['status'] ?? '',
      timestamp: parseDate(map['timestamp']),
      note: map['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'status': status,
      'timestamp': Timestamp.fromDate(timestamp),
      'note': note,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'timestamp': timestamp.toIso8601String(),
      'note': note,
    };
  }

  factory OrderStatusHistory.fromJson(Map<String, dynamic> json) =>
      OrderStatusHistory.fromMap(json);
}
