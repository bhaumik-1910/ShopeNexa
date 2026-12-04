"use strict";
const { test } = require("node:test");
const assert = require("node:assert/strict");
const { calculateTotals, couponUsageLimit } = require("./checkout_math");

test("treats the admin UI's 'flat' coupon type as a fixed amount", () => {
  const result = calculateTotals(
    [{ pricePaise: 40000, originalPricePaise: 40000, quantity: 1 }],
    { discountType: "flat", discountValue: 100, minimumOrderAmount: 0 },
  );
  assert.equal(result.couponDiscount, 10000);
});

test("never discounts more than the subtotal", () => {
  const result = calculateTotals(
    [{ pricePaise: 10000, originalPricePaise: 10000, quantity: 1 }],
    { discountType: "flat", discountValue: 999 },
  );
  assert.equal(result.couponDiscount, 10000);
});

test("missing usageLimit defaults to 100 like the Flutter model", () => {
  assert.equal(couponUsageLimit({}), 100);
  assert.equal(couponUsageLimit({ usageLimit: null }), 100);
  assert.equal(couponUsageLimit({ usageLimit: 5 }), 5);
  assert.equal(couponUsageLimit({ usageLimit: 0 }), 0);
});

test("calculates INR totals in paise with a capped coupon", () => {
  const result = calculateTotals(
    [{ pricePaise: 40000, originalPricePaise: 50000, quantity: 2 }],
    { discountType: "percentage", discountValue: 50, maximumDiscount: 100 },
  );
  assert.deepEqual(result, {
    subtotal: 80000, discount: 20000, couponDiscount: 10000,
    tax: 12600, delivery: 0, total: 82600,
  });
});

test("applies fixed discount and delivery below the free shipping threshold", () => {
  const result = calculateTotals(
    [{ pricePaise: 40000, originalPricePaise: 40000, quantity: 1 }],
    { discountType: "fixed", discountValue: 50, minimumOrderAmount: 300 },
  );
  assert.equal(result.couponDiscount, 5000);
  assert.equal(result.tax, 6300);
  assert.equal(result.delivery, 4900);
  assert.equal(result.total, 46200);
});
