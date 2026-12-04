import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../constants/app_constants.dart';
import '../../data/models/cart_item_model.dart';

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  throw UnimplementedError('Must be overridden with SharedPreferences instance');
});

class LocalStorageService {
  final SharedPreferences _prefs;

  LocalStorageService(this._prefs);

  // Onboarding
  bool get isOnboardingDone => _prefs.getBool(AppConstants.keyOnboardingDone) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(AppConstants.keyOnboardingDone, true);

  // Theme
  String get themeMode => _prefs.getString(AppConstants.keyThemeMode) ?? 'system';
  Future<void> setThemeMode(String mode) => _prefs.setString(AppConstants.keyThemeMode, mode);

  // Recent Searches
  List<String> get recentSearches {
    return _prefs.getStringList(AppConstants.keyRecentSearches) ?? [];
  }

  Future<void> addRecentSearch(String query) async {
    final searches = recentSearches;
    searches.remove(query);
    searches.insert(0, query);
    if (searches.length > 10) searches.removeLast();
    await _prefs.setStringList(AppConstants.keyRecentSearches, searches);
  }

  Future<void> clearRecentSearches() async {
    await _prefs.remove(AppConstants.keyRecentSearches);
  }

  // Cart Persistence per User
  String _cartKey(String? userId) {
    if (userId != null && userId.isNotEmpty && userId != 'guest') {
      return 'shopnexa_cart_$userId';
    }
    return 'shopnexa_cart_guest';
  }

  List<CartItemModel> getCartItems([String? userId]) {
    try {
      final key = _cartKey(userId);
      final raw = _prefs.getString(key);
      if (raw != null && raw.isNotEmpty) {
        final List list = jsonDecode(raw);
        return list
            .map((e) => CartItemModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveCartItems(List<CartItemModel> items, [String? userId]) async {
    try {
      final key = _cartKey(userId);
      final list = items.map((e) => e.toJson()).toList();
      await _prefs.setString(key, jsonEncode(list));
      // Remove legacy shared cart key if exists
      if (_prefs.containsKey('shopnexa_user_cart')) {
        await _prefs.remove('shopnexa_user_cart');
      }
    } catch (_) {}
  }

  Future<void> clearCart([String? userId]) async {
    try {
      final key = _cartKey(userId);
      await _prefs.remove(key);
      if (_prefs.containsKey('shopnexa_user_cart')) {
        await _prefs.remove('shopnexa_user_cart');
      }
    } catch (_) {}
  }

  /// Removes personal data that older versions mirrored into plain-text
  /// SharedPreferences (orders with delivery addresses, saved addresses, the
  /// admin's copy of every customer) plus locally-faked product/coupon
  /// overlays. Firestore (with its own offline cache) is the source of truth.
  Future<void> purgeLegacyData() async {
    const exact = {
      'local_saved_addresses',
      'local_customers_cache',
      'local_custom_products',
      'local_updated_products',
      'local_deleted_product_ids',
      'local_saved_coupons',
      'shopnexa_user_orders',
    };
    for (final key in _prefs.getKeys().toList()) {
      if (exact.contains(key) || key.startsWith('shopnexa_orders_')) {
        await _prefs.remove(key);
      }
    }
  }

  // FCM Token
  String? get fcmToken => _prefs.getString(AppConstants.keyFcmToken);
  // Admin Session
  bool get isAdminLoggedIn => _prefs.getBool('admin_logged_in') ?? false;
  Future<void> setAdminLoggedIn(bool val) => _prefs.setBool('admin_logged_in', val);

  // Generic
  Future<void> setString(String key, String value) => _prefs.setString(key, value);
  String? getString(String key) => _prefs.getString(key);

  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);
  bool? getBool(String key) => _prefs.getBool(key);

  Future<void> setInt(String key, int value) => _prefs.setInt(key, value);
  int? getInt(String key) => _prefs.getInt(key);

  Future<void> remove(String key) => _prefs.remove(key);

  Future<void> clearAll() async {
    final onboardingDone = isOnboardingDone;
    await _prefs.clear();
    if (onboardingDone) await setOnboardingDone();
  }
}
