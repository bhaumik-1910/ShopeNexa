# Stripe setup for ShopNexa

This checkout uses Stripe **test mode** until you explicitly deploy with live
keys. The Stripe account dashboard URL is not an API key. Never put a Stripe
secret key or webhook signing secret into Flutter, `.env`, or `--dart-define`.

## Prerequisites

- An activated Stripe account that supports the intended payment methods.
- A Firebase project with Authentication, Firestore, and Cloud Functions enabled.
- Node 20 for the Cloud Functions runtime and a compatible Firebase CLI.
- Firestore products and addresses. The local sample catalog is for browsing
  only; an item must exist in `products/{productId}` with an active flag, price,
  and stock before the server will accept checkout.

- An admin user provisioned through a trusted Firebase Admin SDK process. The
  app no longer creates an administrator from a fixed email or password.

## Set up the backend

1. In the Stripe Dashboard **test mode**, copy the test secret key and test
   publishable key. Keep the secret key out of the repository.
2. Select the intended Firebase project with `firebase use --add` or pass
   `--project YOUR_PROJECT_ID` to each command.
3. Run `npm install` in `functions/`.
4. Set the Functions secret with
   `firebase functions:secrets:set STRIPE_SECRET_KEY`. Paste the test secret
   key only into the secure CLI prompt.
5. Deploy the two functions and rules:
   `firebase deploy --only functions,firestore:rules --project YOUR_PROJECT_ID`.
6. In Stripe test mode, create a webhook endpoint pointing at the deployed
   `stripeWebhook` URL printed by Firebase. Subscribe to
   `payment_intent.succeeded`, `payment_intent.payment_failed`, and
   `payment_intent.canceled`.
7. Copy that endpoint's **signing secret** into
   `firebase functions:secrets:set STRIPE_WEBHOOK_SECRET`, then redeploy
   `stripeWebhook`. A CLI forwarding secret is different from the Dashboard
   endpoint secret.

If deployment requires both secrets before creating a webhook endpoint, first
create a temporary placeholder for `STRIPE_WEBHOOK_SECRET`, deploy, then replace
it with the real Dashboard signing secret and redeploy before testing payments.

## Build the mobile app

Debug builds use the test publishable key in `assets/config/app.env`.
You can override it with `--dart-define`; release builds require an explicit
publishable key:

```text
flutter run --dart-define=STRIPE_PUBLISHABLE_KEY=pk_test_YOUR_KEY
```

The project uses `flutter_stripe` 13.1 with Flutter 3.44. Android uses
`FlutterFragmentActivity` and AppCompat; iOS targets 13.0. Rebuild after native
configuration changes. The PaymentSheet flow is enabled for Android and iOS.
Cash on Delivery remains available on other platforms.

## Payment behavior

- `createCheckoutOrder` authenticates the customer, loads address and product
  records, validates stock and coupon, and calculates the INR total in paise.
- Stripe PaymentSheet collects payment details. The app never marks an online
  payment paid.
- A signature-verified webhook confirms the order and decrements stock once.
  If stock or coupon capacity disappeared before payment confirmation, the
  function refunds the payment and cancels the order.
- Customer cancellation calls `cancelCheckoutOrder`; paid Stripe orders are
  refunded before stock and coupon usage are restored.
- The order screen shows processing until the webhook confirms payment.

Test successful payment, decline, cancellation, retry, app closure, coupon
limits, duplicate webhook delivery, low stock, and refund before switching to
live keys. Configure live keys and a **separate live webhook endpoint** only
after test mode passes. The existing Android release build is signed with a
debug key; configure release signing before distributing a production app.
