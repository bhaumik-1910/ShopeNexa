import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../mock/sample_ecommerce_data.dart';

final databaseSeederServiceProvider = Provider<DatabaseSeederService>((ref) {
  return DatabaseSeederService(firestore: FirebaseFirestore.instance);
});

class SeedResult {
  final bool success;
  final int productsCount;
  final int categoriesCount;
  final int bannersCount;
  final String? errorMessage;

  const SeedResult({
    required this.success,
    this.productsCount = 0,
    this.categoriesCount = 0,
    this.bannersCount = 0,
    this.errorMessage,
  });
}

class DatabaseSeederService {
  final FirebaseFirestore _firestore;

  DatabaseSeederService({required FirebaseFirestore firestore})
      : _firestore = firestore;

  CollectionReference get _productsRef =>
      _firestore.collection(AppConstants.productsCollection);
  CollectionReference get _categoriesRef =>
      _firestore.collection(AppConstants.categoriesCollection);
  CollectionReference get _bannersRef =>
      _firestore.collection(AppConstants.bannersCollection);

  /// Seed all 6 categories to Firebase Firestore
  Future<int> seedCategories() async {
    final categories = SampleEcommerceData.sampleCategories;
    final batch = _firestore.batch();

    for (final cat in categories) {
      final docRef = _categoriesRef.doc(cat.id);
      batch.set(docRef, cat.toMap(), SetOptions(merge: true));
    }

    await batch.commit();
    return categories.length;
  }

  /// Seed all banners to Firebase Firestore
  Future<int> seedBanners() async {
    final banners = SampleEcommerceData.sampleBanners;
    final batch = _firestore.batch();

    for (final banner in banners) {
      final docRef = _bannersRef.doc(banner.id);
      batch.set(docRef, banner.toMap(), SetOptions(merge: true));
    }

    await batch.commit();
    return banners.length;
  }

  /// Seed all products to Firebase Firestore (including 2026 editions)
  /// Uses batched writes of up to 400 operations per batch.
  Future<int> seedProducts({
    void Function(int current, int total)? onProgress,
  }) async {
    final products = SampleEcommerceData.sampleProducts;
    const batchSize = 400;
    int committed = 0;

    for (int i = 0; i < products.length; i += batchSize) {
      final end =
          (i + batchSize < products.length) ? i + batchSize : products.length;
      final chunk = products.sublist(i, end);

      final batch = _firestore.batch();
      for (final prod in chunk) {
        final docRef = _productsRef.doc(prod.id);
        batch.set(docRef, prod.toMap(), SetOptions(merge: true));
      }

      await batch.commit();
      committed += chunk.length;
      if (onProgress != null) {
        onProgress(committed, products.length);
      }
    }

    return products.length;
  }

  /// Seed operations require an existing, trusted administrator account.
  Future<void> _ensureAdminAuth() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      throw StateError('Sign in as an administrator to seed data.');
    }
    final user = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();
    if (user.data()?['role'] != AppConstants.roleAdmin) {
      throw StateError('Administrator access is required to seed data.');
    }
  }

  /// Run complete sync for Categories, Banners, and Products
  Future<SeedResult> seedAll({
    void Function(String stage, double progress)? onProgress,
  }) async {
    try {
      if (onProgress != null) {
        onProgress('Authenticating Admin Session...', 0.05);
      }
      await _ensureAdminAuth();

      if (onProgress != null) {
        onProgress('Uploading Categories...', 0.15);
      }
      final categoriesCount = await seedCategories();

      if (onProgress != null) {
        onProgress('Uploading Banners...', 0.25);
      }
      final bannersCount = await seedBanners();

      if (onProgress != null) {
        onProgress('Uploading 2026 Products Catalog...', 0.4);
      }

      final productsCount = await seedProducts(
        onProgress: (current, total) {
          if (onProgress != null) {
            final fraction = 0.4 + (0.6 * (current / total));
            onProgress('Uploading Products ($current / $total)...', fraction);
          }
        },
      );

      if (onProgress != null) {
        onProgress('Completed successfully!', 1.0);
      }

      return SeedResult(
        success: true,
        productsCount: productsCount,
        categoriesCount: categoriesCount,
        bannersCount: bannersCount,
      );
    } catch (e) {
      return SeedResult(
        success: false,
        errorMessage: e.toString(),
      );
    }
  }
}
