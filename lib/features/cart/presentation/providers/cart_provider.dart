import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../data/models/cart_item_model.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

// Provider for active user ID for cart isolation
final activeCartUserIdProvider = Provider<String>((ref) {
  try {
    final localUser = ref.watch(localUserSessionProvider);
    if (localUser != null && localUser.uid.isNotEmpty) {
      return localUser.uid;
    }
  } catch (_) {}

  try {
    final authUser = ref.watch(authStateProvider).valueOrNull;
    if (authUser != null && authUser.uid.isNotEmpty) {
      return authUser.uid;
    }
  } catch (_) {}

  return 'guest';
});

class CartNotifier extends StateNotifier<AsyncValue<List<CartItemModel>>> {
  final LocalStorageService _storage;
  final String _userId;

  CartNotifier(this._storage, this._userId)
      : super(AsyncValue.data(_storage.getCartItems(_userId))) {
    _initCart();
  }

  void _initCart() async {
    if (_userId != 'guest') {
      await _fetchFirestoreCart(_userId);
    }
  }

  Future<void> _fetchFirestoreCart(String userId) async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(userId)
          .collection(AppConstants.cartSubcollection)
          .get();
      if (snapshot.docs.isNotEmpty) {
        final items = snapshot.docs
            .map((d) => CartItemModel.fromMap(d.data(), id: d.id))
            .toList();
        if (items.isNotEmpty) {
          state = AsyncValue.data(items);
          await _storage.saveCartItems(items, userId);
        }
      } else {
        // If firestore is empty, check local
        final local = _storage.getCartItems(userId);
        if (local.isNotEmpty) {
          state = AsyncValue.data(local);
          _syncFirestore();
        } else {
          state = const AsyncValue.data([]);
        }
      }
    } catch (_) {
      final local = _storage.getCartItems(userId);
      state = AsyncValue.data(local);
    }
  }

  Future<void> addToCart(CartItemModel item) async {
    final currentList = List<CartItemModel>.from(state.valueOrNull ?? []);

    // Check if same product + variant already exists
    final existingIndex = currentList.indexWhere((i) =>
        i.productId == item.productId &&
        i.selectedSize == item.selectedSize &&
        i.selectedColor == item.selectedColor);

    if (existingIndex >= 0) {
      final existing = currentList[existingIndex];
      final newQuantity = existing.quantity + item.quantity;
      currentList[existingIndex] = existing.copyWith(quantity: newQuantity);
    } else {
      currentList.add(item);
    }

    state = AsyncValue.data(currentList);
    await _storage.saveCartItems(currentList, _userId);
    _syncFirestore();
  }

  Future<void> updateQuantity(String itemId, int quantity) async {
    final currentList = List<CartItemModel>.from(state.valueOrNull ?? []);
    if (quantity <= 0) {
      await removeItem(itemId);
      return;
    }

    final index = currentList.indexWhere((i) => i.id == itemId);
    if (index >= 0) {
      currentList[index] = currentList[index].copyWith(quantity: quantity);
      state = AsyncValue.data(currentList);
      await _storage.saveCartItems(currentList, _userId);
      _syncFirestore();
    }
  }

  Future<void> removeItem(String itemId) async {
    final currentList = List<CartItemModel>.from(state.valueOrNull ?? []);
    currentList.removeWhere((i) => i.id == itemId);
    state = AsyncValue.data(currentList);
    await _storage.saveCartItems(currentList, _userId);
    _syncFirestore();
  }

  Future<void> clearCart() async {
    state = const AsyncValue.data([]);
    await _storage.clearCart(_userId);
    _syncFirestore();
  }

  void _syncFirestore() async {
    if (_userId == 'guest') return;
    try {
      final items = state.valueOrNull ?? [];
      final col = FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(_userId)
          .collection(AppConstants.cartSubcollection);

      final snapshot = await col.get();
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      for (final item in items) {
        batch.set(col.doc(item.id), item.toMap());
      }
      await batch.commit();
    } catch (_) {}
  }
}

// StateNotifierProvider for Cart - auto switches when active user changes
final cartNotifierProvider =
    StateNotifierProvider<CartNotifier, AsyncValue<List<CartItemModel>>>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  final userId = ref.watch(activeCartUserIdProvider);
  return CartNotifier(storage, userId);
});

// Main cartProvider watched by screens
final cartProvider = Provider<AsyncValue<List<CartItemModel>>>((ref) {
  return ref.watch(cartNotifierProvider);
});

// Cart count provider
final cartCountProvider = Provider<AsyncValue<int>>((ref) {
  return ref.watch(cartProvider).whenData((items) =>
      items.fold(0, (total, item) => total + item.quantity));
});

// Cart total provider
final cartTotalProvider = Provider<AsyncValue<double>>((ref) {
  return ref.watch(cartProvider).whenData((items) =>
      items.fold(0.0, (total, item) => total + item.subtotal));
});
