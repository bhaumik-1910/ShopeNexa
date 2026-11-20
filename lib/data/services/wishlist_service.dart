import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/local_storage_service.dart';
import '../../data/models/wishlist_item_model.dart';

final wishlistServiceProvider = Provider<WishlistService>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return WishlistService(
    firestore: FirebaseFirestore.instance,
    storage: storage,
  );
});

class WishlistService {
  final FirebaseFirestore _firestore;
  final LocalStorageService _storage;

  final Map<String, List<WishlistItemModel>> _memoryWishlists = {};
  final Map<String, StreamController<List<WishlistItemModel>>> _controllers = {};
  final Set<String> _listeningUsers = {};

  WishlistService({
    required FirebaseFirestore firestore,
    required LocalStorageService storage,
  })  : _firestore = firestore,
        _storage = storage;

  CollectionReference _wishlistRef(String userId) => _firestore
      .collection(AppConstants.usersCollection)
      .doc(userId)
      .collection(AppConstants.wishlistSubcollection);

  StreamController<List<WishlistItemModel>> _getController(String userId) {
    if (!_controllers.containsKey(userId) || _controllers[userId]!.isClosed) {
      _controllers[userId] = StreamController<List<WishlistItemModel>>.broadcast();
    }
    return _controllers[userId]!;
  }

  void _notify(String userId) {
    final controller = _getController(userId);
    final items = List<WishlistItemModel>.unmodifiable(_memoryWishlists[userId] ?? []);
    if (!controller.isClosed) {
      controller.add(items);
    }
  }

  List<WishlistItemModel> _loadFromStorage(String userId) {
    try {
      final raw = _storage.getString('wishlist_items_$userId');
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        return decoded
            .map((item) => WishlistItemModel.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _saveToStorage(String userId, List<WishlistItemModel> items) async {
    try {
      final encoded = jsonEncode(items.map((i) => i.toJson()).toList());
      await _storage.setString('wishlist_items_$userId', encoded);
    } catch (_) {}
  }

  // Stream wishlist (real-time, persistent local-first)
  Stream<List<WishlistItemModel>> streamWishlist(String userId) {
    final controller = _getController(userId);

    if (!_memoryWishlists.containsKey(userId)) {
      var loaded = _loadFromStorage(userId);
      if (loaded.isEmpty && userId != 'guest') {
        // Transfer or sync guest items if any
        final guestItems = _loadFromStorage('guest');
        if (guestItems.isNotEmpty) {
          loaded = List.from(guestItems);
          _saveToStorage(userId, loaded);
        }
      }
      _memoryWishlists[userId] = loaded;
    }

    Timer.run(() => _notify(userId));

    if (userId != 'guest' && !_listeningUsers.contains(userId)) {
      _listeningUsers.add(userId);
      try {
        _wishlistRef(userId)
            .orderBy('addedAt', descending: true)
            .snapshots()
            .listen((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            final items = snapshot.docs
                .map((doc) => WishlistItemModel.fromMap(
                    doc.data() as Map<String, dynamic>,
                    id: doc.id))
                .toList();
            _memoryWishlists[userId] = items;
            _saveToStorage(userId, items);
            _notify(userId);
          }
        }, onError: (_) {});
      } catch (_) {}
    }

    return controller.stream;
  }

  // Add to wishlist
  Future<void> addToWishlist(String userId, WishlistItemModel item) async {
    if (!_memoryWishlists.containsKey(userId)) {
      _memoryWishlists[userId] = _loadFromStorage(userId);
    }
    final currentList = _memoryWishlists[userId]!;
    final exists = currentList.any((i) => i.productId == item.productId);
    if (!exists) {
      currentList.insert(0, item);
      _notify(userId);
      await _saveToStorage(userId, currentList);
    }

    if (userId != 'guest') {
      try {
        await _wishlistRef(userId)
            .doc(item.productId)
            .set(item.toMap(), SetOptions(merge: true));
      } catch (_) {}
    }
  }

  // Remove from wishlist
  Future<void> removeFromWishlist(String userId, String productId) async {
    if (!_memoryWishlists.containsKey(userId)) {
      _memoryWishlists[userId] = _loadFromStorage(userId);
    }
    final currentList = _memoryWishlists[userId]!;
    currentList.removeWhere((i) => i.productId == productId);
    _notify(userId);
    await _saveToStorage(userId, currentList);

    if (userId != 'guest') {
      try {
        await _wishlistRef(userId).doc(productId).delete();
      } catch (_) {}
    }
  }

  // Check if product is wishlisted (instant, synchronous memory + storage check)
  Future<bool> isWishlisted(String userId, String productId) async {
    if (!_memoryWishlists.containsKey(userId)) {
      _memoryWishlists[userId] = _loadFromStorage(userId);
    }
    return _memoryWishlists[userId]!.any((i) => i.productId == productId);
  }

  // Stream wishlist IDs for instant reactive lookup
  Stream<Set<String>> streamWishlistIds(String userId) {
    return streamWishlist(userId).map((items) => items.map((e) => e.productId).toSet());
  }

  // Get wishlist count
  Future<int> getWishlistCount(String userId) async {
    if (!_memoryWishlists.containsKey(userId)) {
      _memoryWishlists[userId] = _loadFromStorage(userId);
    }
    return (_memoryWishlists[userId] ?? []).length;
  }
}
