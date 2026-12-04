import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/firestore_write.dart';
import '../../data/models/category_model.dart';
import '../../data/models/banner_model.dart';
import '../../data/models/coupon_model.dart';
import '../../data/models/review_model.dart';
import '../../data/models/address_model.dart';
import '../mock/sample_ecommerce_data.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/services/app_notification_service.dart';

/// Streams [full] (admins), and if the security rules reject that unfiltered
/// query (customers may only read `isActive == true` documents) transparently
/// switches to [activeOnly]. Cancelling the stream cancels the listener.
Stream<QuerySnapshot> _snapshotsWithFallback(Query full, Query activeOnly) async* {
  try {
    yield* full.snapshots();
  } on FirebaseException catch (e) {
    if (e.code != 'permission-denied') rethrow;
    yield* activeOnly.snapshots();
  }
}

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

  // Bundled sample data is a debug-only convenience for an empty/unreachable
  // database; release builds only ever show real data.
  List<CategoryModel> _sample(bool activeOnly) {
    if (!kDebugMode) return const [];
    return activeOnly
        ? SampleEcommerceData.sampleCategories.where((c) => c.isActive).toList()
        : SampleEcommerceData.sampleCategories;
  }

  Stream<List<CategoryModel>> streamCategories({bool activeOnly = false}) async* {
    try {
      final active = _ref.where('isActive', isEqualTo: true);
      final source =
          activeOnly ? active.snapshots() : _snapshotsWithFallback(_ref, active);
      await for (final s in source) {
        final list = s.docs
            .map((d) => CategoryModel.fromMap(d.data() as Map<String, dynamic>, id: d.id))
            .where((c) => !activeOnly || c.isActive)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        yield list.isEmpty ? _sample(activeOnly) : list;
      }
    } catch (_) {
      yield _sample(activeOnly);
    }
  }

  Stream<List<CategoryModel>> streamActiveCategories() => streamCategories(activeOnly: true);
  Stream<List<SubcategoryModel>> streamSubcategories(String categoryId) {
    return _ref
        .doc(categoryId)
        .collection('subcategories')
        .snapshots()
        .map((s) => s.docs
            .map((d) => SubcategoryModel.fromMap(d.data(), id: d.id))
            .toList());
  }

  Future<CategoryModel?> getCategoryById(String id) async {
    try {
      final doc = await _ref.doc(id).get();
      if (doc.exists && doc.data() != null) {
        return CategoryModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      }
    } catch (_) {}
    return _sample(false).where((c) => c.id == id).firstOrNull;
  }

  // The model reads `sortOrder` (falling back to the legacy `order`), so both
  // create and reorder write `sortOrder`; `order` is kept in sync for old data.
  Future<void> createCategory(CategoryModel category) async {
    final docs = await _ref.orderBy('sortOrder', descending: true).limit(1).get();
    final next = docs.docs.isEmpty
        ? 0
        : (((docs.docs.first.data() as Map)['sortOrder'] as num?)?.toInt() ?? 0) + 1;
    await persistWrite(() => _ref
        .doc(category.id)
        .set({...category.toMap(), 'sortOrder': next, 'order': next}));
  }

  Future<void> updateCategory(CategoryModel category) async {
    // Never rewrite the position when editing other fields.
    final data = category.toMap()
      ..remove('sortOrder')
      ..remove('order');
    await persistWrite(() => _ref.doc(category.id).update(data));
  }

  Future<void> toggleCategory(String id, bool isActive) async {
    await persistWrite(() => _ref.doc(id).update({'isActive': isActive}));
  }

  Future<void> deleteCategory(String id) async {
    await persistWrite(() => _ref.doc(id).delete());
  }

  /// [newIndex] is the already-adjusted index (the value Flutter passes to
  /// `ReorderableListView.onReorderItem`).
  Future<void> reorderCategories(List<String> ids, int oldIndex, int newIndex) async {
    final reordered = List<String>.from(ids);
    final item = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, item);
    final batch = _firestore.batch();
    for (int i = 0; i < reordered.length; i++) {
      batch.update(_ref.doc(reordered[i]), {'sortOrder': i, 'order': i});
    }
    await persistWrite(batch.commit);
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

  List<BannerModel> _sample(bool activeOnly) {
    if (!kDebugMode) return const [];
    return activeOnly
        ? SampleEcommerceData.sampleBanners.where((b) => b.isActive).toList()
        : SampleEcommerceData.sampleBanners;
  }

  Stream<List<BannerModel>> streamBanners({bool activeOnly = true}) async* {
    try {
      final active = _ref.where('isActive', isEqualTo: true);
      final source =
          activeOnly ? active.snapshots() : _snapshotsWithFallback(_ref, active);
      await for (final s in source) {
        final list = s.docs
            .map((d) => BannerModel.fromMap(d.data() as Map<String, dynamic>, id: d.id))
            .where((b) => !activeOnly || b.isActive)
            .toList()
          ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        yield list.isEmpty ? _sample(activeOnly) : list;
      }
    } catch (_) {
      yield _sample(activeOnly);
    }
  }

  Stream<List<BannerModel>> streamActiveBanners() => streamBanners(activeOnly: true);

  Future<void> createBanner(BannerModel banner) async {
    await persistWrite(() => _ref.doc(banner.id).set(banner.toMap()));
  }

  Future<void> toggleBanner(String id, bool isActive) async {
    await persistWrite(() => _ref.doc(id).update({'isActive': isActive}));
  }

  Future<void> deleteBanner(String id) async {
    await persistWrite(() => _ref.doc(id).delete());
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Coupon Service
// ─────────────────────────────────────────────────────────────────────────────
final couponServiceProvider = Provider<CouponService>((ref) {
  return CouponService(firestore: FirebaseFirestore.instance);
});

class CouponService {
  final FirebaseFirestore _firestore;

  /// In-memory cache of the last coupons seen. Usage counts and eligibility
  /// are always re-checked by the server at checkout.
  final Map<String, CouponModel> _localCoupons = {};

  CouponService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference get _ref =>
      _firestore.collection(AppConstants.couponsCollection);

  List<CouponModel> getLocalCoupons() {
    final list = _localCoupons.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // Admins see every coupon; customers (per the security rules) only active
  // ones. Cancelling the stream cancels the Firestore listener.
  Stream<List<CouponModel>> streamCoupons() async* {
    yield getLocalCoupons();
    try {
      await for (final s in _snapshotsWithFallback(
          _ref, _ref.where('isActive', isEqualTo: true))) {
        final fresh = <String, CouponModel>{};
        for (final d in s.docs) {
          try {
            final c = CouponModel.fromMap(
                d.data() as Map<String, dynamic>, id: d.id);
            fresh[c.id] = c;
          } catch (_) {}
        }
        _localCoupons
          ..clear()
          ..addAll(fresh);
        yield getLocalCoupons();
      }
    } catch (_) {
      yield getLocalCoupons();
    }
  }

  Future<CouponModel?> getCouponById(String id) async {
    if (_localCoupons.containsKey(id)) return _localCoupons[id];
    try {
      final doc = await _ref.doc(id).get().timeout(const Duration(seconds: 3));
      if (!doc.exists) return null;
      final c = CouponModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      _localCoupons[c.id] = c;
      return c;
    } catch (_) {
      return null;
    }
  }

  Future<CouponModel?> validateCoupon(String code, double orderTotal) async {
    final cleanCode = code.trim().toUpperCase();
    CouponModel? coupon;

    try {
      final query = await _ref
          .where('code', isEqualTo: cleanCode)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get()
          .timeout(const Duration(seconds: 5));
      if (query.docs.isNotEmpty) {
        coupon = CouponModel.fromMap(
            query.docs.first.data() as Map<String, dynamic>,
            id: query.docs.first.id);
        _localCoupons[coupon.id] = coupon;
      }
    } catch (_) {
      // Offline: fall back to the last-seen copy.
      for (final c in _localCoupons.values) {
        if (c.code.trim().toUpperCase() == cleanCode && c.isActive) {
          coupon = c;
          break;
        }
      }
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

  // Admin writes: the cache is only updated once Firestore accepted the
  // write, and failures (e.g. permission-denied) are reported to the caller.
  Future<void> createCoupon(CouponModel coupon) async {
    await persistWrite(() => _ref.doc(coupon.id).set(coupon.toMap()));
    _localCoupons[coupon.id] = coupon;
  }

  Future<void> updateCoupon(CouponModel coupon) async {
    await persistWrite(
        () => _ref.doc(coupon.id).set(coupon.toMap(), SetOptions(merge: true)));
    _localCoupons[coupon.id] = coupon;
  }

  Future<void> toggleCoupon(String id, bool isActive) async {
    await persistWrite(() => _ref.doc(id).update({'isActive': isActive}));
    final c = _localCoupons[id];
    if (c != null) _localCoupons[id] = c.copyWith(isActive: isActive);
  }

  Future<void> deleteCoupon(String id) async {
    await persistWrite(() => _ref.doc(id).delete());
    _localCoupons.remove(id);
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

  // The review document id is the reviewer's uid, so a user can only ever
  // have one review per product (enforced by the security rules as well).
  Future<void> addReview(ReviewModel review) async {
    if (await hasUserReviewed(review.productId, review.userId)) {
      throw const AppException(message: 'You have already reviewed this product.');
    }
    final withId = review.copyWith(id: review.userId);
    await persistWrite(() =>
        _reviewsRef(review.productId).doc(withId.id).set(withId.toMap()));
    // The product's aggregate rating is recalculated when an admin approves
    // the review (customers cannot write to products).
  }

  Future<void> hideReview(String productId, String reviewId) async {
    await persistWrite(
        () => _reviewsRef(productId).doc(reviewId).update({'isHidden': true}));
    await _refreshProductRating(productId);
  }

  Future<void> approveReview(String productId, String reviewId) async {
    await persistWrite(
        () => _reviewsRef(productId).doc(reviewId).update({'isApproved': true}));
    await _refreshProductRating(productId);
  }

  Future<void> deleteReview(String productId, String reviewId) async {
    await persistWrite(() => _reviewsRef(productId).doc(reviewId).delete());
    await _refreshProductRating(productId);
  }

  // Admin-only: recompute avg rating + count from approved, visible reviews.
  Future<void> _refreshProductRating(String productId) async {
    final snap =
        await _reviewsRef(productId).where('isApproved', isEqualTo: true).get();
    final ratings = <double>[];
    for (final d in snap.docs) {
      final data = d.data() as Map<String, dynamic>;
      if (data['isHidden'] == true) continue;
      final r = (data['rating'] as num?)?.toDouble();
      if (r != null) ratings.add(r);
    }
    final avg = ratings.isEmpty
        ? 0.0
        : ratings.reduce((a, b) => a + b) / ratings.length;
    await persistWrite(() => _firestore
            .collection(AppConstants.productsCollection)
            .doc(productId)
            .update({'rating': avg, 'reviewCount': ratings.length}));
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
  return AddressService(firestore: FirebaseFirestore.instance);
});

class AddressService {
  final FirebaseFirestore _firestore;

  /// In-memory cache fed by the Firestore stream. Addresses (personal data)
  /// are deliberately NOT mirrored to SharedPreferences; Firestore's own
  /// offline persistence covers the offline case.
  final Map<String, List<AddressModel>> _localAddresses = {};

  AddressService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference _addressRef(String userId) => _firestore
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.addressesSubcollection);

  String _key(AddressModel a) =>
      '${a.fullName.trim().toLowerCase()}_${a.phone.trim()}_${a.addressLine1.trim().toLowerCase()}_${a.pincode.trim()}';

  List<AddressModel> _dedupe(List<AddressModel> items) {
    final seen = <String>{};
    final result = <AddressModel>[];
    for (final a in items) {
      if (seen.add(_key(a))) result.add(a);
    }
    return result;
  }

  List<AddressModel> getLocalAddresses(String userId) {
    if (userId == 'guest' || userId.isEmpty) return <AddressModel>[];
    return _dedupe(_localAddresses[userId] ?? []);
  }

  // Cancelling the stream cancels the Firestore listener.
  Stream<List<AddressModel>> streamAddresses(String userId) async* {
    if (userId == 'guest' || userId.isEmpty) {
      yield <AddressModel>[];
      return;
    }
    yield getLocalAddresses(userId);
    try {
      await for (final s in _addressRef(userId)
          .orderBy('createdAt', descending: true)
          .snapshots()) {
        _localAddresses[userId] = s.docs
            .map((d) => AddressModel.fromMap(
                d.data() as Map<String, dynamic>, id: d.id))
            .toList();
        yield getLocalAddresses(userId);
      }
    } catch (_) {
      yield getLocalAddresses(userId);
    }
  }

  // Saves [address] and, if it is the default, un-defaults the others in the
  // same atomic batch. Reuses the id of an identical existing address so the
  // server never holds duplicates (checkout reads the address by id).
  Future<void> _save(String userId, AddressModel address) async {
    if (userId == 'guest' || userId.isEmpty) return;
    final cached = _localAddresses[userId] ?? const <AddressModel>[];
    final duplicate = cached
        .where((a) => a.id != address.id && _key(a) == _key(address))
        .firstOrNull;
    final toSave = duplicate != null ? address.copyWith(id: duplicate.id) : address;

    final batch = _firestore.batch();
    if (toSave.isDefault) {
      for (final a in cached) {
        if (a.id != toSave.id && a.isDefault) {
          batch.update(_addressRef(userId).doc(a.id), {'isDefault': false});
        }
      }
    }
    batch.set(_addressRef(userId).doc(toSave.id), toSave.toMap());
    await persistWrite(batch.commit);
  }

  Future<void> addAddress(String userId, AddressModel address) =>
      _save(userId, address);

  Future<void> updateAddress(String userId, AddressModel address) =>
      _save(userId, address);

  Future<void> deleteAddress(String userId, String addressId) async {
    if (userId == 'guest' || userId.isEmpty) return;
    await persistWrite(() => _addressRef(userId).doc(addressId).delete());
  }

  Future<void> setDefault(String userId, String addressId) async {
    if (userId == 'guest' || userId.isEmpty) return;
    final batch = _firestore.batch();
    for (final a in _localAddresses[userId] ?? const <AddressModel>[]) {
      batch.update(
          _addressRef(userId).doc(a.id), {'isDefault': a.id == addressId});
    }
    await persistWrite(batch.commit);
  }

  Future<void> setDefaultAddress(String userId, String addressId) =>
      setDefault(userId, addressId);

  Future<AddressModel?> getDefaultAddress(String userId) async {
    final list = getLocalAddresses(userId);
    return list.where((a) => a.isDefault).firstOrNull ?? list.firstOrNull;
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

