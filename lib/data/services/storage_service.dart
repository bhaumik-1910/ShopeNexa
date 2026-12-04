import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:uuid/uuid.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(storage: FirebaseStorage.instance);
});

class StorageService {
  final FirebaseStorage _storage;
  final _uuid = const Uuid();

  StorageService({required FirebaseStorage storage}) : _storage = storage;

  // Upload product image
  Future<String> uploadProductImage({
    required String productId,
    required File file,
  }) async {
    return _uploadFile(
      path: 'products/$productId/${_uuid.v4()}${path.extension(file.path)}',
      file: file,
    );
  }

  // Upload category image
  Future<String> uploadCategoryImage({
    required String categoryId,
    required File file,
  }) async {
    return _uploadFile(
      path: 'categories/$categoryId/${_uuid.v4()}${path.extension(file.path)}',
      file: file,
    );
  }

  // Upload banner image
  Future<String> uploadBannerImage({
    required String bannerId,
    required File file,
  }) async {
    return _uploadFile(
      path: 'banners/$bannerId/${_uuid.v4()}${path.extension(file.path)}',
      file: file,
    );
  }

  // Upload user profile image
  Future<String> uploadProfileImage({
    required String userId,
    required File file,
  }) async {
    // Delete old profile images first
    try {
      final ref = _storage.ref('${AppConstants.profileImagesPath}/$userId/');
      final items = await ref.listAll();
      for (final item in items.items) {
        await item.delete();
      }
    } catch (_) {}

    return _uploadFile(
      path: '${AppConstants.profileImagesPath}/$userId/${_uuid.v4()}${path.extension(file.path)}',
      file: file,
    );
  }

  // Upload review image. [reviewId] is the reviewer's uid (the review document
  // id), which the storage rules require so users can't touch each other's files.
  Future<String> uploadReviewImage({
    required String reviewId,
    required File file,
  }) async {
    return _uploadFile(
      path: 'reviews/$reviewId/${_uuid.v4()}${path.extension(file.path)}',
      file: file,
    );
  }

  // Upload multiple product images
  Future<List<String>> uploadMultipleProductImages({
    required String productId,
    required List<File> files,
    void Function(double progress)? onProgress,
  }) async {
    final urls = <String>[];
    for (int i = 0; i < files.length; i++) {
      final url = await uploadProductImage(
        productId: productId,
        file: files[i],
      );
      urls.add(url);
      onProgress?.call((i + 1) / files.length);
    }
    return urls;
  }

  // Delete file by URL
  Future<void> deleteFileByUrl(String url) async {
    try {
      final ref = _storage.refFromURL(url);
      await ref.delete();
    } on FirebaseException catch (e) {
      // A missing file is fine; anything else (e.g. permission-denied) is
      // worth knowing about instead of being swallowed.
      if (e.code != 'object-not-found') {
        debugPrint('⚠️ [StorageService] delete failed (${e.code}): $url');
      }
    } catch (e) {
      debugPrint('⚠️ [StorageService] delete failed: $e');
    }
  }

  // Delete multiple files
  Future<void> deleteMultipleFiles(List<String> urls) async {
    await Future.wait(urls.map((url) => deleteFileByUrl(url)));
  }

  // Generic upload with progress
  Future<String> _uploadFile({
    required String path,
    required File file,
    void Function(double)? onProgress,
  }) async {
    try {
      final ref = _storage.ref(path);
      final uploadTask = ref.putFile(
        file,
        SettableMetadata(
          contentType: _getContentType(file.path),
        ),
      );

      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((event) {
          final progress = event.bytesTransferred / event.totalBytes;
          onProgress(progress);
        });
      }

      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } on FirebaseException catch (e) {
      throw AppException.fromFirestore(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  String _getContentType(String filePath) {
    final ext = path.extension(filePath).toLowerCase();
    switch (ext) {
      case '.jpg':
      case '.jpeg':
        return 'image/jpeg';
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.gif':
        return 'image/gif';
      case '.heic':
        return 'image/heic';
      case '.heif':
        return 'image/heif';
      case '.bmp':
        return 'image/bmp';
      default:
        return 'application/octet-stream';
    }
  }
}
