"use strict";

const toPaise = (rupees) => {
  if (typeof rupees !== "number" || !Number.isFinite(rupees) || rupees < 0) {
    throw new Error("Invalid price");
  }
  return Math.round(rupees * 100);
};

function calculateTotals(lines, coupon) {
  const subtotal = lines.reduce((sum, line) => sum + line.pricePaise * line.quantity, 0);
  const original = lines.reduce((sum, line) => sum + line.originalPricePaise * line.quantity, 0);
  let couponDiscount = 0;
  if (coupon && subtotal >= toPaise(coupon.minimumOrderAmount || 0)) {
    if (coupon.discountType === "percentage") {
      couponDiscount = Math.round(subtotal * Number(coupon.discountValue) / 100);
      if (coupon.maximumDiscount != null) {
        couponDiscount = Math.min(couponDiscount, toPaise(Number(coupon.maximumDiscount)));
      }
    } else if (coupon.discountType === "fixed") {
      couponDiscount = toPaise(Number(coupon.discountValue));
    }
    couponDiscount = Math.min(Math.max(couponDiscount, 0), subtotal);
  }
  const taxable = subtotal - couponDiscount;
  const tax = Math.round(taxable * 0.18);
  const delivery = taxable >= 49900 ? 0 : 4900;
  return {
    subtotal, discount: original - subtotal, couponDiscount, tax,
    delivery, total: taxable + tax + delivery,
  };
}

module.exports = { toPaise, calculateTotals };
