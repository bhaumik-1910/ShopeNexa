import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../errors/app_exception.dart';

/// Runs a Firestore write and reports real failures to the caller.
///
/// Firestore's offline persistence queues writes made while offline, so the
/// returned future may legitimately never complete without a connection. We
/// therefore treat a [TimeoutException] as "queued for sync" (not an error),
/// but surface server rejections such as `permission-denied` instead of
/// swallowing them (which used to make the UI report success for writes that
/// were never saved).
Future<void> persistWrite(
  Future<void> Function() write, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  try {
    await write().timeout(timeout);
  } on TimeoutException {
    // Offline: the SDK keeps the write queued and syncs it later.
  } on FirebaseException catch (e) {
    throw AppException.fromFirestore(e);
  }
}
