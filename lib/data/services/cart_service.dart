import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../data/models/cart_item_model.dart';

final cartServiceProvider = Provider<CartService>((ref) {
  return CartService(firestore: FirebaseFirestore.instance);
});

class CartService {
  final FirebaseFirestore _firestore;

  // In-memory cart store per user/guest for instant, 100% reliable local-first operations
  final Map<String, List<CartItemModel>> _memoryCarts = {};
  final Map<String, StreamController<List<CartItemModel>>> _controllers = {};
  final Set<String> _listeningUsers = {};

  CartService({required FirebaseFirestore firestore}) : _firestore = firestore;

  CollectionReference _cartRef(String userId) => _firestore
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.cartSubcollection);

  StreamController<List<CartItemModel>> _getController(String userId) {
    if (!_controllers.containsKey(userId) || _controllers[userId]!.isClosed) {
      _controllers[userId] = StreamController<List<CartItemModel>>.broadcast();
    }
    return _controllers[userId]!;
  }

  void _notify(String userId) {
    final controller = _getController(userId);
    final items = List<CartItemModel>.unmodifiable(_memoryCarts[userId] ?? []);
    if (!controller.isClosed) {
      controller.add(items);
    }
  }

  // Stream cart items (real-time, local-first with Firestore sync)
  Stream<List<CartItemModel>> streamCart(String userId) {
    final controller = _getController(userId);

    // Initial emit of cached items
    _memoryCarts.putIfAbsent(userId, () => []);
    Timer.run(() => _notify(userId));

    // Listen to Firestore in background if not already listening and user is authenticated
    if (userId != 'guest' && !_listeningUsers.contains(userId)) {
      _listeningUsers.add(userId);
      try {
        _cartRef(userId)
            .orderBy('addedAt', descending: false)
            .snapshots()
            .listen(
          (snapshot) {
            final items = snapshot.docs
                .map((doc) => CartItemModel.fromMap(
                    doc.data() as Map<String, dynamic>,
                    id: doc.id))
                .toList();
            _memoryCarts[userId] = items;
            _notify(userId);
          },
          onError: (err) {
            // Firestore not available or permission denied; continue using memory cart safely
          },
        );
      } catch (_) {
        // Fallback silently to in-memory store
      }
    }

    return controller.stream;
  }

  // Add to cart
  Future<void> addToCart(String userId, CartItemModel item) async {
    final currentList = _memoryCarts.putIfAbsent(userId, () => []);

    // Check if same product + variant already exists in memory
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

    _notify(userId);

    // Sync to Firestore in background if online and registered
    if (userId != 'guest') {
      _syncItemToFirestore(userId, item);
    }
  }

  Future<void> _syncItemToFirestore(String userId, CartItemModel item) async {
    try {
      final existing = await _cartRef(userId)
          .where('productId', isEqualTo: item.productId)
          .where('selectedSize', isEqualTo: item.selectedSize)
          .where('selectedColor', isEqualTo: item.selectedColor)
          .get();

      if (existing.docs.isNotEmpty) {
        final existingDoc = existing.docs.first;
        final currentQty = (existingDoc.data() as Map<String, dynamic>)['quantity'] as int? ?? 1;
        await _cartRef(userId)
            .doc(existingDoc.id)
            .update({'quantity': currentQty + item.quantity});
      } else {
        await _cartRef(userId).doc(item.id).set(item.toMap());
      }
    } catch (_) {
      // Offline or permissions pending; memory cart is already preserved
    }
  }

  // Update quantity
  Future<void> updateQuantity(String userId, String itemId, int quantity) async {
    final currentList = _memoryCarts.putIfAbsent(userId, () => []);
    if (quantity <= 0) {
      await removeFromCart(userId, itemId);
      return;
    }

    final index = currentList.indexWhere((i) => i.id == itemId);
    if (index >= 0) {
      currentList[index] = currentList[index].copyWith(quantity: quantity);
      _notify(userId);
    }

    if (userId != 'guest') {
      try {
        await _cartRef(userId).doc(itemId).update({'quantity': quantity});
      } catch (_) {}
    }
  }

  // Remove from cart
  Future<void> removeFromCart(String userId, String itemId) async {
    final currentList = _memoryCarts.putIfAbsent(userId, () => []);
    currentList.removeWhere((i) => i.id == itemId);
    _notify(userId);

    if (userId != 'guest') {
      try {
        await _cartRef(userId).doc(itemId).delete();
      } catch (_) {}
    }
  }

  // Clear cart
  Future<void> clearCart(String userId) async {
    _memoryCarts[userId] = [];
    _notify(userId);

    if (userId != 'guest') {
      try {
        final snapshot = await _cartRef(userId).get();
        final batch = _firestore.batch();
        for (final doc in snapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      } catch (_) {}
    }
  }

  // Get cart count
  Future<int> getCartCount(String userId) async {
    final list = _memoryCarts[userId];
    if (list != null && list.isNotEmpty) {
      return list.fold<int>(0, (int sum, CartItemModel i) => sum + i.quantity);
    }
    return 0;
  }
}
