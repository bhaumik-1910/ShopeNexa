import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/foundation.dart';

/// Central environment configuration.
/// All values are loaded from .env or .env.production at startup.
/// Never hardcode secrets — read from this class everywhere.
class AppEnv {
  AppEnv._();

  // ── Initialise ────────────────────────────────────────────────────────────

  /// Call once in main() before runApp.
  /// Pass [filename] to override (e.g. '.env.production').
  static Future<void> load({String filename = '.env'}) async {
    await dotenv.load(fileName: filename);
  }

  // ── Private helper ────────────────────────────────────────────────────────

  static String _get(String key, {String fallback = ''}) =>
      dotenv.env[key] ?? fallback;

  static int _getInt(String key, {required int fallback}) =>
      int.tryParse(_get(key)) ?? fallback;

  static bool _getBool(String key, {bool fallback = false}) {
    final val = _get(key).toLowerCase();
    return val == 'true'
        ? true
        : val == 'false'
            ? false
            : fallback;
  }

  // ── App Info ──────────────────────────────────────────────────────────────

  static String get appName => _get('APP_NAME', fallback: 'ShopNexa');
  static String get appVersion => _get('APP_VERSION', fallback: '1.0.0');
  static String get appBuildNumber => _get('APP_BUILD_NUMBER', fallback: '1');
  static String get appEnvironment =>
      _get('APP_ENVIRONMENT', fallback: 'development');
  static String get supportEmail =>
      _get('APP_SUPPORT_EMAIL', fallback: 'support@shopnexa.com');
  static String get website =>
      _get('APP_WEBSITE', fallback: 'https://shopnexa.com');

  static bool get isProduction => appEnvironment == 'production';
  static bool get isStaging => appEnvironment == 'staging';
  static bool get isDevelopment => appEnvironment == 'development';

  // ── Firebase — Android ────────────────────────────────────────────────────

  static String get firebaseAndroidApiKey => _get('FIREBASE_ANDROID_API_KEY');
  static String get firebaseAndroidAppId => _get('FIREBASE_ANDROID_APP_ID');
  static String get firebaseAndroidProjectId =>
      _get('FIREBASE_ANDROID_PROJECT_ID');
  static String get firebaseAndroidStorageBucket =>
      _get('FIREBASE_ANDROID_STORAGE_BUCKET');
  static String get firebaseAndroidMessagingSenderId =>
      _get('FIREBASE_ANDROID_MESSAGING_SENDER_ID');

  // ── Firebase — iOS ───────────────────────────────────────────────────────

  static String get firebaseIosApiKey => _get('FIREBASE_IOS_API_KEY');
  static String get firebaseIosAppId => _get('FIREBASE_IOS_APP_ID');
  static String get firebaseIosProjectId => _get('FIREBASE_IOS_PROJECT_ID');
  static String get firebaseIosStorageBucket =>
      _get('FIREBASE_IOS_STORAGE_BUCKET');
  static String get firebaseIosMessagingSenderId =>
      _get('FIREBASE_IOS_MESSAGING_SENDER_ID');
  static String get firebaseIosBundleId => _get('FIREBASE_IOS_BUNDLE_ID');

  // ── Firebase — Web ───────────────────────────────────────────────────────

  static String get firebaseWebApiKey => _get('FIREBASE_WEB_API_KEY');
  static String get firebaseWebAppId => _get('FIREBASE_WEB_APP_ID');
  static String get firebaseWebProjectId => _get('FIREBASE_WEB_PROJECT_ID');
  static String get firebaseWebStorageBucket =>
      _get('FIREBASE_WEB_STORAGE_BUCKET');
  static String get firebaseWebMessagingSenderId =>
      _get('FIREBASE_WEB_MESSAGING_SENDER_ID');
  static String get firebaseWebAuthDomain => _get('FIREBASE_WEB_AUTH_DOMAIN');
  static String get firebaseWebMeasurementId =>
      _get('FIREBASE_WEB_MEASUREMENT_ID');

  // ── Business Config ───────────────────────────────────────────────────────

  static String get currencySymbol => _get('CURRENCY_SYMBOL', fallback: '₹');
  static String get currencyCode => _get('CURRENCY_CODE', fallback: 'INR');
  static String get countryCode => _get('COUNTRY_CODE', fallback: 'IN');

  // Tax / delivery pricing lives in AppConstants (must match the Cloud
  // Function that computes the charged amount); it is not env-configurable.
  static int get lowStockThreshold =>
      _getInt('LOW_STOCK_THRESHOLD', fallback: 10);

  // ── Pagination ────────────────────────────────────────────────────────────

  static int get pageSize => _getInt('PAGE_SIZE', fallback: 20);
  static int get searchPageSize => _getInt('SEARCH_PAGE_SIZE', fallback: 15);

  // ── Storage ───────────────────────────────────────────────────────────────

  static int get maxImageSizeMb => _getInt('MAX_IMAGE_SIZE_MB', fallback: 5);
  static int get maxImageSizeBytes => maxImageSizeMb * 1024 * 1024;
  static int get maxProductImages => _getInt('MAX_PRODUCT_IMAGES', fallback: 6);
  static int get maxReviewImages => _getInt('MAX_REVIEW_IMAGES', fallback: 3);

  // Only the public test key may be read from a bundled debug asset.
  static String get stripePublishableKey {
    const fromBuild = String.fromEnvironment('STRIPE_PUBLISHABLE_KEY');
    if (fromBuild.isNotEmpty) return fromBuild;
    return _get('STRIPE_PUBLISHABLE_KEY');
  }

  // ── Development checkout (no Cloud Functions / Blaze plan) ───────────────
  // When the `createCheckoutOrder` function is not deployed, debug builds can
  // fall back to creating the order from the app and using a Stripe TEST
  // secret key supplied at build time:
  //   flutter run --dart-define-from-file=dart_defines.json
  // Release builds default to OFF (server-only checkout). Never put a live
  // (sk_live_) key here: anything in the app can be extracted.
  static const bool clientCheckoutEnabled =
      bool.fromEnvironment('CLIENT_CHECKOUT', defaultValue: kDebugMode);
  static const String stripeTestSecretKey =
      String.fromEnvironment('STRIPE_TEST_SECRET_KEY');

  // ── Google Maps ───────────────────────────────────────────────────────────

  static String get googleMapsApiKey => _get('GOOGLE_MAPS_API_KEY');

  // ── Feature Flags ─────────────────────────────────────────────────────────

  // On by default in release builds so production crashes are never lost.
  static bool get enableCrashlytics =>
      _getBool('ENABLE_CRASHLYTICS', fallback: kReleaseMode);
  static bool get enableAnalytics =>
      _getBool('ENABLE_ANALYTICS', fallback: false);
  static bool get debugLogRouter =>
      _getBool('DEBUG_LOG_ROUTER', fallback: true);

  // ── AI Customer Support (Groq) ─────────────────────────────────────────────

  static bool get enableAiSupport =>
      _getBool('ENABLE_AI_SUPPORT', fallback: true);
  // The Groq API key lives only in Cloud Functions (secret GROQ_API_KEY); the
  // app calls the `supportAiReply` function and never sees the key.
}
