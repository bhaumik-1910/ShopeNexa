import 'package:cloud_firestore/cloud_firestore.dart';

class BannerModel {
  final String id;
  final String title;
  final String? subtitle;
  final String imageUrl;
  final String? ctaText;
  final String? targetType; // 'category', 'product', 'url'
  final String? targetId;
  final String? targetUrl;
  final DateTime? startDate;
  final DateTime? expiryDate;
  final bool isActive;
  final int sortOrder;
  final DateTime createdAt;

  const BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    required this.imageUrl,
    this.ctaText,
    this.targetType,
    this.targetId,
    this.targetUrl,
    this.startDate,
    this.expiryDate,
    this.isActive = true,
    this.sortOrder = 0,
    required this.createdAt,
  });

  bool get isCurrentlyActive {
    if (!isActive) return false;
    final now = DateTime.now();
    if (startDate != null && now.isBefore(startDate!)) return false;
    if (expiryDate != null && now.isAfter(expiryDate!)) return false;
    return true;
  }

  factory BannerModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return BannerModel(
      id: id ?? map['id'] ?? '',
      title: map['title'] ?? '',
      subtitle: map['subtitle'],
      imageUrl: map['imageUrl'] ?? '',
      ctaText: map['ctaText'],
      targetType: map['targetType'],
      targetId: map['targetId'],
      targetUrl: map['targetUrl'],
      startDate: (map['startDate'] as Timestamp?)?.toDate(),
      expiryDate: (map['expiryDate'] as Timestamp?)?.toDate(),
      isActive: map['isActive'] ?? true,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? (map['order'] as num?)?.toInt() ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'imageUrl': imageUrl,
      'ctaText': ctaText,
      'targetType': targetType,
      'targetId': targetId,
      'targetUrl': targetUrl,
      'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
      'expiryDate': expiryDate != null ? Timestamp.fromDate(expiryDate!) : null,
      'isActive': isActive,
      'sortOrder': sortOrder,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  BannerModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? ctaText,
    String? targetType,
    String? targetId,
    String? targetUrl,
    DateTime? startDate,
    DateTime? expiryDate,
    bool? isActive,
    int? sortOrder,
    DateTime? createdAt,
  }) {
    return BannerModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      imageUrl: imageUrl ?? this.imageUrl,
      ctaText: ctaText ?? this.ctaText,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      targetUrl: targetUrl ?? this.targetUrl,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder ?? this.sortOrder,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is BannerModel && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
