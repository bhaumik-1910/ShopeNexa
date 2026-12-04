// Security-rules tests. Run with:  npm run test:rules   (needs Java; starts the emulators)
const fs = require("fs");
const {
  initializeTestEnvironment, assertSucceeds, assertFails,
} = require("@firebase/rules-unit-testing");
const { doc, setDoc, getDoc, getDocs, updateDoc, collection, query, where } = require("firebase/firestore");
const { ref, uploadBytes, deleteObject } = require("firebase/storage");

const path = require("path");
const ROOT = path.join(__dirname, "..");
let pass = 0, fail = 0;
async function check(name, p) {
  try { await p; pass++; console.log("  ok   ", name); }
  catch (e) { fail++; console.log("  FAIL ", name, "\n       ", String(e.message).split("\n")[0]); }
}

(async () => {
  const env = await initializeTestEnvironment({
    projectId: "demo-shopnexa",
    firestore: { rules: fs.readFileSync(path.join(ROOT, "firestore.rules"), "utf8") },
    storage: { rules: fs.readFileSync(path.join(ROOT, "storage.rules"), "utf8") },
  });

  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/admin1"), { uid: "admin1", role: "admin", isActive: true });
    await setDoc(doc(db, "users/u1"), { uid: "u1", role: "customer", isActive: true });
    await setDoc(doc(db, "users/u2"), { uid: "u2", role: "customer", isActive: true });
    await setDoc(doc(db, "products/p1"), { name: "A", isActive: true, stock: 5 });
    await setDoc(doc(db, "products/p2"), { name: "B", isActive: false, stock: 5 });
    await setDoc(doc(db, "categories/c1"), { name: "C", isActive: true });
    await setDoc(doc(db, "categories/c1/subcategories/s1"), { name: "S" });
    await setDoc(doc(db, "orders/u1_delivered"), { userId: "u1", orderStatus: "delivered" });
    await setDoc(doc(db, "orders/u1_pending"), { userId: "u1", orderStatus: "pending" });
    await setDoc(doc(db, "orders/u2_delivered"), { userId: "u2", orderStatus: "delivered" });
    await setDoc(doc(db, "support_chats/chat1"), { userId: "u1", status: "ai_active" });
    await setDoc(doc(db, "support_chats/chat1/messages/m1"), { sender: "ai", text: "hi" });
  });

  const u1 = env.authenticatedContext("u1").firestore();
  const admin = env.authenticatedContext("admin1").firestore();
  const anon = env.unauthenticatedContext().firestore();

  console.log("Orders");
  const cod = { userId: "u1", paymentMethod: "cod", paymentStatus: "pending", orderStatus: "pending", totalAmount: 10 };
  await check("customer can create own pending COD order", assertSucceeds(setDoc(doc(u1, "orders/new_cod"), cod)));
  await check("COD order marked 'paid' is denied", assertFails(setDoc(doc(u1, "orders/f1"), { ...cod, paymentStatus: "paid" })));
  await check("order created as 'delivered' is denied", assertFails(setDoc(doc(u1, "orders/f2"), { ...cod, orderStatus: "delivered" })));
  await check("order for another user is denied", assertFails(setDoc(doc(u1, "orders/f3"), { ...cod, userId: "u2" })));
  await check("card order 'paid' without a payment id is denied", assertFails(setDoc(doc(u1, "orders/f4"), { ...cod, paymentMethod: "stripe", paymentStatus: "paid" })));
  await check("card order 'paid' with a payment id is allowed (dev checkout)", assertSucceeds(setDoc(doc(u1, "orders/new_card"), { ...cod, paymentMethod: "stripe", paymentStatus: "paid", paymentId: "pi_123" })));
  await check("unauthenticated user cannot create an order", assertFails(setDoc(doc(anon, "orders/f5"), cod)));
  await check("customer can read own order", assertSucceeds(getDoc(doc(u1, "orders/u1_delivered"))));
  await check("customer cannot read someone else's order", assertFails(getDoc(doc(u1, "orders/u2_delivered"))));
  await check("customer cannot mark own order delivered", assertFails(updateDoc(doc(u1, "orders/u1_pending"), { orderStatus: "delivered" })));
  await check("customer cannot change price on own order", assertFails(updateDoc(doc(u1, "orders/u1_pending"), { orderStatus: "cancelled", totalAmount: 0 })));
  await check("customer can cancel own pending order", assertSucceeds(updateDoc(doc(u1, "orders/u1_pending"), { orderStatus: "cancelled", cancellationReason: "changed mind" })));
  await check("customer cannot cancel a delivered order", assertFails(updateDoc(doc(u1, "orders/u1_delivered"), { orderStatus: "cancelled" })));
  await check("admin can update order status", assertSucceeds(updateDoc(doc(admin, "orders/u1_pending"), { orderStatus: "confirmed" })));

  console.log("Reviews");
  const good = { userId: "u1", productId: "p1", orderId: "u1_delivered", rating: 5, review: "great", isApproved: false, isHidden: false };
  await check("valid review (doc id == uid, delivered order) allowed", assertSucceeds(setDoc(doc(u1, "products/p1/reviews/u1"), good)));
  await check("self-approved review denied", assertFails(setDoc(doc(u1, "products/p1/reviews/u1"), { ...good, isApproved: true })));
  await check("review under a different doc id denied", assertFails(setDoc(doc(u1, "products/p1/reviews/other"), good)));
  await check("rating 6 denied", assertFails(setDoc(doc(u1, "products/p1/reviews/u1"), { ...good, rating: 6 })));
  await check("review on a non-delivered order denied", assertFails(setDoc(doc(u1, "products/p1/reviews/u1"), { ...good, orderId: "u1_pending" })));
  await check("review citing another user's order denied", assertFails(setDoc(doc(u1, "products/p1/reviews/u1"), { ...good, orderId: "u2_delivered" })));
  await check("customer cannot update product rating", assertFails(updateDoc(doc(u1, "products/p1"), { rating: 5 })));
  await check("admin can approve review", assertSucceeds(updateDoc(doc(admin, "products/p1/reviews/u1"), { isApproved: true })));
  await check("admin can update product rating", assertSucceeds(updateDoc(doc(admin, "products/p1"), { rating: 5, reviewCount: 1 })));

  console.log("Catalogue reads (customer)");
  await check("active-only products query allowed", assertSucceeds(getDocs(query(collection(u1, "products"), where("isActive", "==", true)))));
  await check("unfiltered products query denied (why the fallback exists)", assertFails(getDocs(collection(u1, "products"))));
  await check("admin unfiltered products query allowed", assertSucceeds(getDocs(collection(admin, "products"))));
  await check("subcategories readable by anonymous", assertSucceeds(getDocs(collection(anon, "categories/c1/subcategories"))));
  await check("customer cannot write subcategories", assertFails(setDoc(doc(u1, "categories/c1/subcategories/s2"), { name: "x" })));

  console.log("Support chat");
  await check("customer sends own 'user' message", assertSucceeds(setDoc(doc(u1, "support_chats/chat1/messages/m2"), { sender: "user", text: "help" })));
  await check("customer sends 'ai' message (AI reply path)", assertSucceeds(setDoc(doc(u1, "support_chats/chat1/messages/m3"), { sender: "ai", text: "hello" })));
  await check("customer cannot impersonate 'agent'", assertFails(setDoc(doc(u1, "support_chats/chat1/messages/m4"), { sender: "agent", text: "x" })));
  await check("customer can only toggle feedbackUp", assertSucceeds(updateDoc(doc(u1, "support_chats/chat1/messages/m1"), { feedbackUp: true })));
  await check("customer cannot edit message text", assertFails(updateDoc(doc(u1, "support_chats/chat1/messages/m1"), { text: "tampered" })));
  await check("customer cannot reassign chat owner", assertFails(updateDoc(doc(u1, "support_chats/chat1"), { userId: "u2" })));
  await check("admin agent reply allowed", assertSucceeds(setDoc(doc(admin, "support_chats/chat1/messages/m5"), { sender: "agent", text: "hi" })));
  await check("customer cannot read ai_rate_limits", assertFails(getDoc(doc(u1, "ai_rate_limits/u1"))));

  console.log("Storage");
  const png = new Uint8Array([1, 2, 3]);
  const meta = { contentType: "image/png" };
  const su1 = env.authenticatedContext("u1").storage();
  const sadmin = env.authenticatedContext("admin1").storage();
  await check("owner uploads profile photo to profiles/{uid}/", assertSucceeds(uploadBytes(ref(su1, "profiles/u1/a.png"), png, meta)));
  await check("owner cannot upload to another user's profile", assertFails(uploadBytes(ref(su1, "profiles/u2/a.png"), png, meta)));
  await check("owner can DELETE own profile photo", assertSucceeds(deleteObject(ref(su1, "profiles/u1/a.png"))));
  await check("review image only under own uid", assertSucceeds(uploadBytes(ref(su1, "reviews/u1/r.png"), png, meta)));
  await check("review image under someone else's uid denied", assertFails(uploadBytes(ref(su1, "reviews/u2/r.png"), png, meta)));
  await check("non-image upload denied", assertFails(uploadBytes(ref(su1, "reviews/u1/r.txt"), png, { contentType: "text/plain" })));
  await check("customer cannot upload product images", assertFails(uploadBytes(ref(su1, "products/p1/a.png"), png, meta)));
  await check("admin uploads product image", assertSucceeds(uploadBytes(ref(sadmin, "products/p1/a.png"), png, meta)));
  await check("admin can DELETE product image", assertSucceeds(deleteObject(ref(sadmin, "products/p1/a.png"))));

  await env.cleanup();
  console.log(`\n${pass} passed, ${fail} failed`);
  process.exit(fail ? 1 : 0);
})();
