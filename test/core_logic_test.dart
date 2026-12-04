import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopnexa/core/constants/app_constants.dart';
import 'package:shopnexa/core/errors/app_exception.dart';
import 'package:shopnexa/core/utils/firestore_write.dart';
import 'package:shopnexa/data/models/coupon_model.dart';

CouponModel coupon({
  String type = 'percentage',
  double value = 10,
  double min = 0,
  double? max,
}) =>
    CouponModel(
      id: 'c1',
      code: 'SAVE',
      description: '',
      discountType: type,
      discountValue: value,
      minimumOrderAmount: min,
      maximumDiscount: max,
      startDate: DateTime(2020),
      expiryDate: DateTime(2100),
      usageLimit: 10,
      createdAt: DateTime(2020),
    );

void main() {
  group('persistWrite', () {
    test('completes when the write succeeds', () async {
      var ran = false;
      await persistWrite(() async => ran = true);
      expect(ran, isTrue);
    });

    test('treats a timeout as "queued offline", not a failure', () async {
      await persistWrite(
        () => Completer<void>().future, // never completes (offline)
        timeout: const Duration(milliseconds: 20),
      );
    });

    test('surfaces permission-denied instead of swallowing it', () async {
      expect(
        () => persistWrite(() => throw FirebaseException(
            plugin: 'cloud_firestore', code: 'permission-denied')),
        throwsA(isA<AppException>()
            .having((e) => e.code, 'code', 'permission-denied')),
      );
    });
  });

  group('CouponModel.calculateDiscount', () {
    test('flat coupons are a fixed amount capped at the order total', () {
      expect(coupon(type: 'flat', value: 100).calculateDiscount(500), 100);
      expect(coupon(type: 'flat', value: 999).calculateDiscount(500), 500);
    });

    test('percentage respects the maximum discount and minimum order', () {
      expect(coupon(value: 50, max: 100).calculateDiscount(1000), 100);
      expect(coupon(min: 500).calculateDiscount(400), 0);
    });
  });

  group('AppException.fromException', () {
    test('does not mistake any text containing "10" for a Google error', () {
      final e = AppException.fromException(Exception('Order 1000 not found'));
      expect(e.code, isNot('10'));
      expect(e.message, contains('1000'));
    });

    test('still recognises a real Google developer error', () {
      final e = AppException.fromException(
          Exception('PlatformException(sign_in_failed, ApiException: 10)'));
      expect(e.code, '10');
    });
  });

  test('checkout pricing constants match functions/checkout_math.js', () {
    expect(AppConstants.defaultTaxRate, 18.0);
    expect(AppConstants.freeDeliveryThreshold, 499.0);
    expect(AppConstants.defaultDeliveryCharge, 49.0);
  });
}
