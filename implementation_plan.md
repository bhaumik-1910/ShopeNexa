# Flutter + Firebase Professional E-Commerce Application

## Overview

Build a complete production-level E-Commerce Flutter application with two fully connected panels:
- **USER / CUSTOMER APP** — Full shopping experience
- **ADMIN APP** — Product, order, and platform management

Both panels connect to the **same Firebase project** with real-time synchronization.

---

## User Review Required

> [!IMPORTANT]
> This is an extremely large project (~300+ files). The build will be done in structured phases. Each phase produces working, testable code.

> [!IMPORTANT]
> **Firebase Project**: You need to create a Firebase project and provide `google-services.json` (Android) and `GoogleService-Info.plist` (iOS). The plan below includes all the Firestore structure and security rules so you can set it up.

> [!WARNING]
> **Payment Integration**: Real payment gateway (Razorpay/Stripe) requires backend keys. The architecture will be fully implemented with Cash on Delivery working end-to-end. Online payment will use a stubbed Cloud Function that can be wired to any gateway.

> [!WARNING]
> **Cloud Functions**: Requires Firebase Blaze plan (pay-as-you-go). If you're on Spark (free), Cloud Functions won't deploy. The app will still work — functions will be optional enhancements.

---

## Open Questions

> [!IMPORTANT]
> The following decisions will affect implementation. Defaults are listed — respond to override any.

| Decision | Default |
|---|---|
| State Management | **Riverpod** (flutter_riverpod + hooks_riverpod) |
| Navigation | **GoRouter** |
| Payment Gateway | **Razorpay** (stubbed — easy to activate) |
| Primary Brand Color | **Deep Violet + Amber accent** |
| App Name | **ShopEase** |
| Min Android SDK | **21** |

---

## Proposed Changes

### Phase 1 — Project Foundation

#### [MODIFY] [pubspec.yaml](file:///e:/ecommerce/pubspec.yaml)
Add all required dependencies:
- `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_storage`
- `firebase_messaging`, `firebase_analytics`, `firebase_crashlytics`
- `flutter_riverpod`, `riverpod_annotation`, `hooks_riverpod`
- `go_router`
- `cached_network_image`
- `image_picker`
- `google_sign_in`
- `shared_preferences`
- `flutter_local_notifications`
- `fl_chart` (admin analytics)
- `shimmer` (skeleton loaders)
- `carousel_slider`
- `smooth_page_indicator`
- `intl`
- `uuid`
- `dio`
- `freezed`, `json_serializable` (code generation)

---

### Phase 2 — Core Architecture

```
lib/
├── core/
│   ├── constants/         # AppConstants, AppStrings, AppSizes
│   ├── theme/             # AppColors, AppTextStyles, AppTheme (light + dark)
│   ├── routes/            # AppRouter (GoRouter), RouteNames
│   ├── utils/             # Validators, Formatters, Extensions
│   ├── errors/            # AppException, FirebaseExceptionHandler
│   └── services/          # LocalStorageService
│
├── firebase/
│   ├── firebase_options.dart
│   └── firebase_config.dart
│
├── shared/
│   ├── widgets/           # AppButton, AppTextField, AppCard
│   ├── dialogs/           # ConfirmDialog, LoadingDialog
│   ├── loaders/           # SkeletonLoader, ShimmerCard
│   └── empty_states/      # EmptyCart, EmptyOrders, etc.
```

---

### Phase 3 — Data Models

Strongly-typed Dart models with `fromMap()`, `toMap()`, `copyWith()`:

| Model | Firestore Path |
|---|---|
| `UserModel` | `users/{uid}` |
| `ProductModel` | `products/{productId}` |
| `CategoryModel` | `categories/{categoryId}` |
| `SubcategoryModel` | `categories/{categoryId}/subcategories/{subId}` |
| `CartItemModel` | `users/{uid}/cart/{cartItemId}` |
| `WishlistItemModel` | `users/{uid}/wishlist/{productId}` |
| `AddressModel` | `users/{uid}/addresses/{addressId}` |
| `OrderModel` | `orders/{orderId}` |
| `OrderItemModel` | (embedded in OrderModel) |
| `CouponModel` | `coupons/{couponId}` |
| `BannerModel` | `banners/{bannerId}` |
| `ReviewModel` | `products/{productId}/reviews/{reviewId}` |
| `NotificationModel` | `users/{uid}/notifications/{notificationId}` |

---

### Phase 4 — Firebase Services Layer

| Service | Responsibility |
|---|---|
| `AuthService` | Sign in, sign up, Google auth, logout, email verify |
| `FirestoreService` | Generic CRUD with type safety |
| `StorageService` | Upload/delete images (products, avatars, reviews, banners) |
| `ProductService` | Product CRUD, search, filter, pagination |
| `CartService` | Cart CRUD, quantity management |
| `WishlistService` | Wishlist add/remove, sync |
| `OrderService` | Create orders (with Firestore transactions), status updates |
| `CouponService` | Validate and apply coupons |
| `ReviewService` | Create/moderate reviews |
| `NotificationService` | FCM token management, local notifications |
| `AdminService` | Admin-specific aggregate reads |
| `BannerService` | Banner CRUD |

---

### Phase 5 — Authentication Feature

**Screens:**
- `SplashScreen` — Auth state check + role-based redirect
- `OnboardingScreen` — 3 pages with carousel
- `LoginScreen` — Email/Password + Google Sign-In
- `RegisterScreen` — Full registration flow
- `ForgotPasswordScreen` — Firebase reset
- `EmailVerificationScreen` — Polling + resend

**Riverpod Providers:**
- `authStateProvider` (StreamProvider)
- `authNotifierProvider` (AsyncNotifier)
- `currentUserProvider`

---

### Phase 6 — User Side Features

#### Home
- Banner carousel (Firestore real-time)
- Categories horizontal scroll
- Flash Sale, Best Sellers, New Arrivals sections
- Featured products grid

#### Categories
- All categories grid
- Category → Products filtered list
- Subcategory support

#### Products
- Grid/List view toggle
- Infinite scroll pagination
- Skeleton loaders
- Filter bottom sheet (price, rating, brand, discount)
- Sort options

#### Product Details
- Image carousel with full-screen viewer
- Variant selection (color, size)
- Add to cart / Add to wishlist
- Reviews section
- Related products

#### Search
- Firestore-based search (startAt/endAt query)
- Recent searches (local)
- Search results with filters

#### Wishlist
- Real-time Firestore sync
- Move to cart
- Remove

#### Cart
- Real-time item updates
- Quantity +/-
- Remove item
- Order summary with coupon

#### Checkout Flow
1. Address selection/creation
2. Delivery method
3. Coupon application
4. Payment selection
5. Order confirmation

#### Orders
- Tabbed list (All/Active/Delivered/Cancelled)
- Order detail view
- Visual timeline tracker
- Cancel / Return actions

#### Profile
- Edit profile + avatar upload
- Address management
- Notification history
- Help & Support

---

### Phase 7 — Admin Side Features

#### Admin Dashboard
- Revenue, Orders, Customers, Products KPI cards
- Sales chart (fl_chart line chart)
- Recent orders list
- Low stock alerts
- Navigation Rail (tablet) / Drawer (mobile)

#### Admin Product Management
- Product list with search/filter
- Add/Edit product form (multi-image upload)
- Delete with confirmation
- Toggle featured/bestseller/new arrival flags

#### Admin Category Management
- Category CRUD + image upload
- Subcategory CRUD

#### Admin Inventory
- Stock overview table
- Low stock highlighted
- Bulk stock update

#### Admin Order Management
- All orders with filters
- Order detail + status update dropdown
- Send notification on status change

#### Admin Customer Management
- Customer list
- View customer profile + orders
- Activate/Deactivate account

#### Admin Coupon Management
- Coupon CRUD
- Expiry, usage limits, discount types

#### Admin Banner Management
- Banner upload (Firebase Storage)
- Schedule start/end dates
- Toggle active status

#### Admin Review Management
- Review list with approve/hide/delete

#### Admin Reports
- Date-range selector
- Revenue, Orders, Top Products, Customer Growth charts

---

### Phase 8 — Security Rules

**Firestore Security Rules** (firestore.rules):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Helper functions
    function isAuthenticated() { return request.auth != null; }
    function isOwner(uid) { return request.auth.uid == uid; }
    function isAdmin() {
      return isAuthenticated() &&
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }

    // Public read collections
    match /products/{productId} {
      allow read: if resource.data.isActive == true;
      allow write: if isAdmin();
    }
    match /categories/{categoryId} {
      allow read: if true;
      allow write: if isAdmin();
    }
    match /banners/{bannerId} {
      allow read: if resource.data.isActive == true;
      allow write: if isAdmin();
    }
    match /coupons/{couponId} {
      allow read: if isAuthenticated() && resource.data.isActive == true;
      allow write: if isAdmin();
    }

    // User data
    match /users/{uid} {
      allow read: if isOwner(uid) || isAdmin();
      allow create: if isOwner(uid);
      allow update: if isOwner(uid) && !('role' in request.resource.data.diff(resource.data).affectedKeys());
      
      match /cart/{cartItemId} { allow read, write: if isOwner(uid); }
      match /wishlist/{productId} { allow read, write: if isOwner(uid); }
      match /addresses/{addressId} { allow read, write: if isOwner(uid); }
      match /notifications/{notificationId} { allow read: if isOwner(uid); allow write: if isAdmin(); }
    }

    // Orders
    match /orders/{orderId} {
      allow read: if isAuthenticated() && (resource.data.userId == request.auth.uid || isAdmin());
      allow create: if isAuthenticated() && request.resource.data.userId == request.auth.uid;
      allow update: if isAdmin();
    }

    // Reviews
    match /products/{productId}/reviews/{reviewId} {
      allow read: if resource.data.isApproved == true;
      allow create: if isAuthenticated();
      allow update, delete: if isAdmin() || isOwner(resource.data.userId);
    }
  }
}
```

**Firebase Storage Rules** (storage.rules):
```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /users/{userId}/profile/{file} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userId
        && request.resource.size < 5 * 1024 * 1024
        && request.resource.contentType.matches('image/.*');
    }
    match /products/{productId}/{file} {
      allow read: if true;
      allow write: if request.auth != null
        && firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    match /categories/{categoryId}/{file} {
      allow read: if true;
      allow write: if request.auth != null
        && firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    match /banners/{bannerId}/{file} {
      allow read: if true;
      allow write: if request.auth != null
        && firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
    match /reviews/{reviewId}/{file} {
      allow read: if true;
      allow write: if request.auth != null
        && request.resource.size < 10 * 1024 * 1024;
    }
  }
}
```

---

### Phase 9 — Cloud Functions (Node.js)

Located in `functions/` directory:

| Function | Trigger | Purpose |
|---|---|---|
| `onOrderStatusChange` | Firestore write | Send FCM to customer |
| `validateOrder` | HTTPS callable | Validate prices & stock server-side |
| `createAdminUser` | HTTPS callable | Assign admin custom claim |
| `sendPromotionalNotification` | HTTPS callable (admin only) | Broadcast FCM |
| `onUserCreated` | Auth onCreate | Create Firestore user document |

---

### Phase 10 — Seed Data Script

Dart script to populate Firebase with:
- 10+ categories (Electronics, Fashion, Shoes, Beauty, Grocery, Sports, Furniture, Accessories, Toys, Books)
- 30+ products with realistic data
- 5+ coupons
- 5+ banners
- Sample admin user

---

## Verification Plan

### Automated Tests
```bash
flutter test
flutter analyze
```

### Manual Verification Checklist
- [ ] User can register → email verification → login
- [ ] Google Sign-In works
- [ ] Admin can add product → appears in user app
- [ ] User can add to cart → checkout → place order
- [ ] Admin sees new order → updates status → user sees change
- [ ] Coupon applies correctly
- [ ] Wishlist syncs across app restart
- [ ] Dark mode toggle persists
- [ ] Admin reports show real data
- [ ] Security rules block unauthorized access

---

## Build Order

| Phase | What | Estimated Files |
|---|---|---|
| 1 | pubspec + project setup | 2 |
| 2 | Core (theme, routes, constants, utils) | 15 |
| 3 | Data models | 14 |
| 4 | Firebase services | 12 |
| 5 | Auth feature (all screens) | 8 |
| 6 | Home + Navigation shell | 6 |
| 7 | Categories + Products | 10 |
| 8 | Search + Filter | 5 |
| 9 | Wishlist + Cart | 8 |
| 10 | Checkout + Orders | 12 |
| 11 | Profile + Addresses | 6 |
| 12 | Reviews + Notifications | 6 |
| 13 | Admin Dashboard | 5 |
| 14 | Admin Product/Category Mgmt | 10 |
| 15 | Admin Orders/Customers/Coupons/Banners | 12 |
| 16 | Admin Reports + Reviews | 6 |
| 17 | Security Rules + Cloud Functions | 8 |
| 18 | Seed Data + Testing | 4 |
| **Total** | | **~149+ files** |
