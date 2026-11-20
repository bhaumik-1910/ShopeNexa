import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/local_storage_service.dart';
import '../../data/models/category_model.dart';
import '../../data/models/banner_model.dart';
import '../../data/models/coupon_model.dart';
import '../../data/models/review_model.dart';
import '../../data/models/address_model.dart';
import '../../data/models/notification_model.dart';
import '../../data/models/wishlist_item_model.dart';
import '../mock/sample_ecommerce_data.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/services/app_notification_service.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Category Service
// ─────────────────────────────────────────────────────────────────────────────
final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService(firestore: FirebaseFirestore.instance);
});

class CategoryService {
  final FirebaseFirestore _firestore;
  CategoryService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference get _ref => _firestore.collection(AppConstants.categoriesCollection);

  Stream<List<CategoryModel>> streamCategories({bool activeOnly = false}) async* {
    yield activeOnly
        ? SampleEcommerceData.sampleCategories.where((c) => c.isActive).toList()
        : SampleEcommerceData.sampleCategories;

    try {
      await for (final s in _ref.snapshots()) {
        if (s.docs.isNotEmpty) {
          var list = s.docs
              .map((d) => CategoryModel.fromMap(d.data() as Map<String, dynamic>, id: d.id))
              .toList();
          if (activeOnly) {
            list = list.where((c) => c.isActive).toList();
          }
          list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          if (list.isNotEmpty) yield list;
        }
      }
    } catch (_) {}
  }

  Stream<List<CategoryModel>> streamActiveCategories() => streamCategories(activeOnly: true);
  Stream<List<SubcategoryModel>> streamSubcategories(String categoryId) {
    return _ref
        .doc(categoryId)
        .collection('subcategories')
        .snapshots()
        .map((s) => s.docs
            .map((d) => SubcategoryModel.fromMap(d.data() as Map<String, dynamic>, id: d.id))
            .toList());
  }

  Future<CategoryModel?> getCategoryById(String id) async {
    try {
      final doc = await _ref.doc(id).get();
      if (doc.exists && doc.data() != null) {
        return CategoryModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      }
    } catch (_) {}
    try {
      return SampleEcommerceData.sampleCategories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> createCategory(CategoryModel category) async {
    final docs = await _ref.orderBy('order', descending: true).limit(1).get();
    final nextOrder = docs.docs.isEmpty ? 0 : ((docs.docs.first.data() as Map)['order'] ?? 0) + 1;
    await _ref.doc(category.id).set({...category.toMap(), 'order': nextOrder});
  }

  Future<void> updateCategory(CategoryModel category) async {
    await _ref.doc(category.id).update(category.toMap());
  }

  Future<void> toggleCategory(String id, bool isActive) async {
    await _ref.doc(id).update({'isActive': isActive});
  }

  Future<void> deleteCategory(String id) async {
    await _ref.doc(id).delete();
  }

  Future<void> reorderCategories(List<String> ids, int oldIndex, int newIndex) async {
    final batch = _firestore.batch();
    final reordered = List<String>.from(ids);
    final item = reordered.removeAt(oldIndex);
    final adjusted = newIndex > oldIndex ? newIndex - 1 : newIndex;
    reordered.insert(adjusted, item);
    for (int i = 0; i < reordered.length; i++) {
      batch.update(_ref.doc(reordered[i]), {'order': i});
    }
    await batch.commit();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Banner Service
// ─────────────────────────────────────────────────────────────────────────────
final bannerServiceProvider = Provider<BannerService>((ref) {
  return BannerService(firestore: FirebaseFirestore.instance);
});

class BannerService {
  final FirebaseFirestore _firestore;
  BannerService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference get _ref => _firestore.collection(AppConstants.bannersCollection);

  Stream<List<BannerModel>> streamBanners({bool activeOnly = true}) async* {
    yield activeOnly
        ? SampleEcommerceData.sampleBanners.where((b) => b.isActive).toList()
        : SampleEcommerceData.sampleBanners;

    try {
      await for (final s in _ref.snapshots()) {
        if (s.docs.isNotEmpty) {
          var list = s.docs
              .map((d) => BannerModel.fromMap(d.data() as Map<String, dynamic>, id: d.id))
              .toList();
          if (activeOnly) {
            list = list.where((b) => b.isActive).toList();
          }
          list.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
          if (list.isNotEmpty) yield list;
        }
      }
    } catch (_) {}
  }

  Stream<List<BannerModel>> streamActiveBanners() => streamBanners(activeOnly: true);

  Future<void> createBanner(BannerModel banner) async {
    await _ref.doc(banner.id).set(banner.toMap());
  }

  Future<void> toggleBanner(String id, bool isActive) async {
    await _ref.doc(id).update({'isActive': isActive});
  }

  Future<void> deleteBanner(String id) async {
    await _ref.doc(id).delete();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Coupon Service
// ─────────────────────────────────────────────────────────────────────────────
final couponServiceProvider = Provider<CouponService>((ref) {
  LocalStorageService? storage;
  try {
    storage = ref.watch(localStorageServiceProvider);
  } catch (_) {}
  return CouponService(
    firestore: FirebaseFirestore.instance,
    storage: storage,
  );
});

class CouponService {
  final FirebaseFirestore _firestore;
  final LocalStorageService? _storage;
  final Map<String, CouponModel> _localCoupons = {};
  final StreamController<List<CouponModel>> _controller =
      StreamController<List<CouponModel>>.broadcast();

  CouponService({
    required FirebaseFirestore firestore,
    LocalStorageService? storage,
  })  : _firestore = firestore,
        _storage = storage {
    _initLocal();
  }

  void _initLocal() {
    if (_storage != null) {
      try {
        final raw = _storage!.getString('local_saved_coupons');
        if (raw != null && raw.isNotEmpty) {
          final List list = jsonDecode(raw);
          for (final x in list) {
            final c = CouponModel.fromMap(
                Map<String, dynamic>.from(x as Map),
                id: x['id']?.toString() ?? '');
            // Filter out old dummy coupons
            if (c.id == 'coupon_save20' ||
                c.id == 'coupon_flat100' ||
                c.id == 'coupon_welcome50') {
              continue;
            }
            _localCoupons[c.id] = c;
          }
        }
      } catch (_) {}
      _persistLocal();
    }
  }

  void _persistLocal() {
    if (_storage != null) {
      try {
        final list = _localCoupons.values.map((c) => c.toJson()).toList();
        _storage!.setString('local_saved_coupons', jsonEncode(list));
      } catch (_) {}
    }
  }

  void _notify() {
    final list = _localCoupons.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _controller.add(list);
  }

  CollectionReference get _ref =>
      _firestore.collection(AppConstants.couponsCollection);

  List<CouponModel> getLocalCoupons() {
    final list = _localCoupons.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Stream<List<CouponModel>> streamCoupons() async* {
    yield getLocalCoupons();

    _ref.snapshots().listen((s) {
      final Map<String, CouponModel> fresh = {};
      for (final d in s.docs) {
        try {
          final c = CouponModel.fromMap(
              d.data() as Map<String, dynamic>,
              id: d.id);
          fresh[c.id] = c;
        } catch (_) {}
      }
      _localCoupons.clear();
      _localCoupons.addAll(fresh);
      _persistLocal();
      _notify();
    }, onError: (_) {});

    yield* _controller.stream;
  }

  Future<CouponModel?> getCouponById(String id) async {
    if (_localCoupons.containsKey(id)) return _localCoupons[id];
    try {
      final doc = await _ref.doc(id).get().timeout(const Duration(seconds: 2));
      if (!doc.exists) return null;
      final c = CouponModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      _localCoupons[c.id] = c;
      _persistLocal();
      return c;
    } catch (_) {
      return null;
    }
  }

  Future<CouponModel?> validateCoupon(String code, double orderTotal) async {
    final cleanCode = code.trim().toUpperCase();
    CouponModel? coupon;

    // 1. Check local cache
    for (final c in _localCoupons.values) {
      if (c.code.trim().toUpperCase() == cleanCode && c.isActive) {
        coupon = c;
        break;
      }
    }

    // 2. If not found, check Firestore
    if (coupon == null) {
      try {
        final query = await _ref
            .where('code', isEqualTo: cleanCode)
            .where('isActive', isEqualTo: true)
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 3));

        if (query.docs.isNotEmpty) {
          coupon = CouponModel.fromMap(
              query.docs.first.data() as Map<String, dynamic>,
              id: query.docs.first.id);
          _localCoupons[coupon.id] = coupon;
          _persistLocal();
        }
      } catch (_) {}
    }

    if (coupon == null) {
      throw const AppException(message: 'Coupon not found or inactive');
    }
    if (coupon.isExpired) {
      throw const AppException(message: 'Coupon has expired');
    }
    if (coupon.usageCount >= coupon.usageLimit) {
      throw const AppException(message: 'Coupon usage limit reached');
    }
    if (orderTotal < coupon.minimumOrderAmount) {
      throw AppException(
          message: 'Minimum order amount is ₹${coupon.minimumOrderAmount.toStringAsFixed(0)}');
    }
    return coupon;
  }

  Future<double> applyCoupon(CouponModel coupon, double orderTotal) async {
    double discount = coupon.discountType == 'percentage'
        ? (orderTotal * coupon.discountValue / 100)
        : coupon.discountValue;
    if (coupon.maximumDiscount != null && discount > coupon.maximumDiscount!) {
      discount = coupon.maximumDiscount!;
    }
    return discount.clamp(0, orderTotal);
  }

  Future<void> createCoupon(CouponModel coupon) async {
    _localCoupons[coupon.id] = coupon;
    _persistLocal();
    _notify();

    _ref.doc(coupon.id).set(coupon.toMap()).timeout(
      const Duration(seconds: 3),
    ).catchError((_) {});
  }

  Future<void> updateCoupon(CouponModel coupon) async {
    _localCoupons[coupon.id] = coupon;
    _persistLocal();
    _notify();

    _ref.doc(coupon.id).set(coupon.toMap(), SetOptions(merge: true)).timeout(
      const Duration(seconds: 3),
    ).catchError((_) {});
  }

  Future<void> toggleCoupon(String id, bool isActive) async {
    if (_localCoupons.containsKey(id)) {
      _localCoupons[id] = _localCoupons[id]!.copyWith(isActive: isActive);
      _persistLocal();
      _notify();
    }
    _ref.doc(id).update({'isActive': isActive}).timeout(
      const Duration(seconds: 2),
    ).catchError((_) {});
  }

  Future<void> deleteCoupon(String id) async {
    _localCoupons.remove(id);
    _persistLocal();
    _notify();

    _ref.doc(id).delete().timeout(
      const Duration(seconds: 2),
    ).catchError((_) {});
  }

  Future<void> incrementUsage(String couponId) async {
    if (_localCoupons.containsKey(couponId)) {
      final c = _localCoupons[couponId]!;
      _localCoupons[couponId] = c.copyWith(usageCount: c.usageCount + 1);
      _persistLocal();
      _notify();
    }
    _ref.doc(couponId).update({'usageCount': FieldValue.increment(1)}).timeout(
      const Duration(seconds: 2),
    ).catchError((_) {});
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Review Service
// ─────────────────────────────────────────────────────────────────────────────
final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService(firestore: FirebaseFirestore.instance);
});

class ReviewService {
  final FirebaseFirestore _firestore;
  ReviewService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference _reviewsRef(String productId) => _firestore
      .collection(AppConstants.productsCollection)
      .doc(productId)
      .collection(AppConstants.reviewsSubcollection);

  Stream<List<ReviewModel>> streamReviews(String productId, {bool approvedOnly = true}) {
    Query q = _reviewsRef(productId).orderBy('createdAt', descending: true);
    if (approvedOnly) q = q.where('isApproved', isEqualTo: true);
    return q.snapshots().map(
          (s) => s.docs.map((d) => ReviewModel.fromMap(d.data() as Map<String, dynamic>, id: d.id)).toList(),
        );
  }

  Stream<List<ReviewModel>> streamApprovedReviews(String productId) => streamReviews(productId, approvedOnly: true);

  Future<void> createReview(ReviewModel review) => addReview(review);

  Future<void> hideReview(String productId, String reviewId) async {
    await _reviewsRef(productId).doc(reviewId).update({'isHidden': true});
  }

  Future<void> addReview(ReviewModel review) async {
    final batch = _firestore.batch();
    final reviewRef = _reviewsRef(review.productId).doc(review.id);
    batch.set(reviewRef, review.toMap());

    // Update product rating
    final reviews = await _reviewsRef(review.productId).where('isApproved', isEqualTo: true).get();
    final allRatings = reviews.docs.map((d) => (d.data() as Map)['rating'] as double).toList();
    allRatings.add(review.rating);
    final avgRating = allRatings.reduce((a, b) => a + b) / allRatings.length;

    batch.update(
      _firestore.collection(AppConstants.productsCollection).doc(review.productId),
      {'rating': avgRating, 'reviewCount': allRatings.length},
    );
    await batch.commit();
  }

  Future<void> approveReview(String productId, String reviewId) async {
    await _reviewsRef(productId).doc(reviewId).update({'isApproved': true});
  }

  Future<void> deleteReview(String productId, String reviewId) async {
    await _reviewsRef(productId).doc(reviewId).delete();
  }

  Future<bool> hasUserReviewed(String productId, String userId) async {
    final query = await _reviewsRef(productId).where('userId', isEqualTo: userId).limit(1).get();
    return query.docs.isNotEmpty;
  }

  Stream<List<ReviewModel>> streamAllReviews({bool approvedOnly = false}) {
    return _firestore
        .collectionGroup(AppConstants.reviewsSubcollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs
            .where((d) => !approvedOnly || (d.data()['isApproved'] == true))
            .map((d) => ReviewModel.fromMap(d.data(), id: d.id))
            .toList());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Address Service
// ─────────────────────────────────────────────────────────────────────────────
final addressServiceProvider = Provider<AddressService>((ref) {
  LocalStorageService? storage;
  try {
    storage = ref.watch(localStorageServiceProvider);
  } catch (_) {}
  return AddressService(firestore: FirebaseFirestore.instance, storage: storage);
});

class AddressService {
  final FirebaseFirestore _firestore;
  final LocalStorageService? _storage;
  final Map<String, List<AddressModel>> _localAddresses = {};

  AddressService({
    required FirebaseFirestore firestore,
    LocalStorageService? storage,
  })  : _firestore = firestore,
        _storage = storage {
    _initLocal();
  }

  void _initLocal() {
    if (_storage != null) {
      try {
        final raw = _storage!.getString('local_saved_addresses');
        if (raw != null && raw.isNotEmpty) {
          final Map<String, dynamic> map = jsonDecode(raw);
          map.forEach((uid, listRaw) {
            final seen = <String>{};
            final list = <AddressModel>[];
            for (final x in (listRaw as List)) {
              final a = AddressModel.fromMap(
                  Map<String, dynamic>.from(x as Map),
                  id: x['id']?.toString() ?? '');
              final key = '${a.fullName.trim().toLowerCase()}_${a.phone.trim()}_${a.addressLine1.trim().toLowerCase()}_${a.pincode.trim()}';
              if (seen.add(key)) {
                list.add(a);
              }
            }
            _localAddresses[uid] = list;
          });
        }
      } catch (_) {}
    }
  }

  void _persistLocal() {
    if (_storage != null) {
      try {
        final Map<String, dynamic> map = {};
        _localAddresses.forEach((uid, list) {
          map[uid] = list.map((a) => a.toJson()).toList();
        });
        _storage!.setString('local_saved_addresses', jsonEncode(map));
      } catch (_) {}
    }
  }

  CollectionReference _addressRef(String userId) => _firestore
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.addressesSubcollection);

  List<AddressModel> _dedupe(List<AddressModel> items) {
    final seen = <String>{};
    final result = <AddressModel>[];
    for (final a in items) {
      final key = '${a.fullName.trim().toLowerCase()}_${a.phone.trim()}_${a.addressLine1.trim().toLowerCase()}_${a.pincode.trim()}';
      if (seen.add(key)) {
        result.add(a);
      }
    }
    return result;
  }

  final Map<String, StreamController<List<AddressModel>>> _controllers = {};

  StreamController<List<AddressModel>> _getController(String userId) {
    return _controllers.putIfAbsent(
        userId, () => StreamController<List<AddressModel>>.broadcast());
  }

  void _notify(String userId) {
    if (_controllers.containsKey(userId)) {
      _getController(userId).add(_dedupe(_localAddresses[userId] ?? []));
    }
  }

  List<AddressModel> getLocalAddresses(String userId) {
    if (userId == 'guest' || userId.isEmpty) return <AddressModel>[];
    return _dedupe(_localAddresses[userId] ?? []);
  }

  Stream<List<AddressModel>> streamAddresses(String userId) async* {
    if (userId == 'guest' || userId.isEmpty) {
      yield <AddressModel>[];
      return;
    }

    yield _dedupe(_localAddresses[userId] ?? []);

    _addressRef(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((s) {
      final list = s.docs
          .map((d) => AddressModel.fromMap(
              d.data() as Map<String, dynamic>,
              id: d.id))
          .toList();
      final deduped = _dedupe(list);
      _localAddresses[userId] = deduped;
      _persistLocal();
      _notify(userId);
    }, onError: (_) {});

    yield* _getController(userId).stream;
  }

  Future<void> addAddress(String userId, AddressModel address) async {
    // 1. Instant local and in-memory persistence (0ms)
    final list = _localAddresses.putIfAbsent(userId, () => []);
    if (address.isDefault) {
      for (int i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isDefault: false);
      }
    }
    // Prevent duplicate entries for the same address details
    final existingIdx = list.indexWhere((a) =>
        a.id == address.id ||
        (a.fullName.trim().toLowerCase() == address.fullName.trim().toLowerCase() &&
            a.phone.trim() == address.phone.trim() &&
            a.addressLine1.trim().toLowerCase() == address.addressLine1.trim().toLowerCase() &&
            a.pincode.trim() == address.pincode.trim()));
    if (existingIdx >= 0) {
      list[existingIdx] = address;
    } else {
      list.insert(0, address);
    }
    _persistLocal();
    _notify(userId);

    // 2. Background Firestore write with timeout (never hangs UI)
    if (userId != 'guest') {
      if (address.isDefault) {
        _clearDefaults(userId).catchError((_) {});
      }
      _addressRef(userId)
          .doc(address.id)
          .set(address.toMap())
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }
  }

  Future<void> updateAddress(String userId, AddressModel address) async {
    final list = _localAddresses.putIfAbsent(userId, () => []);
    if (address.isDefault) {
      for (int i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isDefault: false);
      }
    }
    final idx = list.indexWhere((a) => a.id == address.id);
    if (idx >= 0) {
      list[idx] = address;
    } else {
      list.insert(0, address);
    }
    _persistLocal();
    _notify(userId);

    if (userId != 'guest') {
      if (address.isDefault) {
        _clearDefaults(userId).catchError((_) {});
      }
      _addressRef(userId)
          .doc(address.id)
          .set(address.toMap())
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }
  }

  Future<void> deleteAddress(String userId, String addressId) async {
    final list = _localAddresses[userId];
    if (list != null) {
      list.removeWhere((a) => a.id == addressId);
      _persistLocal();
      _notify(userId);
    }
    if (userId != 'guest') {
      _addressRef(userId)
          .doc(addressId)
          .delete()
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }
  }

  Future<void> setDefault(String userId, String addressId) async {
    final list = _localAddresses[userId];
    if (list != null) {
      for (int i = 0; i < list.length; i++) {
        list[i] = list[i].copyWith(isDefault: list[i].id == addressId);
      }
      _persistLocal();
      _notify(userId);
    }
    if (userId != 'guest') {
      _clearDefaults(userId).catchError((_) {});
      _addressRef(userId)
          .doc(addressId)
          .update({'isDefault': true})
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }
  }

  Future<void> setDefaultAddress(String userId, String addressId) => setDefault(userId, addressId);

  Future<AddressModel?> getDefaultAddress(String userId) async {
    final list = _localAddresses[userId] ?? [];
    final def = list.where((a) => a.isDefault).firstOrNull;
    if (def != null) return def;
    if (list.isNotEmpty) return list.first;
    return null;
  }

  Future<void> _clearDefaults(String userId) async {
    try {
      final q = await _addressRef(userId)
          .where('isDefault', isEqualTo: true)
          .get()
          .timeout(const Duration(seconds: 2));
      final batch = _firestore.batch();
      for (final doc in q.docs) {
        batch.update(doc.reference, {'isDefault': false});
      }
      await batch.commit().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Notification Service
// ─────────────────────────────────────────────────────────────────────────────
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(firestore: FirebaseFirestore.instance);
});

class NotificationService {
  final FirebaseFirestore _firestore;
  NotificationService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference _notifRef(String userId) => _firestore
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.notificationsSubcollection);

  Stream<List<NotificationModel>> streamNotifications(String userId) {
    return _notifRef(userId).orderBy('createdAt', descending: true).limit(50).snapshots().map(
          (s) => s.docs.map((d) => NotificationModel.fromMap(d.data() as Map<String, dynamic>, id: d.id)).toList(),
        );
  }

  Future<void> markAsRead(String userId, String notifId) async {
    await _notifRef(userId).doc(notifId).update({'isRead': true});
  }

  Future<void> markAllRead(String userId) async {
    final q = await _notifRef(userId).where('isRead', isEqualTo: false).get();
    final batch = _firestore.batch();
    for (final doc in q.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String userId, String notifId) async {
    await _notifRef(userId).doc(notifId).delete();
  }

  Stream<int> streamUnreadCount(String userId) {
    return _notifRef(userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((s) => s.docs.length);
  }

  Future<String> sendNotification({
    required String userId,
    required String title,
    required String body,
    String? type,
    String? targetId,
    String? imageUrl,
  }) async {
    final notifDoc = _notifRef(userId).doc();
    final notif = NotificationModel(
      id: notifDoc.id,
      title: title,
      body: body,
      type: type,
      targetId: targetId,
      imageUrl: imageUrl,
      isRead: false,
      createdAt: DateTime.now(),
    );

    try {
      await notifDoc.set(notif.toMap()).timeout(const Duration(seconds: 3));
    } catch (_) {}

    // Trigger local native heads-up notification immediately
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null || currentUserId == userId || userId == 'guest') {
      await AppNotificationService.instance.showLocalNotification(
        title: title,
        body: body,
        payload: jsonEncode({
          'type': type ?? 'general',
          'targetId': targetId ?? '',
        }),
      );
    }

    return notifDoc.id;
  }
}

final notificationDataServiceProvider = notificationServiceProvider;

final unreadNotificationCountProvider = StreamProvider<int>((ref) {
  final userId = FirebaseAuth.instance.currentUser?.uid;
  if (userId == null || userId.isEmpty) return Stream.value(0);
  return ref.watch(notificationServiceProvider).streamUnreadCount(userId);
});

