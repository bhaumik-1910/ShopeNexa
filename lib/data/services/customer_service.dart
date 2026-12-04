import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/firestore_write.dart';
import '../../data/models/user_model.dart';

final customerServiceProvider = Provider<CustomerService>((ref) {
  return CustomerService(firestore: FirebaseFirestore.instance);
});

/// Admin-facing view of registered customers.
///
/// The customer list is held in memory only. It used to be mirrored into
/// SharedPreferences (every customer's name, email and phone in plain text on
/// every device, including ordinary shoppers' phones) and was synced from a
/// constructor, which fired a request the security rules always reject for
/// non-admins. Syncing is now explicit and only admin screens trigger it.
class CustomerService {
  final FirebaseFirestore _firestore;
  final List<UserModel> _customers = [];

  CustomerService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference get _usersRef =>
      _firestore.collection(AppConstants.usersCollection);

  List<UserModel> getAllCustomers() => List.unmodifiable(_customers);

  bool _isCustomer(UserModel user) =>
      !user.isAdmin && user.email.toLowerCase() != 'admin@gmail.com';

  void _replaceAll(QuerySnapshot snapshot) {
    final fresh = <UserModel>[];
    for (final doc in snapshot.docs) {
      final user =
          UserModel.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
      if (_isCustomer(user)) fresh.add(user);
    }
    fresh.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _customers
      ..clear()
      ..addAll(fresh);
  }

  /// One-off fetch of registered users (admin only; no-op if not permitted).
  Future<List<UserModel>> syncWithFirebase() async {
    try {
      _replaceAll(await _usersRef.get());
    } catch (_) {
      // Not an admin, or offline.
    }
    return getAllCustomers();
  }

  /// Live customer list for admin screens. Cancelling the stream cancels the
  /// Firestore listener.
  Stream<List<UserModel>> streamCustomers() async* {
    yield getAllCustomers();
    try {
      await for (final snapshot in _usersRef.snapshots()) {
        _replaceAll(snapshot);
        yield getAllCustomers();
      }
    } catch (_) {
      yield getAllCustomers();
    }
  }

  /// Records a customer's profile when they sign in / sign up.
  Future<void> recordCustomer(UserModel user) async {
    if (!_isCustomer(user)) return;
    final index = _customers.indexWhere((c) => c.uid == user.uid);
    if (index >= 0) {
      _customers[index] = user;
    }
    try {
      await _usersRef
          .doc(user.uid)
          .set(user.toMap(), SetOptions(merge: true))
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      // Non-critical: the profile document is created at registration.
    }
  }

  Future<void> toggleUserBlock(
      {required String uid, required bool isBlocked}) async {
    await persistWrite(() => _usersRef.doc(uid).update(
        {'isActive': !isBlocked, 'updatedAt': FieldValue.serverTimestamp()}));
    final index = _customers.indexWhere((c) => c.uid == uid);
    if (index >= 0) {
      _customers[index] = _customers[index].copyWith(isActive: !isBlocked);
    }
  }

  Future<void> deleteCustomer(String uid) async {
    await persistWrite(() => _usersRef.doc(uid).delete());
    _customers.removeWhere((c) => c.uid == uid);
  }

  void dispose() {}
}
