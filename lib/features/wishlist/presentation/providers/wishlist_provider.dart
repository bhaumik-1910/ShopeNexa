import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/services/wishlist_service.dart';
import '../../../../data/models/wishlist_item_model.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

String _resolveUserId(Ref ref) {
  final user = ref.watch(currentUserProvider).valueOrNull;
  if (user != null && user.uid.isNotEmpty) return user.uid;
  return 'guest';
}

final wishlistProvider = StreamProvider<List<WishlistItemModel>>((ref) {
  final userId = _resolveUserId(ref);
  return ref.watch(wishlistServiceProvider).streamWishlist(userId);
});

final wishlistIdsProvider = StreamProvider<Set<String>>((ref) {
  final userId = _resolveUserId(ref);
  return ref.watch(wishlistServiceProvider).streamWishlistIds(userId);
});

class WishlistNotifier extends StateNotifier<AsyncValue<void>> {
  final WishlistService _wishlistService;
  final Ref _ref;

  WishlistNotifier(this._wishlistService, this._ref)
      : super(const AsyncValue.data(null));

  String _getUserId() {
    final user = _ref.read(currentUserProvider).valueOrNull;
    if (user != null && user.uid.isNotEmpty) return user.uid;
    return 'guest';
  }

  /// Toggles item in wishlist. Returns true if added, false if removed.
  Future<bool> toggle(WishlistItemModel item) async {
    final userId = _getUserId();
    final isWishlisted = await _wishlistService.isWishlisted(userId, item.productId);
    if (isWishlisted) {
      await _wishlistService.removeFromWishlist(userId, item.productId);
      return false;
    } else {
      await _wishlistService.addToWishlist(userId, item);
      return true;
    }
  }

  Future<void> remove(String productId) async {
    final userId = _getUserId();
    await _wishlistService.removeFromWishlist(userId, productId);
  }
}

final wishlistNotifierProvider =
    StateNotifierProvider<WishlistNotifier, AsyncValue<void>>((ref) {
  return WishlistNotifier(ref.watch(wishlistServiceProvider), ref);
});
