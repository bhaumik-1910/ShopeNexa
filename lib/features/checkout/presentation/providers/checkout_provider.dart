import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/services/order_service.dart';
import '../../../../data/services/stripe_checkout_service.dart';
import '../../../../data/services/firestore_services.dart';
import '../../../../data/models/order_model.dart';
import '../../../../data/models/cart_item_model.dart';
import '../../../../data/models/coupon_model.dart';
import '../../../../data/models/address_model.dart';
import '../../../../core/errors/app_exception.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

// User orders
final userOrdersProvider =
    StreamProvider.family<List<OrderModel>, String>((ref, status) {
  final localUser = ref.watch(localUserSessionProvider);
  User? fbUser;
  try {
    fbUser = FirebaseAuth.instance.currentUser;
  } catch (_) {}

  final userId = (localUser != null && localUser.uid.isNotEmpty)
      ? localUser.uid
      : (fbUser?.uid ?? 'guest');
  final userEmail = (localUser != null && localUser.email.isNotEmpty)
      ? localUser.email
      : (fbUser?.email ?? '');

  if (userId == 'guest' && userEmail.isEmpty) {
    return Stream.value(<OrderModel>[]);
  }

  return ref.watch(orderServiceProvider).streamUserOrders(
        userId,
        status: status == 'all' ? null : status,
        userEmail: userEmail,
      );
});

// Single order stream
final orderStreamProvider =
    StreamProvider.family<OrderModel?, String>((ref, orderId) {
  return ref.read(orderServiceProvider).streamOrder(orderId);
});

// Addresses (strictly isolated per user)
final addressesProvider = StreamProvider<List<AddressModel>>((ref) {
  final localUser = ref.watch(localUserSessionProvider);
  String uid = 'guest';
  if (localUser != null && localUser.uid.isNotEmpty) {
    uid = localUser.uid;
  } else {
    try {
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null && fbUser.uid.isNotEmpty) {
        uid = fbUser.uid;
      }
    } catch (_) {}
  }

  if (uid == 'guest') {
    return Stream.value(<AddressModel>[]);
  }
  return ref.watch(addressServiceProvider).streamAddresses(uid);
});

// Checkout state
class CheckoutState {
  final AddressModel? selectedAddress;
  final CouponModel? appliedCoupon;
  final String paymentMethod;
  final bool isLoading;
  final String? error;

  const CheckoutState({
    this.selectedAddress,
    this.appliedCoupon,
    this.paymentMethod = 'cod',
    this.isLoading = false,
    this.error,
  });

  CheckoutState copyWith({
    AddressModel? selectedAddress,
    CouponModel? appliedCoupon,
    String? paymentMethod,
    bool? isLoading,
    String? error,
    bool clearCoupon = false,
    bool clearError = false,
  }) {
    return CheckoutState(
      selectedAddress: selectedAddress ?? this.selectedAddress,
      appliedCoupon: clearCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  final StripeCheckoutService _stripeCheckoutService;
  final CouponService _couponService;
  String? _requestId;
  String? _requestFingerprint;

  CheckoutNotifier(this._stripeCheckoutService, this._couponService)
      : super(const CheckoutState());

  void setAddress(AddressModel address) {
    state = state.copyWith(selectedAddress: address);
  }

  void setPaymentMethod(String method) {
    state = state.copyWith(paymentMethod: method);
  }

  Future<bool> applyCoupon(
      String code, double orderAmount, String userId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final coupon = await _couponService.validateCoupon(code, orderAmount);
      state = state.copyWith(appliedCoupon: coupon, isLoading: false);
      return true;
    } catch (e) {
      final message = e is AppException ? e.message : 'Invalid coupon code';
      state = state.copyWith(isLoading: false, error: message);
      return false;
    }
  }

  void removeCoupon() {
    state = state.copyWith(clearCoupon: true);
  }

  Future<CheckoutSubmission> placeOrder({
    required String userId,
    required List<CartItemModel> cartItems,
    String? userEmail,
    String? userName,
  }) async {
    if (state.selectedAddress == null) {
      throw const ValidationException('Please select a delivery address');
    }

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final fingerprint = [
        userId,
        state.selectedAddress!.id,
        state.paymentMethod,
        state.appliedCoupon?.code ?? '',
        ...cartItems.map((item) =>
            '${item.productId}:${item.quantity}:${item.selectedSize}:${item.selectedColor}:${item.variantId}'),
      ].join('|');
      if (_requestFingerprint != fingerprint) {
        _requestId = const Uuid().v4();
        _requestFingerprint = fingerprint;
      }
      final submission = await _stripeCheckoutService.submit(
        requestId: _requestId!,
        addressId: state.selectedAddress!.id,
        paymentMethod: state.paymentMethod,
        couponCode: state.appliedCoupon?.code,
        items: cartItems,
        userId: userId,
        userEmail: userEmail,
        userName: userName,
        address: state.selectedAddress,
        coupon: state.appliedCoupon,
      );
      _requestId = null;
      _requestFingerprint = null;
      state = const CheckoutState(); // Reset
      return submission;
    } catch (e) {
      // Keep the request id when the user only dismissed the payment sheet so
      // the retry reuses the same pending order + PaymentIntent (the server
      // keys both on this id) instead of leaving an orphan order behind.
      if (e is! PaymentCancelledException) {
        _requestId = null;
        _requestFingerprint = null;
      }
      final message = e is AppException ? e.message : e.toString();
      state = state.copyWith(isLoading: false, error: message);
      rethrow;
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final checkoutProvider =
    StateNotifierProvider<CheckoutNotifier, CheckoutState>((ref) {
  return CheckoutNotifier(
    ref.read(stripeCheckoutServiceProvider),
    ref.read(couponServiceProvider),
  );
});
