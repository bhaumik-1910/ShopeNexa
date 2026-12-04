# ShopNexa 🛍️

> **Production-grade Flutter + Firebase E-Commerce Application**  
> Full Customer App · Full Admin Panel · Real-time Sync · Stripe test integration

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Latest-FFCA28?logo=firebase)](https://firebase.google.com)
[![Riverpod](https://img.shields.io/badge/Riverpod-2.x-00BCD4)](https://riverpod.dev)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Tech Stack](#tech-stack)
- [Project Architecture](#project-architecture)
- [Directory Structure](#directory-structure)
- [Data Flow Diagram](#data-flow-diagram)
- [Firebase Collections](#firebase-collections)
- [Screen Map](#screen-map)
- [Environment Setup (.env)](#environment-setup-env)
- [Getting Started](#getting-started)
- [Security Rules](#security-rules)
- [Color Palette](#color-palette)

---

## Overview

**ShopNexa** is a complete, production-ready e-commerce platform built with Flutter and Firebase. It ships two fully functional apps inside one codebase:

| Panel | Entry | Description |
|---|---|---|
| **Customer App** | `/home` | Browse, cart, checkout, orders, profile |
| **Admin Panel** | `/admin/dashboard` | Full CRUD: products, orders, customers, coupons, banners |

Both panels share the **same Firebase project** and sync in real-time.

---

## Features

### 🛒 Customer App
| Category | Features |
|---|---|
| **Auth** | Email/Password, Google Sign-In, Forgot Password, Email Verification, Onboarding |
| **Home** | Auto-scrolling banner carousel, Featured Products, Flash Sale, Best Sellers, Category grid |
| **Products** | Detail page, image gallery, color/size selector, rating, reviews |
| **Search** | Full-text search with debounce, recent searches, filters |
| **Wishlist** | Add/remove, real-time sync across devices |
| **Cart** | Add/remove/quantity, coupon code, free delivery indicator |
| **Checkout** | Multi-step: Address → Coupon → Payment Method → Confirmation |
| **Orders** | My Orders (tabbed by status), Order Detail, Live Tracking with stepper |
| **Profile** | Edit profile + photo, My Addresses (CRUD), Notifications, Settings |
| **Reviews** | Star rating, text, up to 3 photos, pending admin approval |

### 🔧 Admin Panel
| Screen | Features |
|---|---|
| **Dashboard** | Revenue cards (today/monthly), pending orders alert, low stock alert, recent orders, quick actions |
| **Products** | Real-time list, search, add/edit (multi-image, colors, sizes, flags), toggle active/inactive, delete |
| **Orders** | Tab-filtered by status, status update buttons, cancel with reason, tracking number input |
| **Customers** | Searchable list, customer detail, block/unblock user |
| **Categories** | Reorderable drag list, add/edit with image, active/featured toggle |
| **Coupons** | Percentage/flat discount, usage limit, expiry date, active toggle |
| **Banners** | Home carousel banners, image upload, active toggle |

---

## Tech Stack

| Layer | Technology |
|---|---|
| **UI Framework** | Flutter 3.x, Material Design 3 |
| **Language** | Dart 3.x |
| **State Management** | Riverpod 2.x (`StateNotifier`, `StreamProvider`, `FutureProvider`) |
| **Navigation** | GoRouter 14.x (deep linking, shell routes) |
| **Authentication** | Firebase Auth (Email + Google Sign-In) |
| **Database** | Cloud Firestore (real-time streams) |
| **Storage** | Firebase Storage (images with CDN) |
| **Push Notifications** | Firebase Cloud Messaging |
| **Analytics** | Firebase Analytics |
| **Crash Reporting** | Firebase Crashlytics |
| **Fonts** | Google Fonts — Poppins |
| **Image Cache** | cached_network_image |
| **Config** | flutter_dotenv (.env per environment) |
| **Payments** | Stripe PaymentSheet, Firebase Functions, verified webhooks, Cash on Delivery |

---

## Project Architecture

```mermaid
graph TB
    subgraph "ShopNexa App"
        MAIN["main.dart\n⚡ Load .env → Firebase → runApp"]
        ENV["AppEnv\n📄 .env / .env.production"]
        MAIN --> ENV
    end

    subgraph "Presentation Layer"
        direction LR
        USER_NAV["MainNavigationScreen\n🏠 Home · 📂 Categories\n❤️ Wishlist · 👤 Profile"]
        ADMIN_SHELL["AdminShellScreen\n📊 Dashboard · 📦 Products\n📋 Orders · 👥 Customers · ➕ More"]
    end

    subgraph "Feature Modules"
        AUTH["🔐 Auth\nLogin · Register\nForgot · Verify"]
        HOME["🏠 Home\nBanners · Featured\nCategories · Flash"]
        PRODUCTS["📦 Products\nListing · Detail\nSearch · Reviews"]
        CART["🛒 Cart\nItems · Coupon\nCheckout · Address"]
        ORDERS["📋 Orders\nList · Detail\nTracking"]
        PROFILE["👤 Profile\nEdit · Addresses\nNotifications · Settings"]
        ADMIN["🔧 Admin\nDashboard · Products\nOrders · Customers\nCoupons · Banners"]
    end

    subgraph "State Layer — Riverpod"
        AUTH_PROV["authStateProvider\nStreamProvider< User? >"]
        CART_PROV["cartProvider\nStreamProvider< List<CartItem> >"]
        WISH_PROV["wishlistProvider\nStreamProvider< List<String> >"]
        ORDER_PROV["orderNotifierProvider\nStateNotifier"]
        PROD_PROV["productsProvider\nStreamProvider< List<Product> >"]
        ADMIN_PROV["adminStatsProvider\nFutureProvider< AdminStats >"]
    end

    subgraph "Service Layer"
        AUTH_SVC["AuthService\nFirebase Auth"]
        PROD_SVC["ProductService\nFirestore"]
        CART_SVC["CartService\nFirestore"]
        ORDER_SVC["OrderService\nFirestore Transactions"]
        STORAGE_SVC["StorageService\nFirebase Storage"]
        FIRESTORE_SVC["FirestoreService\nCategories · Banners\nCoupons · Addresses\nReviews · Notifications"]
    end

    subgraph "Firebase Backend"
        FIREBASE_AUTH["Firebase Auth"]
        FIRESTORE["Cloud Firestore"]
        STORAGE["Firebase Storage"]
        FCM["Cloud Messaging"]
        ANALYTICS["Analytics + Crashlytics"]
    end

    MAIN --> USER_NAV
    MAIN --> ADMIN_SHELL
    USER_NAV --> AUTH & HOME & PRODUCTS & CART & ORDERS & PROFILE
    ADMIN_SHELL --> ADMIN

    AUTH --> AUTH_PROV
    PRODUCTS --> PROD_PROV
    CART --> CART_PROV
    CART --> WISH_PROV
    ORDERS --> ORDER_PROV
    ADMIN --> ADMIN_PROV

    AUTH_PROV --> AUTH_SVC
    PROD_PROV --> PROD_SVC
    CART_PROV --> CART_SVC
    ORDER_PROV --> ORDER_SVC
    ADMIN_PROV --> PROD_SVC
    PROFILE --> STORAGE_SVC

    AUTH_SVC --> FIREBASE_AUTH
    PROD_SVC --> FIRESTORE
    CART_SVC --> FIRESTORE
    ORDER_SVC --> FIRESTORE
    STORAGE_SVC --> STORAGE
    FIRESTORE_SVC --> FIRESTORE
```

---

## Directory Structure

```
shopnexa/
│
├── .env                        ← Development secrets (gitignored)
├── .env.production             ← Production secrets (gitignored)
├── .env.example                ← Commit this — shows required keys
├── firestore.rules             ← Firestore security rules
├── storage.rules               ← Firebase Storage security rules
│
└── lib/
    ├── main.dart               ← Entry: load .env → Firebase → runApp
    ├── firebase_options.dart   ← Reads keys from AppEnv (dynamic)
    │
    ├── core/
    │   ├── config/
    │   │   └── app_env.dart    ← Typed getters for all .env values
    │   ├── constants/
    │   │   └── app_constants.dart  ← Business constants (from AppEnv)
    │   ├── theme/
    │   │   ├── app_colors.dart     ← Deep Violet + Amber palette
    │   │   ├── app_text_styles.dart
    │   │   └── app_theme.dart      ← Light + Dark Material 3 themes
    │   ├── routes/
    │   │   ├── app_router.dart     ← GoRouter with auth redirect
    │   │   └── route_names.dart    ← All route path constants
    │   ├── services/
    │   │   └── local_storage_service.dart  ← SharedPreferences wrapper
    │   ├── errors/
    │   │   └── app_exception.dart  ← Typed error hierarchy
    │   └── utils/
    │       ├── formatters.dart     ← Currency, date, status formatters
    │       └── validators.dart     ← Form field validators
    │
    ├── data/
    │   ├── models/                 ← Pure Dart models (fromMap/toMap)
    │   │   ├── user_model.dart
    │   │   ├── product_model.dart
    │   │   ├── category_model.dart
    │   │   ├── order_model.dart
    │   │   ├── cart_item_model.dart
    │   │   ├── address_model.dart
    │   │   ├── coupon_model.dart
    │   │   ├── banner_model.dart
    │   │   └── review_model.dart
    │   └── services/               ← All Firebase logic (no UI)
    │       ├── auth_service.dart
    │       ├── product_service.dart
    │       ├── cart_service.dart
    │       ├── wishlist_service.dart
    │       ├── order_service.dart  ← Atomic transactions
    │       ├── storage_service.dart
    │       └── firestore_services.dart  ← Category/Banner/Coupon/etc.
    │
    ├── features/                   ← Feature-first modules
    │   ├── auth/                   ← Splash, Onboarding, Login, Register…
    │   ├── home/                   ← HomeScreen, MainNavigationScreen
    │   ├── products/               ← ProductDetail, ProductProvider
    │   ├── categories/             ← CategoriesScreen, CategoryProducts
    │   ├── search/                 ← SearchScreen with debounce
    │   ├── wishlist/               ← WishlistScreen, WishlistProvider
    │   ├── cart/                   ← CartScreen, CartProvider
    │   ├── checkout/               ← Checkout flow (4 screens)
    │   ├── orders/                 ← MyOrders, OrderDetail, Tracking
    │   ├── profile/                ← Profile, EditProfile, Addresses…
    │   ├── reviews/                ← AddReview (star + photos)
    │   └── admin/
    │       ├── dashboard/          ← AdminShellScreen, Dashboard, More
    │       ├── products/           ← AdminProducts, AddEditProduct
    │       ├── categories/         ← AdminCategories, AddEditCategory
    │       ├── orders/             ← AdminOrders, AdminOrderDetail
    │       ├── customers/          ← AdminCustomers, CustomerDetail
    │       ├── coupons/            ← AdminCoupons, AddEditCoupon
    │       └── banners/            ← AdminBanners, AddBanner
    │
    └── shared/
        └── widgets/                ← Reusable UI atoms
            ├── product_card.dart
            ├── section_header.dart
            ├── empty_state_widget.dart
            ├── status_badge.dart
            └── app_error_widget.dart
```

---

## Data Flow Diagram

```mermaid
sequenceDiagram
    participant UI as Flutter UI
    participant RV as Riverpod Provider
    participant SVC as Service Layer
    participant FS as Cloud Firestore
    participant ST as Firebase Storage

    UI->>RV: ref.watch(cartProvider)
    RV->>SVC: CartService.streamCart(userId)
    SVC->>FS: .snapshots() stream
    FS-->>SVC: Real-time updates
    SVC-->>RV: List<CartItem>
    RV-->>UI: Rebuild with new data

    Note over UI,FS: Checkout — Atomic Transaction

    UI->>RV: ref.read(orderNotifier).placeOrder()
    RV->>SVC: OrderService.createOrder()
    SVC->>FS: runTransaction { decrement stock + write order }
    FS-->>SVC: Transaction committed
    SVC-->>RV: OrderModel (with ID)
    RV-->>UI: Navigate to OrderSuccess

    Note over UI,ST: Image Upload

    UI->>SVC: StorageService.uploadProductImage()
    SVC->>ST: putFile() with retry
    ST-->>SVC: Download URL
    SVC-->>UI: imageUrl (stored in Firestore)
```

---

## Firebase Collections

```mermaid
erDiagram
    users {
        string uid PK
        string fullName
        string email
        string phone
        string profileImage
        string role
        bool isBlocked
        timestamp createdAt
    }
    users ||--o{ addresses : has
    users ||--o{ cart : contains
    users ||--o{ wishlist : contains
    users ||--o{ notifications : receives

    addresses {
        string id PK
        string fullName
        string phone
        string line1
        string city
        string state
        string pincode
        bool isDefault
    }

    products {
        string id PK
        string name
        string brand
        string categoryId FK
        number price
        number discountPrice
        number stock
        array images
        array colors
        array sizes
        bool isActive
        bool isFeatured
        bool isFlashSale
        number rating
    }
    products ||--o{ reviews : has

    reviews {
        string id PK
        string userId FK
        string orderId FK
        number rating
        string review
        array images
        bool isApproved
    }

    categories {
        string id PK
        string name
        string image
        bool isActive
        bool isFeatured
        number order
    }

    orders {
        string id PK
        string userId FK
        string userName
        string userEmail
        array items
        number totalAmount
        string orderStatus
        string paymentMethod
        string paymentStatus
        string trackingNumber
        object shippingAddress
        timestamp createdAt
    }

    coupons {
        string id PK
        string code
        string discountType
        number discountValue
        number minOrderAmount
        number usageLimit
        number usedCount
        timestamp expiryDate
        bool isActive
    }

    banners {
        string id PK
        string imageUrl
        string title
        string actionUrl
        bool isActive
        number order
    }
```

---

## Screen Map

```mermaid
flowchart LR
    SPLASH([Splash]) --> ONBOARD([Onboarding])
    ONBOARD --> LOGIN([Login])
    LOGIN --> REG([Register])
    LOGIN --> FORGOT([Forgot Password])
    LOGIN --> HOME

    subgraph "Customer App"
        HOME([Home]) <--> CATS([Categories])
        HOME <--> WISH([Wishlist])
        HOME <--> PROFILE([Profile])
        HOME --> PROD([Product Detail])
        HOME --> SEARCH([Search])
        PROD --> CART([Cart])
        PROD --> REVIEW([Add Review])
        CATS --> CAT_PROD([Category Products])
        CAT_PROD --> PROD
        CART --> CHECKOUT([Checkout])
        CHECKOUT --> ADDR_SEL([Address Selection])
        ADDR_SEL --> ADD_ADDR([Add Address])
        CHECKOUT --> SUCCESS([Order Success])
        PROFILE --> EDIT_PROF([Edit Profile])
        PROFILE --> MY_ADDR([My Addresses])
        PROFILE --> NOTIF([Notifications])
        PROFILE --> SETTINGS([Settings])
        PROFILE --> MY_ORDERS([My Orders])
        MY_ORDERS --> ORD_DETAIL([Order Detail])
        ORD_DETAIL --> TRACKING([Order Tracking])
    end

    subgraph "Admin Panel"
        ADMIN_DASH([Dashboard]) <--> ADMIN_PROD([Products])
        ADMIN_DASH <--> ADMIN_ORD([Orders])
        ADMIN_DASH <--> ADMIN_CUST([Customers])
        ADMIN_DASH <--> MORE([More])
        ADMIN_PROD --> ADD_PROD([Add / Edit Product])
        ADMIN_ORD --> ORD_DTL([Order Detail + Status])
        ADMIN_CUST --> CUST_DTL([Customer Detail])
        MORE --> ADMIN_CATS([Categories])
        MORE --> COUPONS([Coupons])
        MORE --> BANNERS([Banners])
        ADMIN_CATS --> ADD_CAT([Add / Edit Category])
        COUPONS --> ADD_COUP([Add / Edit Coupon])
        BANNERS --> ADD_BAN([Add Banner])
    end

    LOGIN --> ADMIN_DASH
```

---

## Environment Setup (.env)

The Flutter app loads public configuration from `assets/config/app.env` in
debug builds and `assets/config/app.production.env` in release builds. These
files are bundled into the app and must contain no secrets. Stripe server keys
are Firebase Functions secrets; the mobile publishable key is a dart define.

```
shopnexa/
├── assets/config/app.env             ← Public development settings
├── assets/config/app.production.env  ← Public release settings
├── functions/                        ← Trusted checkout and webhook
└── .env.example                      ← Settings template
```

### Available variables

| Variable | Type | Description |
|---|---|---|
| `APP_NAME` | string | App title shown in OS |
| `APP_ENVIRONMENT` | `development\|staging\|production` | Controls debug banner, Crashlytics |
| `FIREBASE_ANDROID_API_KEY` | string | Android Firebase API key |
| `FIREBASE_IOS_API_KEY` | string | iOS Firebase API key |
| `FIREBASE_WEB_API_KEY` | string | Web Firebase API key |
| `DEFAULT_DELIVERY_CHARGE` | float | Shipping charge in ₹ |
| `FREE_DELIVERY_THRESHOLD` | float | Cart total for free shipping |
| `DEFAULT_TAX_RATE` | float | GST % applied at checkout |
| `LOW_STOCK_THRESHOLD` | int | Admin alert when stock ≤ this |
| `STRIPE_PUBLISHABLE_KEY` | dart define | Stripe publishable key for mobile builds; see [Stripe setup](docs/STRIPE_SETUP.md) |
| `GOOGLE_MAPS_API_KEY` | string | Maps autocomplete |
| `ENABLE_CRASHLYTICS` | bool | Send crashes to Firebase |
| `ENABLE_ANALYTICS` | bool | Track events in Firebase |

### How env loading works

```
main()
  └─ AppEnv.load('assets/config/app.env')  ← flutter_dotenv reads asset
       └─ AppEnv.firebaseAndroidApiKey  ← typed getter
            └─ DefaultFirebaseOptions.android  ← passed to Firebase.initializeApp()
```

---

## Getting Started

### Prerequisites
- Flutter 3.4+
- Dart 3.0+
- Firebase CLI
- FlutterFire CLI

### 1 · Clone & install

```bash
git clone https://github.com/yourname/shopnexa.git
cd shopnexa
cp .env.example .env       # fill in your values
flutter pub get
```

### 2 · Setup Firebase

```bash
# Install FlutterFire CLI (one-time)
dart pub global activate flutterfire_cli

# Configure for your Firebase project
flutterfire configure --project=your-firebase-project-id
```

Then fill in the generated keys into your `.env` file.

### 3 · Enable required Firebase services

| Service | Required setting |
|---|---|
| Authentication | Enable Email/Password + Google Sign-In |
| Firestore | Create database, deploy `firestore.rules` |
| Storage | Create bucket, deploy `storage.rules` |
| Cloud Messaging | Enable (no extra config needed) |

### 4 · Deploy security rules

```bash
firebase deploy --only firestore:rules,storage
```

### 5 · Create first admin user

After registering through the app, manually update the user document in Firestore:

```json
// Firestore → users/{your-uid}
{
  "role": "admin",
  "isBlocked": false
}
```

Navigate to `/admin/dashboard` in the app to access the admin panel.

### 6 · Run

```bash
# Development (uses .env)
flutter run

# Production build (uses assets/config/app.production.env)
flutter run --dart-define=ENV=production
# OR
flutter build apk --release
```

### Windows Developer Mode (if on Windows)
```
start ms-settings:developers   ← Enable Developer Mode for symlink support
flutter pub get
```

---

## Security Rules

### Firestore (`firestore.rules`)

| Collection | Customer | Admin |
|---|---|---|
| `users/{uid}` | Read/write own only; cannot change `role` or `isBlocked` | Full access |
| `users/{uid}/cart` | Own only | — |
| `users/{uid}/wishlist` | Own only | — |
| `users/{uid}/addresses` | Own only | Read |
| `products` | Read active only | Full CRUD |
| `products/{id}/reviews` | Read approved + own | Full CRUD |
| `categories` | Read active only | Full CRUD |
| `orders` | Read own, create own, cancel own if pending | Full access |
| `coupons` | Read active only (for validation) | Full CRUD |
| `banners` | Read active only | Full CRUD |

### Storage (`storage.rules`)

| Path | Public Read | Write |
|---|---|---|
| `products/**` | ✅ | Admin only, max 10 MB |
| `categories/**` | ✅ | Admin only, max 10 MB |
| `banners/**` | ✅ | Admin only, max 10 MB |
| `profiles/{uid}/**` | ✅ | Owner only, max 5 MB |
| `reviews/**` | ✅ | Authenticated, max 5 MB |

---

## Color Palette

| Token | Hex | Usage |
|---|---|---|
| `primary` | `#6C3CE1` | Buttons, active states, brand |
| `primaryLight` | `#9B72F8` | Dark theme primary |
| `primaryDark` | `#4A1FA8` | Pressed states |
| `accent` | `#F59E0B` | Badges, highlights, flash sale |
| `success` | `#10B981` | Delivered status, stock OK |
| `error` | `#EF4444` | Errors, cancelled, delete |
| `warning` | `#F59E0B` | Low stock, pending orders |
| `info` | `#3B82F6` | Confirmed orders |
| `darkBackground` | `#0F0F1A` | Dark mode scaffold |
| `darkSurface` | `#1A1A2E` | Dark mode cards |

---

## License

MIT © 2024 ShopNexa. See [LICENSE](LICENSE) for details.

---

<p align="center">
  Built with ❤️ using Flutter + Firebase
</p>
