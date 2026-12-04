import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_env.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/firestore_write.dart';
import '../../data/models/order_model.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/coupon_model.dart';
import 'firestore_services.dart';

final orderServiceProvider = Provider<OrderService>((ref) {
  NotificationService? notificationService;
  try {
    notificationService = ref.watch(notificationServiceProvider);
  } catch (_) {}
  return OrderService(
    firestore: FirebaseFirestore.instance,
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

/// Reads orders from Firestore (the single source of truth) and lets admins
/// update them. Orders are *created* only by the `createCheckoutOrder` Cloud
/// Function; there is no client-side order creation.
class OrderService {
  final FirebaseFirestore _firestore;
  final NotificationService? _notificationService;

  /// In-memory only (never persisted): last orders seen from Firestore. Used
  /// as an instant fallback if a stream errors, and by the support chat.
  final Map<String, OrderModel> _localOrders = {};

  OrderService({
    required FirebaseFirestore firestore,
    NotificationService? notificationService,
  })  : _firestore = firestore,
        _notificationService = notificationService;

  List<OrderModel> getLocalOrders() => _localOrders.values.toList();

  CollectionReference get _ordersRef =>
      _firestore.collection(AppConstants.ordersCollection);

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

  OrderModel _parse(DocumentSnapshot doc) {
    final order =
        OrderModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
    _localOrders[order.id] = order;
    return order;
  }

  // Display-only estimate for the cart/checkout screens. The amount actually
  // charged is computed by the Cloud Function using the same constants.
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
        taxableAmount >= AppConstants.freeDeliveryThreshold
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

  // Stream a user's orders. Firestore is authoritative: orders that no longer
  // exist server-side disappear instead of lingering from a local cache.
  Stream<List<OrderModel>> streamUserOrders(
    String userId, {
    String? status,
    String? userEmail,
  }) {
    if (userId == 'guest' || userId.isEmpty) {
      return Stream.value(<OrderModel>[]);
    }

    List<OrderModel> cached() => _filterAndSortOrders(
        _localOrders.values.where((o) => o.userId == userId).toList(), status);

    return _ordersRef
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) => _filterAndSortOrders(
            snapshot.docs.map(_parse).toList(), status))
        .handleError((_) => cached());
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

  // Stream a single order (tracking). Cancelling the subscription cancels the
  // Firestore listener (the old implementation leaked one per call).
  Stream<OrderModel?> streamOrder(String orderId) async* {
    yield _localOrders[orderId];
    yield* _ordersRef
        .doc(orderId)
        .snapshots()
        .where((doc) => doc.exists && doc.data() != null)
        .map<OrderModel?>(_parse);
  }

  // Get all orders (admin)
  Stream<List<OrderModel>> streamAllOrders({
    String? status,
    int limit = 50,
  }) {
    return _ordersRef.snapshots().map((snapshot) {
      return _filterAndSortOrders(snapshot.docs.map(_parse).toList(), status)
          .take(limit)
          .toList();
    }).handleError((_) {
      return _filterAndSortOrders(_localOrders.values.toList(), status)
          .take(limit)
          .toList();
    });
  }

  // Update order status (Admin). Throws if the write is rejected.
  Future<void> updateOrderStatus({
    required String orderId,
    required String newStatus,
    String? note,
    String? trackingNumber,
    String? courierName,
  }) async {
    if (newStatus == AppConstants.statusCancelled) {
      await cancelOrder(orderId, note ?? 'Cancelled by administrator');
      return;
    }
    final now = DateTime.now();
    final historyEntry = OrderStatusHistory(
      status: newStatus,
      timestamp: now,
      note: note ?? 'Order status updated to ${newStatus.replaceAll('_', ' ')}',
    );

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
    // Only cash-on-delivery orders become "paid" on delivery; online orders
    // are already marked paid by the Stripe webhook.
    var existing = _localOrders[orderId];
    if (existing == null) {
      try {
        final doc = await _ordersRef.doc(orderId).get();
        if (doc.exists) existing = _parse(doc);
      } catch (_) {}
    }
    if (newStatus == AppConstants.statusDelivered &&
        existing?.paymentMethod == AppConstants.paymentCOD) {
      updates['paymentStatus'] = AppConstants.paymentPaid;
    }

    await persistWrite(() => _ordersRef.doc(orderId).update(updates));

    final userId = existing?.userId;
    if (userId != null && userId.isNotEmpty && userId != 'guest') {
      final statusDisplay = newStatus.replaceAll('_', ' ').toUpperCase();
      // Persisted for the customer; deliberately NOT shown as a local
      // notification here because this device belongs to the admin.
      unawaited(_notificationService?.sendNotification(
        userId: userId,
        title: 'Order $statusDisplay ${_getStatusEmoji(newStatus)}',
        body:
            'Your order is now ${newStatus.replaceAll('_', ' ')}.',
        type: 'order',
        targetId: orderId,
      ));
    }
  }

  // Update tracking number (Admin)
  Future<void> updateTrackingNumber(String orderId, String trackingNumber,
      {String? courierName}) async {
    final updates = <String, dynamic>{
      'trackingNumber': trackingNumber,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    };
    if (courierName != null && courierName.isNotEmpty) {
      updates['courierName'] = courierName;
    }
    await persistWrite(() => _ordersRef.doc(orderId).update(updates));
  }

  // Cancel order (customer or admin) via the server, which also refunds
  // Stripe payments and restores stock/coupon usage.
  Future<void> cancelOrder(String orderId, String reason) async {
    try {
      await FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable('cancelCheckoutOrder')
          .call({'orderId': orderId, 'reason': reason});
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found' && AppEnv.clientCheckoutEnabled) {
        // Development fallback (function not deployed): cancel directly. No
        // refund/stock restore happens in this mode.
        final now = DateTime.now();
        await persistWrite(() => _ordersRef.doc(orderId).update({
              'orderStatus': AppConstants.statusCancelled,
              'cancellationReason': reason,
              'updatedAt': Timestamp.fromDate(now),
              'statusHistory': FieldValue.arrayUnion([
                OrderStatusHistory(
                        status: AppConstants.statusCancelled,
                        timestamp: now,
                        note: reason)
                    .toMap()
              ]),
            }));
        return;
      }
      throw AppException(
        message: e.message ?? 'Could not cancel this order. Please try again.',
        code: e.code,
        originalError: e,
      );
    }
  }
}
