"use strict";
const { test } = require("node:test");
const assert = require("node:assert/strict");
const { calculateTotals } = require("./checkout_math");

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
