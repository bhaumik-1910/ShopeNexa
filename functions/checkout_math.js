"use strict";

// Single source of truth for checkout pricing. The Flutter app mirrors these
// values in lib/core/constants/app_constants.dart (taxRate / delivery fields).
const TAX_RATE = 0.18;
const FREE_DELIVERY_THRESHOLD_PAISE = 49900; // ₹499
const DELIVERY_CHARGE_PAISE = 4900; // ₹49
const DEFAULT_COUPON_USAGE_LIMIT = 100; // matches CouponModel.fromMap

const toPaise = (rupees) => {
  if (typeof rupees !== "number" || !Number.isFinite(rupees) || rupees < 0) {
    throw new Error("Invalid price");
  }
  return Math.round(rupees * 100);
};

const couponUsageLimit = (coupon) => {
  const limit = Number(coupon.usageLimit);
  return Number.isFinite(limit) && coupon.usageLimit != null
    ? limit
    : DEFAULT_COUPON_USAGE_LIMIT;
};

function calculateTotals(lines, coupon) {
  const subtotal = lines.reduce((sum, line) => sum + line.pricePaise * line.quantity, 0);
  const original = lines.reduce((sum, line) => sum + line.originalPricePaise * line.quantity, 0);
  let couponDiscount = 0;
  if (coupon && subtotal >= toPaise(Number(coupon.minimumOrderAmount) || 0)) {
    if (coupon.discountType === "percentage") {
      couponDiscount = Math.round(subtotal * Number(coupon.discountValue) / 100);
      if (coupon.maximumDiscount != null) {
        couponDiscount = Math.min(couponDiscount, toPaise(Number(coupon.maximumDiscount)));
      }
    } else {
      // Any non-percentage type ("fixed" or the admin UI's "flat") is a fixed amount.
      couponDiscount = toPaise(Number(coupon.discountValue));
    }
    couponDiscount = Math.min(Math.max(couponDiscount, 0), subtotal);
  }
  const taxable = subtotal - couponDiscount;
  const tax = Math.round(taxable * TAX_RATE);
  const delivery = taxable >= FREE_DELIVERY_THRESHOLD_PAISE ? 0 : DELIVERY_CHARGE_PAISE;
  return {
    subtotal, discount: original - subtotal, couponDiscount, tax,
    delivery, total: taxable + tax + delivery,
  };
}

module.exports = {
  toPaise, calculateTotals, couponUsageLimit,
  TAX_RATE, FREE_DELIVERY_THRESHOLD_PAISE, DELIVERY_CHARGE_PAISE,
};
