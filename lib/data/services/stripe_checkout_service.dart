import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/app_env.dart';
import '../../core/errors/app_exception.dart';
import '../models/cart_item_model.dart';
import '../models/address_model.dart';
import '../models/coupon_model.dart';
import 'order_service.dart';

final stripeCheckoutServiceProvider = Provider<StripeCheckoutService>((ref) {
  final orderService = ref.watch(orderServiceProvider);
  return StripeCheckoutService(
    functions: FirebaseFunctions.instanceFor(region: 'asia-south1'),
    firestore: FirebaseFirestore.instance,
    orderService: orderService,
  );
});

class CheckoutSubmission {
  final String orderId;
  final bool confirmed;
  const CheckoutSubmission(this.orderId, {required this.confirmed});
}

class StripeCheckoutService {
  final FirebaseFunctions functions;
  final FirebaseFirestore firestore;
  final OrderService orderService;

  StripeCheckoutService({
    required this.functions,
    required this.firestore,
    required this.orderService,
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
    final isMobile = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final publishableKey = AppEnv.stripePublishableKey;
    if (paymentMethod == 'stripe' && (!isMobile || publishableKey.isEmpty)) {
      throw StateError('Stripe is not configured for this device.');
    }

    // 1. Try Cloud Functions first (if deployed on Firebase Blaze plan)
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
      final result = Map<String, dynamic>.from(response.data as Map);
      final orderId = result['orderId'] as String;
      if (paymentMethod == 'cod') {
        return CheckoutSubmission(orderId, confirmed: true);
      }

      final secret = result['clientSecret'] as String?;
      if (secret == null || secret.isEmpty) {
        throw StateError('Payment could not be prepared. Please retry.');
      }
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: secret,
          merchantDisplayName: 'ShopNexa',
        ),
      );
      await Stripe.instance.presentPaymentSheet();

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
      final status = order.data()?['paymentStatus'];
      if (status != 'paid') {
        throw StateError('Payment did not complete. Please try again.');
      }
      return CheckoutSubmission(orderId, confirmed: true);
    } catch (e) {
      debugPrint('⚠️ Cloud Functions checkout bypassed or offline: $e');
      // 2. Seamless fallback for Spark (free) plan or offline mode
      return _executeDirectCheckout(
        items: items,
        paymentMethod: paymentMethod,
        userId: userId ?? 'guest',
        userEmail: userEmail ?? '',
        userName: userName ?? 'Customer',
        shippingAddress: address,
        coupon: coupon,
      );
    }
  }

  Future<CheckoutSubmission> _executeDirectCheckout({
    required List<CartItemModel> items,
    required String paymentMethod,
    required String userId,
    required String userEmail,
    required String userName,
    AddressModel? shippingAddress,
    CouponModel? coupon,
  }) async {
    if (shippingAddress == null) {
      throw StateError('Delivery address is required.');
    }

    final summary =
        orderService.calculateOrderSummary(items: items, coupon: coupon);

    String? paymentId;
    String? transactionId;

    if (paymentMethod == 'stripe') {
      const testSecretKey =
          'sk_test_51Ud190PDthNXKEWEaRWjAJizXzDbzBMFALkCuQ2GEFx0iaOonqJ2jW3yI0Ny3zBuZ0YVwylI8HtQldrtMr471KfD003XWOUaDF';
      final dio = Dio();
      final amountInPaise = (summary.totalAmount * 100).round();

      final encodedBody = [
        'amount=$amountInPaise',
        'currency=inr',
        'automatic_payment_methods[enabled]=true',
        'description=${Uri.encodeComponent('ShopNexa Order')}',
        if (userEmail.isNotEmpty && userEmail.contains('@'))
          'receipt_email=${Uri.encodeComponent(userEmail.trim())}',
      ].join('&');

      try {
        final res = await dio.post(
          'https://api.stripe.com/v1/payment_intents',
          options: Options(
            headers: {
              'Authorization': 'Bearer $testSecretKey',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
          ),
          data: encodedBody,
        );

        final clientSecret = res.data['client_secret'] as String?;
        paymentId = res.data['id'] as String?;
        transactionId = paymentId;

        if (clientSecret == null || clientSecret.isEmpty) {
          throw const AppException(
              message: 'Failed to initialize Stripe PaymentIntent.');
        }

        await Stripe.instance.initPaymentSheet(
          paymentSheetParameters: SetupPaymentSheetParameters(
            paymentIntentClientSecret: clientSecret,
            merchantDisplayName: 'ShopNexa',
          ),
        );

        await Stripe.instance.presentPaymentSheet();
      } on StripeException catch (e) {
        if (e.error.code == FailureCode.Canceled) {
          throw const AppException(message: 'Payment was cancelled.');
        }
        throw AppException(
            message: e.error.localizedMessage ?? 'Payment failed.');
      } on DioException catch (e) {
        final errorMsg = e.response?.data is Map
            ? e.response?.data?['error']?['message']
            : null;
        throw AppException(message: errorMsg ?? 'Stripe error: ${e.message}');
      }
    }

    final orderId = await orderService.createOrder(
      userId: userId,
      userEmail: userEmail,
      userName: userName,
      cartItems: items,
      shippingAddress: shippingAddress,
      paymentMethod: paymentMethod,
      coupon: coupon,
      paymentId: paymentId,
      transactionId: transactionId,
    );

    return CheckoutSubmission(orderId, confirmed: true);
  }
}
