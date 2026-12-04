import 'package:cloud_firestore/cloud_firestore.dart';

class CouponModel {
  final String id;
  final String code;
  final String description;
  final String discountType; // 'percentage' or 'fixed'
  final double discountValue;
  final double minimumOrderAmount;
  final double? maximumDiscount;
  final DateTime startDate;
  final DateTime expiryDate;
  final int usageLimit;
  final int usageCount;
  final int perUserLimit;
  final bool isActive;
  final DateTime createdAt;

  const CouponModel({
    required this.id,
    required this.code,
    required this.description,
    required this.discountType,
    required this.discountValue,
    required this.minimumOrderAmount,
    this.maximumDiscount,
    required this.startDate,
    required this.expiryDate,
    required this.usageLimit,
    this.usageCount = 0,
    this.perUserLimit = 1,
    this.isActive = true,
    required this.createdAt,
  });

  bool get isValid {
    final now = DateTime.now();
    return isActive &&
        now.isAfter(startDate) &&
        now.isBefore(expiryDate) &&
        usageCount < usageLimit;
  }

  bool get isExpired => DateTime.now().isAfter(expiryDate);

  double calculateDiscount(double orderAmount) {
    if (orderAmount < minimumOrderAmount) return 0.0;
    double discount;
    if (discountType == 'percentage') {
      discount = orderAmount * (discountValue / 100);
      if (maximumDiscount != null && discount > maximumDiscount!) {
        discount = maximumDiscount!;
      }
    } else {
      discount = discountValue;
    }
    return discount > orderAmount ? orderAmount : discount;
  }

  String get displayDiscount {
    if (discountType == 'percentage') {
      return '${discountValue.toInt()}% OFF';
    }
    return '₹${discountValue.toInt()} OFF';
  }

  static DateTime _parseDate(dynamic val) {
    if (val is Timestamp) return val.toDate();
    if (val is String) return DateTime.tryParse(val) ?? DateTime.now();
    if (val is DateTime) return val;
    return DateTime.now();
  }

  factory CouponModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return CouponModel(
      id: id ?? map['id'] ?? '',
      code: map['code'] ?? '',
      description: map['description'] ?? '',
      discountType: map['discountType'] ?? 'percentage',
      discountValue: (map['discountValue'] as num?)?.toDouble() ?? 0.0,
      minimumOrderAmount: (map['minimumOrderAmount'] as num?)?.toDouble() ?? 0.0,
      maximumDiscount: (map['maximumDiscount'] as num?)?.toDouble(),
      startDate: _parseDate(map['startDate']),
      expiryDate: _parseDate(map['expiryDate']),
      usageLimit: (map['usageLimit'] as num?)?.toInt() ?? 100,
      usageCount: (map['usageCount'] as num?)?.toInt() ?? 0,
      perUserLimit: (map['perUserLimit'] as num?)?.toInt() ?? 1,
      isActive: map['isActive'] ?? true,
      createdAt: _parseDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'code': code,
      'description': description,
      'discountType': discountType,
      'discountValue': discountValue,
      'minimumOrderAmount': minimumOrderAmount,
      'maximumDiscount': maximumDiscount,
      'startDate': Timestamp.fromDate(startDate),
      'expiryDate': Timestamp.fromDate(expiryDate),
      'usageLimit': usageLimit,
      'usageCount': usageCount,
      'perUserLimit': perUserLimit,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'code': code,
      'description': description,
      'discountType': discountType,
      'discountValue': discountValue,
      'minimumOrderAmount': minimumOrderAmount,
      'maximumDiscount': maximumDiscount,
      'startDate': startDate.toIso8601String(),
      'expiryDate': expiryDate.toIso8601String(),
      'usageLimit': usageLimit,
      'usageCount': usageCount,
      'perUserLimit': perUserLimit,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  CouponModel copyWith({
    String? id,
    String? code,
    String? description,
    String? discountType,
    double? discountValue,
    double? minimumOrderAmount,
    double? maximumDiscount,
    DateTime? startDate,
    DateTime? expiryDate,
    int? usageLimit,
    int? usageCount,
    int? perUserLimit,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return CouponModel(
      id: id ?? this.id,
      code: code ?? this.code,
      description: description ?? this.description,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minimumOrderAmount: minimumOrderAmount ?? this.minimumOrderAmount,
      maximumDiscount: maximumDiscount ?? this.maximumDiscount,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      usageLimit: usageLimit ?? this.usageLimit,
      usageCount: usageCount ?? this.usageCount,
      perUserLimit: perUserLimit ?? this.perUserLimit,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is CouponModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
