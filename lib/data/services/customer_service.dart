import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/local_storage_service.dart';
import '../../data/models/user_model.dart';

final customerServiceProvider = Provider<CustomerService>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return CustomerService(
    firestore: FirebaseFirestore.instance,
    storage: storage,
  );
});

class CustomerService {
  final FirebaseFirestore _firestore;
  final LocalStorageService _storage;
  final StreamController<List<UserModel>> _controller =
      StreamController<List<UserModel>>.broadcast();

  final List<UserModel> _customers = [];

  CustomerService({
    required FirebaseFirestore firestore,
    required LocalStorageService storage,
  })  : _firestore = firestore,
        _storage = storage {
    _loadFromStorage();
    // Attempt background sync with Firebase registered users
    Timer.run(() => syncWithFirebase());
  }

  void _loadFromStorage() {
    try {
      final rawList = _storage.getString('local_customers_cache');
      if (rawList != null && rawList.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(rawList);
        _customers.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            final user = UserModel.fromMap(item);
            // Filter out old seed/fake customers and admins
            if (!user.uid.startsWith('cust_seed_') &&
                !user.isAdmin &&
                user.email.toLowerCase() != 'admin@gmail.com') {
              _customers.add(user);
            }
          }
        }
      }
    } catch (_) {}
    _saveToStorage();
  }

  void _saveToStorage() {
    try {
      final list = _customers
          .where((c) => !c.uid.startsWith('cust_seed_') && !c.isAdmin)
          .map((c) => c.toJson())
          .toList();
      _storage.setString('local_customers_cache', jsonEncode(list));
    } catch (_) {}
  }

  List<UserModel> getAllCustomers() => List.unmodifiable(_customers);

  /// Fetch registered users directly from Firebase Firestore and merge
  Future<List<UserModel>> syncWithFirebase() async {
    try {
      final snapshot = await _firestore
          .collection(AppConstants.usersCollection)
          .get();

      if (snapshot.docs.isNotEmpty) {
        for (final doc in snapshot.docs) {
          final data = doc.data();
          final user = UserModel.fromMap(data, id: doc.id);
          if (!user.isAdmin &&
              user.email.toLowerCase() != 'admin@gmail.com' &&
              !user.uid.startsWith('cust_seed_')) {
            final idx = _customers.indexWhere((c) =>
                c.uid == user.uid ||
                c.email.toLowerCase() == user.email.toLowerCase());
            if (idx >= 0) {
              _customers[idx] = user;
            } else {
              _customers.add(user);
            }
          }
        }
        _customers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _saveToStorage();
        if (!_controller.isClosed) {
          _controller.add(List.from(_customers));
        }
      }
    } catch (_) {
      // Offline or Firestore API permission restricted
    }
    return List.unmodifiable(_customers);
  }

  // Stream all real registered customers
  Stream<List<UserModel>> streamCustomers() {
    // Emit current real registered customers immediately
    Timer.run(() {
      if (!_controller.isClosed) {
        _controller.add(List.from(_customers));
      }
      syncWithFirebase();
    });

    // Also listen to Firestore collection if accessible
    try {
      _firestore
          .collection(AppConstants.usersCollection)
          .snapshots()
          .listen((snapshot) {
        bool changed = false;
        for (final doc in snapshot.docs) {
          final user = UserModel.fromMap(doc.data(), id: doc.id);
          if (!user.isAdmin &&
              user.email.toLowerCase() != 'admin@gmail.com' &&
              !user.uid.startsWith('cust_seed_')) {
            final idx = _customers.indexWhere((c) =>
                c.uid == user.uid ||
                c.email.toLowerCase() == user.email.toLowerCase());
            if (idx >= 0) {
              _customers[idx] = user;
            } else {
              _customers.add(user);
            }
            changed = true;
          }
        }
        if (changed) {
          _customers.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          _saveToStorage();
          if (!_controller.isClosed) {
            _controller.add(List.from(_customers));
          }
        }
      }, onError: (_) {});
    } catch (_) {}

    return _controller.stream;
  }

  // Register or record customer when they log in / sign up
  Future<void> recordCustomer(UserModel user) async {
    // Ignore admins and fake seeds
    if (user.isAdmin ||
        user.email.toLowerCase() == 'admin@gmail.com' ||
        user.uid.startsWith('cust_seed_')) {
      return;
    }

    final index = _customers.indexWhere((c) =>
        c.uid == user.uid ||
        c.email.toLowerCase() == user.email.toLowerCase());

    if (index >= 0) {
      _customers[index] = user;
    } else {
      _customers.insert(0, user);
    }

    _saveToStorage();
    if (!_controller.isClosed) {
      _controller.add(List.from(_customers));
    }

    // Try Firestore update in background
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(user.toMap(), SetOptions(merge: true));
    } catch (_) {}
  }

  // Toggle user block / unblock
  Future<void> toggleUserBlock({required String uid, required bool isBlocked}) async {
    final index = _customers.indexWhere((c) => c.uid == uid);
    if (index >= 0) {
      _customers[index] = _customers[index].copyWith(isActive: !isBlocked);
      _saveToStorage();
      if (!_controller.isClosed) {
        _controller.add(List.from(_customers));
      }
    }

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({'isActive': !isBlocked, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (_) {}
  }

  // Delete customer permanently by Admin
  Future<void> deleteCustomer(String uid) async {
    _customers.removeWhere((c) => c.uid == uid);
    _saveToStorage();
    if (!_controller.isClosed) {
      _controller.add(List.from(_customers));
    }

    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .delete();
    } catch (_) {}
  }

  void dispose() {
    _controller.close();
  }
}
