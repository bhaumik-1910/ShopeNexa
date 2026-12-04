import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_env.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/firestore_write.dart';
import '../models/address_model.dart';
import '../models/cart_item_model.dart';
import '../models/coupon_model.dart';
import '../models/order_model.dart';
import 'firestore_services.dart';
import 'order_service.dart';

final stripeCheckoutServiceProvider = Provider<StripeCheckoutService>((ref) {
  return StripeCheckoutService(
    functions: FirebaseFunctions.instanceFor(region: 'asia-south1'),
    firestore: FirebaseFirestore.instance,
    orderService: ref.watch(orderServiceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
});

class CheckoutSubmission {
  final String orderId;
  final bool confirmed;
  const CheckoutSubmission(this.orderId, {required this.confirmed});
}

/// Places orders through the `createCheckoutOrder` Cloud Function: orders,
/// prices, stock, coupons and payment status are decided on the server.
///
/// Business errors (out of stock, invalid coupon, cancelled payment) are
/// always reported to the user. The ONLY fallback is the development-only
/// [_clientCheckout], used when the function is not deployed at all
/// (`not-found`) and [AppEnv.clientCheckoutEnabled] is on (debug builds).
class StripeCheckoutService {
  final FirebaseFunctions functions;
  final FirebaseFirestore firestore;
  final OrderService orderService;
  final NotificationService notificationService;

  StripeCheckoutService({
    required this.functions,
    required this.firestore,
    required this.orderService,
    required this.notificationService,
  });

  Future<CheckoutSubmission> submit({
    required String requestId,
    required String addressId,
    required String paymentMethod,
    required List<CartItemModel> items,
    String? couponCode,
    String? userId,
    String? userEmail,
    String? userName,
    AddressModel? address,
    CouponModel? coupon,
  }) async {
    if (paymentMethod == 'stripe') {
      final isMobile = !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);
      if (!isMobile || AppEnv.stripePublishableKey.isEmpty) {
        throw const AppException(
            message: 'Card payments are not available on this device.');
      }
    }

    final Map<String, dynamic> result;
    try {
      final response =
          await functions.httpsCallable('createCheckoutOrder').call({
        'requestId': requestId,
        'addressId': addressId,
        'paymentMethod': paymentMethod,
        'couponCode': couponCode,
        'items': items
            .map((item) => {
                  'productId': item.productId,
                  'quantity': item.quantity,
                  'selectedSize': item.selectedSize,
                  'selectedColor': item.selectedColor,
                  'variantId': item.variantId,
                })
            .toList(),
      });
      result = Map<String, dynamic>.from(response.data as Map);
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found' && AppEnv.clientCheckoutEnabled) {
        debugPrint('⚠️ createCheckoutOrder is not deployed - using the '
            'development client checkout.');
        return _clientCheckout(
          requestId: requestId,
          items: items,
          paymentMethod: paymentMethod,
          userId: userId ?? '',
          userEmail: userEmail ?? '',
          userName: userName ?? 'Customer',
          address: address,
          coupon: coupon,
        );
      }
      // `not-found` / `unavailable` = the checkout function isn't deployed (or
      // the device is offline); show something a shopper can understand.
      final message = switch (e.code) {
        'not-found' =>
          'Checkout is temporarily unavailable. Please try again later.',
        'unavailable' || 'deadline-exceeded' =>
          'Could not reach the server. Check your internet and try again.',
        _ => e.message ?? 'Could not place your order. Please try again.',
      };
      throw AppException(
        message: message,
        code: e.code,
        originalError: e,
      );
    }

    final orderId = result['orderId'] as String;
    if (paymentMethod == 'cod') {
      return CheckoutSubmission(orderId, confirmed: true);
    }

    final secret = result['clientSecret'] as String?;
    if (secret == null || secret.isEmpty) {
      throw const AppException(
          message: 'Payment could not be prepared. Please retry.');
    }

    await _presentPaymentSheet(secret);

    // The webhook (not the client) marks the order paid.
    DocumentSnapshot<Map<String, dynamic>> order;
    try {
      order = await firestore
          .collection('orders')
          .doc(orderId)
          .snapshots()
          .firstWhere((snapshot) =>
              snapshot.data()?['paymentStatus'] == 'paid' ||
              snapshot.data()?['paymentStatus'] == 'failed' ||
              snapshot.data()?['paymentStatus'] == 'refunded')
          .timeout(const Duration(seconds: 30));
    } catch (_) {
      return CheckoutSubmission(orderId, confirmed: false);
    }
    if (order.data()?['paymentStatus'] != 'paid') {
      throw const AppException(
          message: 'Payment did not complete. Please try again.');
    }
    return CheckoutSubmission(orderId, confirmed: true);
  }

  Future<void> _presentPaymentSheet(String clientSecret) async {
    try {
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          merchantDisplayName: 'ShopNexa',
        ),
      );
      await Stripe.instance.presentPaymentSheet();
    } on StripeException catch (e) {
      if (e.error.code == FailureCode.Canceled) {
        throw const PaymentCancelledException();
      }
      throw AppException(
          message: e.error.localizedMessage ?? 'Payment failed.',
          originalError: e);
    }
  }

  /// DEVELOPMENT ONLY (see class docs). Creates the order from the app and,
  /// for card payments, a Stripe PaymentIntent with a TEST secret key supplied
  /// via --dart-define. Prices come from the cart and stock is not reserved,
  /// which is exactly why release builds never use this path.
  Future<CheckoutSubmission> _clientCheckout({
    required String requestId,
    required List<CartItemModel> items,
    required String paymentMethod,
    required String userId,
    required String userEmail,
    required String userName,
    required AddressModel? address,
    required CouponModel? coupon,
  }) async {
    if (address == null) {
      throw const AppException(message: 'Delivery address is required.');
    }
    if (userId.isEmpty || userId == 'guest') {
      throw const AppException(message: 'Please sign in to place an order.');
    }

    final summary =
        orderService.calculateOrderSummary(items: items, coupon: coupon);

    String? paymentId;
    if (paymentMethod == 'stripe') {
      const secretKey = AppEnv.stripeTestSecretKey;
      if (!secretKey.startsWith('sk_test_')) {
        throw const AppException(
            message: 'Card payments need a Stripe TEST key. Run the app with '
                '--dart-define-from-file=dart_defines.json');
      }
      try {
        final res = await Dio().post(
          'https://api.stripe.com/v1/payment_intents',
          options: Options(headers: {
            'Authorization': 'Bearer $secretKey',
            'Content-Type': 'application/x-www-form-urlencoded',
            'Idempotency-Key': 'dev_${userId}_$requestId',
          }),
          data: {
            'amount': (summary.totalAmount * 100).round(),
            'currency': 'inr',
            'automatic_payment_methods[enabled]': 'true',
            'description': 'ShopNexa order (dev)',
            if (userEmail.contains('@')) 'receipt_email': userEmail.trim(),
          },
        );
        paymentId = res.data['id'] as String?;
        final clientSecret = res.data['client_secret'] as String?;
        if (clientSecret == null || clientSecret.isEmpty) {
          throw const AppException(
              message: 'Failed to initialise the Stripe payment.');
        }
        await _presentPaymentSheet(clientSecret);
      } on DioException catch (e) {
        final data = e.response?.data;
        String? msg;
        if (data is Map && data['error'] is Map) {
          msg = (data['error'] as Map)['message']?.toString();
        }
        throw AppException(message: msg ?? 'Stripe error: ${e.message}');
      }
    }

    final now = DateTime.now();
    final orderId = '${userId}_$requestId';
    final order = OrderModel(
      id: orderId,
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      items: items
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
          .toList(),
      shippingAddress: address,
      subtotal: summary.subtotal,
      discount: summary.discount,
      couponDiscount: summary.couponDiscount,
      couponCode: summary.couponCode,
      tax: summary.tax,
      deliveryCharge: summary.deliveryCharge,
      totalAmount: summary.totalAmount,
      paymentMethod: paymentMethod,
      paymentStatus: paymentMethod == 'cod' ? 'pending' : 'paid',
      paymentId: paymentId,
      transactionId: paymentId,
      orderStatus: 'pending',
      createdAt: now,
      updatedAt: now,
      estimatedDelivery: now.add(const Duration(days: 7)),
      statusHistory: [
        OrderStatusHistory(
            status: 'pending', timestamp: now, note: 'Order placed'),
      ],
    );
    await persistWrite(
        () => firestore.collection('orders').doc(orderId).set(order.toMap()));

    notificationService.sendNotification(
      userId: userId,
      title: 'Order Confirmed! 🎉',
      body: 'Your order for ₹${summary.totalAmount.toStringAsFixed(0)} has been placed.',
      type: 'order',
      targetId: orderId,
    );
    return CheckoutSubmission(orderId, confirmed: true);
  }
}
