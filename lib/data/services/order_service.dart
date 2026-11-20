import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/local_storage_service.dart';
import '../../core/services/app_notification_service.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/order_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/address_model.dart';
import '../../data/models/coupon_model.dart';
import 'firestore_services.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  LocalStorageService? storage;
  try {
    storage = ref.watch(localStorageServiceProvider);
  } catch (_) {}
  NotificationService? notificationService;
  try {
    notificationService = ref.watch(notificationServiceProvider);
  } catch (_) {}
  return OrderService(
    firestore: FirebaseFirestore.instance,
    storage: storage,
    notificationService: notificationService,
  );
});

class OrderSummary {
  final double subtotal;
  final double discount;
  final double couponDiscount;
  final String? couponCode;
  final double tax;
  final double deliveryCharge;
  final double totalAmount;

  const OrderSummary({
    required this.subtotal,
    required this.discount,
    required this.couponDiscount,
    this.couponCode,
    required this.tax,
    required this.deliveryCharge,
    required this.totalAmount,
  });

  double get savings => discount + couponDiscount;
}

class OrderService {
  final FirebaseFirestore _firestore;
  final LocalStorageService? _storage;
  final _uuid = const Uuid();

  final Map<String, OrderModel> _localOrders = {};
  final Map<String, List<OrderModel>> _localUserOrders = {};
  final Map<String, StreamController<OrderModel?>> _orderControllers = {};

  StreamController<OrderModel?> _getOrderController(String orderId) {
    return _orderControllers.putIfAbsent(
        orderId, () => StreamController<OrderModel?>.broadcast());
  }

  void _notifyOrder(String orderId, OrderModel? order) {
    if (order != null) {
      _localOrders[orderId] = order;
      _storage?.saveOrder(order);
    }
    if (_orderControllers.containsKey(orderId)) {
      _getOrderController(orderId).add(order);
    }
  }

  final NotificationService? _notificationService;

  OrderService({
    required FirebaseFirestore firestore,
    LocalStorageService? storage,
    NotificationService? notificationService,
  })  : _firestore = firestore,
        _storage = storage,
        _notificationService = notificationService {
    _initLocalOrders();
  }

  void _sendOrderNotification({
    required String userId,
    required String orderId,
    required String title,
    required String body,
    required String status,
  }) {
    // 1. Show native device heads-up local notification immediately
    AppNotificationService.instance.showLocalNotification(
      title: title,
      body: body,
      payload: jsonEncode({
        'type': 'order',
        'targetId': orderId,
        'orderId': orderId,
      }),
    );

    // 2. Persist to Firestore notifications subcollection if user is valid
    if (userId.isNotEmpty && userId != 'guest') {
      _notificationService?.sendNotification(
        userId: userId,
        title: title,
        body: body,
        type: 'order',
        targetId: orderId,
      );
    }
  }

  String _getStatusEmoji(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return '✅';
      case 'packed':
        return '📦';
      case 'shipped':
        return '🚚';
      case 'out_for_delivery':
        return '🛵';
      case 'delivered':
        return '🎁';
      case 'cancelled':
        return '❌';
      case 'returned':
        return '↩️';
      default:
        return '🔔';
    }
  }

  void _initLocalOrders() {
    if (_storage != null) {
      final saved = _storage.getSavedOrders();
      for (final o in saved) {
        _localOrders[o.id] = o;
        _localUserOrders.putIfAbsent(o.userId, () => []).add(o);
        if (o.userEmail.isNotEmpty) {
          _localUserOrders.putIfAbsent(o.userEmail, () => []).add(o);
        }
      }
    }
  }

  List<OrderModel> getLocalOrders() => _localOrders.values.toList();

  CollectionReference get _ordersRef =>
      _firestore.collection(AppConstants.ordersCollection);

  CollectionReference _productsRef() =>
      _firestore.collection(AppConstants.productsCollection);

  // Calculate order summary
  OrderSummary calculateOrderSummary({
    required List<CartItemModel> items,
    CouponModel? coupon,
  }) {
    final subtotal = items.fold(0.0, (acc, item) => acc + item.subtotal);
    final originalTotal = items.fold(
        0.0, (acc, item) => acc + (item.originalPrice * item.quantity));
    final discount = originalTotal - subtotal;

    final couponDiscount =
        coupon != null ? coupon.calculateDiscount(subtotal) : 0.0;

    final taxableAmount = subtotal - couponDiscount;
    final tax = taxableAmount * (AppConstants.defaultTaxRate / 100);

    final deliveryCharge =
        (subtotal - couponDiscount) >= AppConstants.freeDeliveryThreshold
            ? 0.0
            : AppConstants.defaultDeliveryCharge;

    final totalAmount = taxableAmount + tax + deliveryCharge;

    return OrderSummary(
      subtotal: subtotal,
      discount: discount,
      couponDiscount: couponDiscount,
      couponCode: coupon?.code,
      tax: tax,
      deliveryCharge: deliveryCharge,
      totalAmount: totalAmount,
    );
  }

  // Create Order (persisted to Firestore and local storage)
  Future<String> createOrder({
    required String userId,
    required String userEmail,
    required String userName,
    required List<CartItemModel> cartItems,
    required AddressModel shippingAddress,
    required String paymentMethod,
    CouponModel? coupon,
    String? paymentId,
    String? transactionId,
  }) async {
    final orderId =
        _uuid.v4().replaceAll('-', '').substring(0, 20).toUpperCase();
    final summary = calculateOrderSummary(items: cartItems, coupon: coupon);

    final orderItems = cartItems
        .map((item) => OrderItemModel(
              productId: item.productId,
              productName: item.productName,
              productImage: item.productImage,
              price: item.price,
              originalPrice: item.originalPrice,
              quantity: item.quantity,
              selectedSize: item.selectedSize,
              selectedColor: item.selectedColor,
              variantId: item.variantId,
              categoryId: '',
              isReviewed: false,
            ))
        .toList();

    final order = OrderModel(
      id: orderId,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      items: orderItems,
      shippingAddress: shippingAddress,
      subtotal: summary.subtotal,
      discount: summary.discount,
      couponDiscount: summary.couponDiscount,
      couponCode: summary.couponCode,
      tax: summary.tax,
      deliveryCharge: summary.deliveryCharge,
      totalAmount: summary.totalAmount,
      paymentMethod: paymentMethod,
      paymentStatus: paymentMethod == AppConstants.paymentCOD
          ? AppConstants.paymentPending
          : AppConstants.paymentPaid,
      paymentId: paymentId,
      transactionId: transactionId,
      orderStatus: AppConstants.statusPending,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      estimatedDelivery: DateTime.now().add(const Duration(days: 7)),
      statusHistory: [
        OrderStatusHistory(
          status: AppConstants.statusPending,
          timestamp: DateTime.now(),
          note: 'Order placed',
        ),
      ],
    );

    // 1. Save locally and in memory first (instant, guaranteed)
    _localOrders[orderId] = order;
    _localUserOrders.putIfAbsent(userId, () => []).insert(0, order);
    if (userEmail.isNotEmpty) {
      _localUserOrders.putIfAbsent(userEmail, () => []).insert(0, order);
    }
    _storage?.saveOrder(order);

    // 2. Direct write to Firebase Firestore in orders collection (background, non-blocking)
    _ordersRef
        .doc(orderId)
        .set(order.toMap())
        .timeout(const Duration(seconds: 2))
        .catchError((_) {});

    // 3. Also write to user subcollection if registered (background, non-blocking)
    if (userId != 'guest') {
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.ordersCollection)
          .doc(orderId)
          .set(order.toMap())
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }

    // 4. Update stock in background (best effort, never blocks order completion)
    for (final item in cartItems) {
      _productsRef()
          .doc(item.productId)
          .update({'stock': FieldValue.increment(-item.quantity)})
          .timeout(const Duration(seconds: 2))
          .catchError((_) {});
    }

    // 5. Dynamic Notification: Order Placed
    _sendOrderNotification(
      userId: userId,
      orderId: orderId,
      title: 'Order Confirmed! 🎉',
      body:
          'Order #${AppFormatters.formatOrderId(orderId)} for ${AppFormatters.formatCurrency(summary.totalAmount)} has been placed successfully.',
      status: AppConstants.statusPending,
    );

    return orderId;
  }

  // Stream user orders (real-time, local-first with Firestore sync)
  Stream<List<OrderModel>> streamUserOrders(
    String userId, {
    String? status,
    String? userEmail,
  }) {
    if ((userId == 'guest' || userId.isEmpty) &&
        (userEmail == null || userEmail.isEmpty)) {
      return Stream.value(<OrderModel>[]);
    }

    List<OrderModel> getLocalFiltered() {
      final Set<String> seen = {};
      final List<OrderModel> res = [];
      final candidates = [
        ...(_localUserOrders[userId] ?? []),
        if (userEmail != null && userEmail.isNotEmpty)
          ...(_localUserOrders[userEmail] ?? []),
        ...(_storage?.getSavedOrders(userId) ?? []),
      ];
      for (final o in candidates) {
        final matchUser = (userId != 'guest' && o.userId == userId) ||
            (userEmail != null &&
                userEmail.isNotEmpty &&
                o.userEmail == userEmail);
        if (matchUser && !seen.contains(o.id)) {
          seen.add(o.id);
          res.add(o);
        }
      }
      return _filterAndSortOrders(res, status);
    }

    try {
      Query query = _ordersRef;
      if (userId != 'guest' && userId.isNotEmpty) {
        query = query.where('userId', isEqualTo: userId);
      } else if (userEmail != null && userEmail.isNotEmpty) {
        query = query.where('userEmail', isEqualTo: userEmail);
      } else {
        return Stream.value(<OrderModel>[]);
      }

      return query.snapshots().map((snapshot) {
        final firestoreList = snapshot.docs
            .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>,
                id: doc.id))
            .where((o) =>
                (userId != 'guest' && o.userId == userId) ||
                (userEmail != null &&
                    userEmail.isNotEmpty &&
                    o.userEmail == userEmail))
            .toList();

        final localList = getLocalFiltered();
        final Map<String, OrderModel> allMap = {};

        // Local orders first
        for (final o in localList) {
          allMap[o.id] = o;
        }
        // Firestore orders override/augment
        for (final o in firestoreList) {
          allMap[o.id] = o;
          _localUserOrders.putIfAbsent(o.userId, () => []).add(o);
          _storage?.saveOrder(o);
        }

        return _filterAndSortOrders(allMap.values.toList(), status);
      }).handleError((_) => getLocalFiltered());
    } catch (_) {
      return Stream.value(getLocalFiltered());
    }
  }

  List<OrderModel> _filterAndSortOrders(List<OrderModel> list, String? status) {
    var filtered = list;
    if (status != null && status != 'all') {
      final s = status.toLowerCase();
      if (s == 'active') {
        filtered = list
            .where((o) => [
                  AppConstants.statusPending,
                  AppConstants.statusConfirmed,
                  AppConstants.statusPacked,
                  AppConstants.statusShipped,
                  AppConstants.statusOutForDelivery,
                ].contains(o.orderStatus.toLowerCase()))
            .toList();
      } else if (s == 'delivered') {
        filtered = list
            .where((o) => [
                  AppConstants.statusDelivered,
                  AppConstants.statusReturned,
                ].contains(o.orderStatus.toLowerCase()))
            .toList();
      } else if (s == 'cancelled') {
        filtered = list
            .where((o) =>
                o.orderStatus.toLowerCase() == AppConstants.statusCancelled)
            .toList();
      } else {
        filtered = list.where((o) => o.orderStatus.toLowerCase() == s).toList();
      }
    }
    final sorted = List<OrderModel>.from(filtered);
    sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sorted;
  }

  // Stream single order (for tracking, real-time reactive)
  Stream<OrderModel?> streamOrder(String orderId) async* {
    OrderModel? local = _localOrders[orderId];
    if (local == null && _storage != null) {
      final saved = _storage.getSavedOrders();
      final idx = saved.indexWhere((o) => o.id == orderId);
      if (idx >= 0) local = saved[idx];
    }
    yield local;

    _ordersRef.doc(orderId).snapshots().listen((doc) {
      if (doc.exists && doc.data() != null) {
        final o =
            OrderModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
        _localOrders[orderId] = o;
        _storage?.saveOrder(o);
        _notifyOrder(orderId, o);
      }
    }, onError: (_) {});

    yield* _getOrderController(orderId).stream;
  }

  // Get all orders (admin)
  Stream<List<OrderModel>> streamAllOrders({
    String? status,
    int limit = 50,
  }) {
    return _ordersRef.snapshots().map((snapshot) {
      final firestoreList = snapshot.docs
          .map((doc) => OrderModel.fromMap(doc.data() as Map<String, dynamic>,
              id: doc.id))
          .toList();

      final Map<String, OrderModel> allMap = {};
      for (final o in _localOrders.values) {
        allMap[o.id] = o;
      }
      if (_storage != null) {
        for (final o in _storage.getSavedOrders()) {
          allMap[o.id] = o;
        }
      }
      for (final o in firestoreList) {
        allMap[o.id] = o;
      }
      return _filterAndSortOrders(allMap.values.toList(), status)
          .take(limit)
          .toList();
    }).handleError((_) {
      return _filterAndSortOrders(_localOrders.values.toList(), status)
          .take(limit)
          .toList();
    });
  }

  // Update order status (Admin)
  Future<void> updateOrderStatus({
    required String orderId,
    required String newStatus,
    String? note,
    String? trackingNumber,
    String? courierName,
  }) async {
    if (newStatus == AppConstants.statusCancelled) {
      await FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable('cancelCheckoutOrder')
          .call({
        'orderId': orderId,
        'reason': note ?? 'Cancelled by administrator'
      });
      return;
    }
    final now = DateTime.now();
    final defaultNote =
        note ?? 'Order status updated to ${newStatus.replaceAll('_', ' ')}';
    final historyEntry = OrderStatusHistory(
      status: newStatus,
      timestamp: now,
      note: defaultNote,
    );

    // 1. Immediately update local cache & storage so UI updates in 0ms
    OrderModel? updated;
    final existing = _localOrders[orderId] ??
        _storage?.getSavedOrders().where((o) => o.id == orderId).firstOrNull;

    if (existing != null) {
      final newHistory = List<OrderStatusHistory>.from(existing.statusHistory)
        ..removeWhere((h) => h.status == newStatus)
        ..add(historyEntry);

      updated = existing.copyWith(
        orderStatus: newStatus,
        paymentStatus: newStatus == AppConstants.statusDelivered
            ? AppConstants.paymentPaid
            : existing.paymentStatus,
        updatedAt: now,
        statusHistory: newHistory,
        trackingNumber: trackingNumber ?? existing.trackingNumber,
        courierName: courierName ?? existing.courierName,
      );
      _localOrders[orderId] = updated;
      _storage?.saveOrder(updated);
      _notifyOrder(orderId, updated);
    }

    // 2. Direct Firestore update with merge so it never throws not-found
    final updates = <String, dynamic>{
      'orderStatus': newStatus,
      'updatedAt': Timestamp.fromDate(now),
      'statusHistory': FieldValue.arrayUnion([historyEntry.toMap()]),
    };
    if (trackingNumber != null && trackingNumber.isNotEmpty) {
      updates['trackingNumber'] = trackingNumber;
    }
    if (courierName != null && courierName.isNotEmpty) {
      updates['courierName'] = courierName;
    }
    if (newStatus == AppConstants.statusDelivered) {
      updates['paymentStatus'] = AppConstants.paymentPaid;
    }

    _ordersRef
        .doc(orderId)
        .set(updates, SetOptions(merge: true))
        .timeout(const Duration(seconds: 3))
        .catchError((_) {});

    if (existing != null && existing.userId != 'guest') {
      _firestore
          .collection(AppConstants.usersCollection)
          .doc(existing.userId)
          .collection(AppConstants.ordersCollection)
          .doc(orderId)
          .set(updates, SetOptions(merge: true))
          .timeout(const Duration(seconds: 3))
          .catchError((_) {});
    }

    // Dynamic Notification: Status Updated
    final statusDisplay = newStatus.replaceAll('_', ' ').toUpperCase();
    final emoji = _getStatusEmoji(newStatus);
    _sendOrderNotification(
      userId: existing?.userId ?? '',
      orderId: orderId,
      title: 'Order $statusDisplay $emoji',
      body:
          'Your order #${AppFormatters.formatOrderId(orderId)} is now ${newStatus.replaceAll('_', ' ')}.',
      status: newStatus,
    );
  }

  // Update tracking number (Admin)
  Future<void> updateTrackingNumber(String orderId, String trackingNumber,
      {String? courierName}) async {
    final now = DateTime.now();
    final existing = _localOrders[orderId];
    if (existing != null) {
      final updated = existing.copyWith(
        trackingNumber: trackingNumber,
        courierName: courierName ?? existing.courierName,
        updatedAt: now,
      );
      _localOrders[orderId] = updated;
      _storage?.saveOrder(updated);
      _notifyOrder(orderId, updated);
    }

    final updates = <String, dynamic>{
      'trackingNumber': trackingNumber,
      'updatedAt': Timestamp.fromDate(now),
    };
    if (courierName != null && courierName.isNotEmpty) {
      updates['courierName'] = courierName;
    }

    _ordersRef
        .doc(orderId)
        .set(updates, SetOptions(merge: true))
        .timeout(const Duration(seconds: 3))
        .catchError((_) {});
  }

  // Cancel order (user)
  Future<void> cancelOrder(String orderId, String reason) async {
    await FirebaseFunctions.instanceFor(region: 'asia-south1')
        .httpsCallable('cancelCheckoutOrder')
        .call({'orderId': orderId, 'reason': reason});
  }

  // Request return
  Future<void> requestReturn(String orderId, String reason) async {
    try {
      await _ordersRef.doc(orderId).update({
        'orderStatus': AppConstants.statusReturned,
        'returnReason': reason,
        'updatedAt': FieldValue.serverTimestamp(),
        'statusHistory': FieldValue.arrayUnion([
          OrderStatusHistory(
            status: AppConstants.statusReturned,
            timestamp: DateTime.now(),
            note: reason,
          ).toMap(),
        ]),
      });

      if (_localOrders.containsKey(orderId)) {
        final updated = _localOrders[orderId]!.copyWith(
          orderStatus: AppConstants.statusReturned,
          returnReason: reason,
        );
        _localOrders[orderId] = updated;
        _storage?.saveOrder(updated);
      }
    } on FirebaseException catch (e) {
      throw AppException.fromFirestore(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }
}
