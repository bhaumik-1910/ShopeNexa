"use strict";

const admin = require("firebase-admin");
const Stripe = require("stripe");
const { onCall, onRequest, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const { calculateTotals, toPaise } = require("./checkout_math");

admin.initializeApp();
const db = admin.firestore();
const stripeSecret = defineSecret("STRIPE_SECRET_KEY");
const webhookSecret = defineSecret("STRIPE_WEBHOOK_SECRET");
const stripe = () => new Stripe(stripeSecret.value());
const serverTimestamp = () => admin.firestore.FieldValue.serverTimestamp();
const REQUEST_ID = /^[a-zA-Z0-9_-]{8,64}$/;

function reject(message) {
  throw new HttpsError("failed-precondition", message);
}

async function buildOrder(uid, data) {
  const items = data.items;
  if (!Array.isArray(items) || items.length < 1 || items.length > 50) reject("Invalid cart");
  if (typeof data.addressId !== "string" || !data.addressId) reject("Select an address");
  const userSnap = await db.doc(`users/${uid}`).get();
  const user = userSnap.data();
  if (!user || user.isBlocked === true || user.isActive === false) reject("Account is unavailable");

  const addressSnap = await db.doc(`users/${uid}/addresses/${data.addressId}`).get();
  if (!addressSnap.exists) reject("Address was not found");
  const address = addressSnap.data();
  const ids = new Set();
  const lines = [];
  const productRefs = [];
  for (const item of items) {
    if (!item || typeof item.productId !== "string" ||
        !/^[A-Za-z0-9_-]{1,128}$/.test(item.productId) ||
        !Number.isInteger(item.quantity) || item.quantity < 1 || item.quantity > 100 ||
        ids.has(item.productId)) reject("Invalid cart item");
    ids.add(item.productId);
    productRefs.push(db.doc(`products/${item.productId}`));
  }
  const products = await db.getAll(...productRefs);
  for (let i = 0; i < products.length; i++) {
    const product = products[i].data();
    if (!product || product.isActive !== true) reject("A product is unavailable");
    const quantity = items[i].quantity;
    if (!Number.isInteger(product.stock) || product.stock < quantity) reject("A product is out of stock");
    const price = Number(product.price);
    const sale = Number(product.discountPrice);
    const unitPrice = sale > 0 && sale < price ? sale : price;
    if (!Number.isFinite(unitPrice) || unitPrice <= 0) reject("Invalid product price");
    lines.push({
      productId: products[i].id,
      productName: product.name || "Product",
      productImage: Array.isArray(product.images) ? product.images[0] || "" : "",
      price: unitPrice,
      originalPrice: price,
      pricePaise: toPaise(unitPrice),
      originalPricePaise: toPaise(price),
      quantity,
      selectedSize: typeof items[i].selectedSize === "string" ? items[i].selectedSize : null,
      selectedColor: typeof items[i].selectedColor === "string" ? items[i].selectedColor : null,
      variantId: typeof items[i].variantId === "string" ? items[i].variantId : null,
      categoryId: product.categoryId || "",
      isReviewed: false,
    });
  }

  let coupon = null;
  let couponRef = null;
  const code = typeof data.couponCode === "string" ? data.couponCode.trim().toUpperCase() : "";
  if (code) {
    const result = await db.collection("coupons").where("code", "==", code).limit(1).get();
    if (result.empty) reject("Coupon is invalid");
    couponRef = result.docs[0].ref;
    coupon = result.docs[0].data();
    const now = Date.now();
    if (coupon.isActive !== true || !coupon.startDate || !coupon.expiryDate ||
        coupon.startDate.toMillis() > now || coupon.expiryDate.toMillis() < now ||
        Number(coupon.usageCount || 0) >= Number(coupon.usageLimit || 0)) {
      reject("Coupon is unavailable");
    }
    const usageSnap = await db.doc(`users/${uid}/coupon_usage/${couponRef.id}`).get();
    if (Number(usageSnap.data()?.count || 0) >= Number(coupon.perUserLimit || 1)) {
      reject("Coupon usage limit reached");
    }
  }

  const totals = calculateTotals(lines, coupon);
  if (coupon && totals.couponDiscount === 0) reject("Coupon minimum order amount was not met");
  if (totals.total < 50) reject("Order amount is too small");
  const now = admin.firestore.Timestamp.now();
  return {
    productRefs, couponRef,
    order: {
      userId: uid,
      userEmail: user.email || "",
      userName: user.fullName || address.fullName || "Customer",
      items: lines.map(({ pricePaise, originalPricePaise, ...line }) => line),
      shippingAddress: { ...address, id: addressSnap.id },
      subtotal: totals.subtotal / 100,
      discount: totals.discount / 100,
      couponDiscount: totals.couponDiscount / 100,
      couponCode: code || null,
      couponId: couponRef?.id || null,
      tax: totals.tax / 100,
      deliveryCharge: totals.delivery / 100,
      totalAmount: totals.total / 100,
      amountPaise: totals.total,
      currency: "inr",
      paymentMethod: data.paymentMethod,
      paymentStatus: "pending",
      orderStatus: "pending",
      createdAt: now,
      updatedAt: now,
      estimatedDelivery: admin.firestore.Timestamp.fromMillis(now.toMillis() + 7 * 86400000),
      statusHistory: [{ status: "pending", timestamp: now, note: "Order placed" }],
    },
  };
}

exports.createCheckoutOrder = onCall(
  { region: "asia-south1", secrets: [stripeSecret] },
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in to place an order");
    const data = request.data || {};
    if (!REQUEST_ID.test(data.requestId || "")) reject("Invalid checkout request");
    if (!["stripe", "cod"].includes(data.paymentMethod)) reject("Invalid payment method");
    const orderId = `${uid}_${data.requestId}`;
    const orderRef = db.doc(`orders/${orderId}`);
    let orderSnap = await orderRef.get();
    if (!orderSnap.exists) {
      const { order, productRefs, couponRef } = await buildOrder(uid, data);
      await db.runTransaction(async (tx) => {
        const existing = await tx.get(orderRef);
        if (existing.exists) return;
        if (data.paymentMethod === "cod") {
          const productSnaps = await Promise.all(productRefs.map((ref) => tx.get(ref)));
          const couponSnap = couponRef ? await tx.get(couponRef) : null;
          const usageRef = couponRef ? db.doc(`users/${uid}/coupon_usage/${couponRef.id}`) : null;
          const usageSnap = usageRef ? await tx.get(usageRef) : null;
          for (let i = 0; i < productSnaps.length; i++) {
            if ((productSnaps[i].data()?.stock || 0) < order.items[i].quantity) reject("A product is out of stock");
          }
          if (couponSnap && Number(couponSnap.data()?.usageCount || 0) >= Number(couponSnap.data()?.usageLimit || 0)) reject("Coupon is unavailable");
          if (couponSnap && Number(usageSnap.data()?.count || 0) >= Number(couponSnap.data()?.perUserLimit || 1)) reject("Coupon usage limit reached");
          for (let i = 0; i < productRefs.length; i++) {
            tx.update(productRefs[i], { stock: admin.firestore.FieldValue.increment(-order.items[i].quantity) });
          }
          if (couponRef) {
            tx.update(couponRef, { usageCount: admin.firestore.FieldValue.increment(1) });
            tx.set(usageRef, { count: admin.firestore.FieldValue.increment(1) }, { merge: true });
          }
        }
        tx.create(orderRef, { ...order, id: orderId, checkoutRequestId: data.requestId });
      });
      orderSnap = await orderRef.get();
    }
    const order = orderSnap.data();
    if (order.userId !== uid || order.paymentMethod !== data.paymentMethod) reject("Checkout request conflict");
    if (data.paymentMethod === "cod") return { orderId, status: "pending" };
    if (order.paymentStatus !== "pending") reject("This order is no longer payable");

    // A stable idempotency key makes retries return the same Stripe intent.
    const intent = order.paymentId
      ? await stripe().paymentIntents.retrieve(order.paymentId)
      : await stripe().paymentIntents.create({
          amount: order.amountPaise,
          currency: "inr",
          automatic_payment_methods: { enabled: true },
          metadata: { orderId, uid },
          receipt_email: order.userEmail || undefined,
        }, { idempotencyKey: orderId });
    await orderRef.update({ paymentId: intent.id, updatedAt: serverTimestamp() });
    return { orderId, clientSecret: intent.client_secret, amountPaise: order.amountPaise };
  },
);

async function completePayment(intent) {
  const orderId = intent.metadata?.orderId;
  if (!orderId) return;
  const orderRef = db.doc(`orders/${orderId}`);
  const outcome = await db.runTransaction(async (tx) => {
    const orderSnap = await tx.get(orderRef);
    if (!orderSnap.exists) return "none";
    const order = orderSnap.data();
    if (order.paymentMethod !== "stripe" || order.paymentId !== intent.id ||
        order.userId !== intent.metadata.uid || order.amountPaise !== intent.amount ||
        order.currency !== intent.currency || order.paymentStatus === "paid") return "none";
    if (order.paymentStatus === "refund_pending" || order.paymentStatus === "refunded") {
      return order.paymentStatus === "refund_pending" ? "refund" : "none";
    }
    if (order.paymentStatus !== "pending") {
      tx.update(orderRef, { paymentStatus: "refund_pending", orderStatus: "cancelled", updatedAt: serverTimestamp() });
      return "refund";
    }
    const refs = order.items.map((item) => db.doc(`products/${item.productId}`));
    const snaps = await Promise.all(refs.map((ref) => tx.get(ref)));
    const couponRef = order.couponId ? db.doc(`coupons/${order.couponId}`) : null;
    const couponSnap = couponRef ? await tx.get(couponRef) : null;
    const usageRef = couponRef ? db.doc(`users/${order.userId}/coupon_usage/${order.couponId}`) : null;
    const usageSnap = usageRef ? await tx.get(usageRef) : null;
    const available = snaps.every((snap, i) =>
      snap.exists && (snap.data().stock || 0) >= order.items[i].quantity);
    const couponAvailable = !order.couponCode ||
      (couponSnap?.exists &&
       Number(couponSnap.data().usageCount || 0) < Number(couponSnap.data().usageLimit || 0) &&
       Number(usageSnap.data()?.count || 0) < Number(couponSnap.data().perUserLimit || 1));
    if (!available || !couponAvailable) {
      tx.update(orderRef, { paymentStatus: "refund_pending", orderStatus: "cancelled", updatedAt: serverTimestamp() });
      return "refund";
    }
    refs.forEach((ref, i) => tx.update(ref, {
      stock: admin.firestore.FieldValue.increment(-order.items[i].quantity),
    }));
    if (couponRef) {
      tx.update(couponRef, { usageCount: admin.firestore.FieldValue.increment(1) });
      tx.set(usageRef, { count: admin.firestore.FieldValue.increment(1) }, { merge: true });
    }
    tx.update(orderRef, {
      paymentStatus: "paid", orderStatus: "confirmed", updatedAt: serverTimestamp(),
      transactionId: intent.latest_charge || null,
      statusHistory: admin.firestore.FieldValue.arrayUnion({
        status: "confirmed", timestamp: admin.firestore.Timestamp.now(), note: "Payment confirmed",
      }),
    });
    return "paid";
  });
  if (outcome === "refund") {
    await stripe().refunds.create({ payment_intent: intent.id }, { idempotencyKey: `stock-refund-${intent.id}` });
    await orderRef.update({ paymentStatus: "refunded", updatedAt: serverTimestamp() });
  }
}

exports.stripeWebhook = onRequest(
  { region: "asia-south1", secrets: [stripeSecret, webhookSecret] },
  async (req, res) => {
    if (req.method !== "POST") { res.status(405).send("Method not allowed"); return; }
    let event;
    try {
      event = stripe().webhooks.constructEvent(req.rawBody, req.headers["stripe-signature"], webhookSecret.value());
    } catch (error) {
      res.status(400).send("Invalid signature"); return;
    }
    try {
      const intent = event.data.object;
      if (event.type === "payment_intent.succeeded") {
        await completePayment(intent);
      } else if (["payment_intent.payment_failed", "payment_intent.canceled"].includes(event.type)) {
        const orderId = intent.metadata?.orderId;
        if (orderId) {
          const ref = db.doc(`orders/${orderId}`);
          await db.runTransaction(async (tx) => {
            const snap = await tx.get(ref);
            if (snap.exists && snap.data().paymentId === intent.id && snap.data().paymentStatus === "pending") {
              tx.update(ref, { paymentStatus: "failed", updatedAt: serverTimestamp() });
            }
          });
        }
      }
      res.status(200).send("ok");
    } catch (error) {
      console.error("Stripe webhook failed", error);
      res.status(500).send("Retry later");
    }
  },
);

exports.cancelCheckoutOrder = onCall(
  { region: "asia-south1", secrets: [stripeSecret] },
  async (request) => {
    const requesterUid = request.auth?.uid;
    if (!requesterUid) throw new HttpsError("unauthenticated", "Sign in to cancel an order");
    const orderId = request.data?.orderId;
    if (typeof orderId !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(orderId)) reject("Invalid order");
    const reason = typeof request.data?.reason === "string"
      ? request.data.reason.trim().slice(0, 500) : "Cancelled by customer";
    const orderRef = db.doc(`orders/${orderId}`);
    const snap = await orderRef.get();
    const requester = await db.doc(`users/${requesterUid}`).get();
    const isAdmin = requester.data()?.role === "admin";
    if (!snap.exists || (snap.data().userId !== requesterUid && !isAdmin)) reject("Order was not found");
    const order = snap.data();
    const uid = order.userId;
    if (order.orderStatus === "cancelled") return { status: "cancelled" };
    if (!["pending", "confirmed"].includes(order.orderStatus)) reject("Order can no longer be cancelled");

    if (order.paymentMethod === "stripe" && order.paymentId) {
      if (order.paymentStatus === "paid") {
        await stripe().refunds.create(
          { payment_intent: order.paymentId, reason: "requested_by_customer" },
          { idempotencyKey: `customer-cancel-${orderId}` },
        );
      } else if (order.paymentStatus === "pending") {
        try {
          await stripe().paymentIntents.cancel(order.paymentId);
        } catch (error) {
          reject("Payment is still processing. Please retry shortly");
        }
      }
    }

    await db.runTransaction(async (tx) => {
      const latest = await tx.get(orderRef);
      if (!latest.exists || latest.data().orderStatus === "cancelled") return;
      const current = latest.data();
      if (current.userId !== uid || !["pending", "confirmed"].includes(current.orderStatus)) {
        reject("Order can no longer be cancelled");
      }
      const restoreStock = current.paymentMethod === "cod" || current.paymentStatus === "paid";
      const refs = restoreStock
        ? current.items.map((item) => db.doc(`products/${item.productId}`)) : [];
      const couponRef = restoreStock && current.couponId
        ? db.doc(`coupons/${current.couponId}`) : null;
      const usageRef = couponRef
        ? db.doc(`users/${uid}/coupon_usage/${current.couponId}`) : null;
      const productSnaps = await Promise.all(refs.map((ref) => tx.get(ref)));
      const couponSnap = couponRef ? await tx.get(couponRef) : null;
      const usageSnap = usageRef ? await tx.get(usageRef) : null;
      productSnaps.forEach((productSnap, i) => {
        if (productSnap.exists) tx.update(refs[i], {
          stock: admin.firestore.FieldValue.increment(current.items[i].quantity),
        });
      });
      if (couponSnap?.exists) tx.update(couponRef, {
        usageCount: admin.firestore.FieldValue.increment(-1),
      });
      if (usageSnap?.exists) tx.update(usageRef, {
        count: admin.firestore.FieldValue.increment(-1),
      });
      tx.update(orderRef, {
        orderStatus: "cancelled",
        paymentStatus: current.paymentStatus === "paid" ? "refunded" : current.paymentStatus,
        cancellationReason: reason,
        updatedAt: serverTimestamp(),
        statusHistory: admin.firestore.FieldValue.arrayUnion({
          status: "cancelled", timestamp: admin.firestore.Timestamp.now(), note: reason,
        }),
      });
    });
    return { status: "cancelled" };
  },
);
