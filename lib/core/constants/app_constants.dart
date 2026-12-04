import '../config/app_env.dart';

/// Static app-wide constants.
/// Business values (charges, thresholds, limits) are read from AppEnv (.env).
class AppConstants {
  AppConstants._();

  // ── App Identity ──────────────────────────────────────────────────────────
  static String get appName => AppEnv.appName;
  static String get appVersion => AppEnv.appVersion;
  static String get currencySymbol => AppEnv.currencySymbol;
  static String get currencyCode => AppEnv.currencyCode;

  // ── Firestore Collections ─────────────────────────────────────────────────
  static const String usersCollection = 'users';
  static const String productsCollection = 'products';
  static const String categoriesCollection = 'categories';
  static const String subcategoriesCollection = 'subcategories';
  static const String ordersCollection = 'orders';
  static const String couponsCollection = 'coupons';
  static const String bannersCollection = 'banners';
  static const String settingsCollection = 'settings';
  static const String supportChatsCollection = 'support_chats';
  static const String supportMessagesSubcollection = 'messages';

  // ── User Sub-collections ──────────────────────────────────────────────────
  static const String cartSubcollection = 'cart';
  static const String wishlistSubcollection = 'wishlist';
  static const String addressesSubcollection = 'addresses';
  static const String notificationsSubcollection = 'notifications';

  // ── Product Sub-collections ───────────────────────────────────────────────
  static const String reviewsSubcollection = 'reviews';

  // ── Storage Paths ─────────────────────────────────────────────────────────
  static const String productImagesPath = 'products';
  static const String categoryImagesPath = 'categories';
  static const String bannerImagesPath = 'banners';
  static const String profileImagesPath = 'profiles';
  static const String reviewImagesPath = 'reviews';

  // ── User Roles ────────────────────────────────────────────────────────────
  static const String roleAdmin = 'admin';
  static const String roleCustomer = 'customer';

  // ── Order Statuses ────────────────────────────────────────────────────────
  static const String statusPending = 'pending';
  static const String statusConfirmed = 'confirmed';
  static const String statusPacked = 'packed';
  static const String statusShipped = 'shipped';
  static const String statusOutForDelivery = 'out_for_delivery';
  static const String statusDelivered = 'delivered';
  static const String statusCancelled = 'cancelled';
  static const String statusReturned = 'returned';

  static const List<String> orderStatuses = [
    statusPending,
    statusConfirmed,
    statusPacked,
    statusShipped,
    statusOutForDelivery,
    statusDelivered,
    statusCancelled,
    statusReturned,
  ];

  // ── Payment Methods ───────────────────────────────────────────────────────
  static const String paymentCOD = 'cod';
  static const String paymentUPI = 'upi';
  static const String paymentCard = 'card';

  // ── Payment Statuses ──────────────────────────────────────────────────────
  static const String paymentPending = 'pending';
  static const String paymentPaid = 'paid';
  static const String paymentFailed = 'failed';
  static const String paymentRefunded = 'refunded';

  // ── Discount Types ────────────────────────────────────────────────────────
  static const String discountPercentage = 'percentage';
  static const String discountFlat = 'flat';

  // ── Address Types ─────────────────────────────────────────────────────────
  static const String addressHome = 'home';
  static const String addressWork = 'work';
  static const String addressOther = 'other';

  // ── Local Storage Keys ────────────────────────────────────────────────────
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyThemeMode = 'theme_mode';
  static const String keyRecentSearches = 'recent_searches';
  static const String keyFcmToken = 'fcm_token';
  static const String keyUserId = 'user_id';
  static const String keyCartCache = 'cart_cache';

  // ── Checkout pricing ──────────────────────────────────────────────────────
  // These MUST match functions/checkout_math.js (the server is authoritative
  // and is what Stripe actually charges), so they are intentionally NOT
  // configurable from .env: an override would make the price shown in the
  // app differ from the amount charged.
  static const double defaultDeliveryCharge = 49.0;
  static const double freeDeliveryThreshold = 499.0;
  static const double defaultTaxRate = 18.0;

  // ── Business Values from .env ─────────────────────────────────────────────
  static int get lowStockThreshold => AppEnv.lowStockThreshold;

  // ── Pagination ────────────────────────────────────────────────────────────
  static int get pageSize => AppEnv.pageSize;
  static int get searchPageSize => AppEnv.searchPageSize;

  // ── Image Constraints ─────────────────────────────────────────────────────
  static int get maxImageSizeBytes => AppEnv.maxImageSizeBytes;
  static int get maxProductImages => AppEnv.maxProductImages;
  static int get maxReviewImages => AppEnv.maxReviewImages;

  // ── Default Categories ────────────────────────────────────────────────────
  static const List<String> defaultCategories = [
    'Electronics', 'Fashion', 'Shoes', 'Beauty', 'Grocery',
    'Sports', 'Furniture', 'Accessories', 'Toys', 'Books',
  ];
}
