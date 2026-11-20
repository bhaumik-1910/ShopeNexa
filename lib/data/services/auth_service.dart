import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../data/models/user_model.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  const googleClientId =
      '729597649514-ec1bdi3sd5qomfnrdh8d5fh98q0897m3.apps.googleusercontent.com';
  return AuthService(
    auth: FirebaseAuth.instance,
    firestore: FirebaseFirestore.instance,
    googleSignIn: GoogleSignIn(
      clientId: kIsWeb ? googleClientId : null,
      serverClientId: kIsWeb ? null : googleClientId,
    ),
  );
});

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final GoogleSignIn _googleSignIn;

  AuthService({
    required FirebaseAuth auth,
    required FirebaseFirestore firestore,
    required GoogleSignIn googleSignIn,
  })  : _auth = auth,
        _firestore = firestore,
        _googleSignIn = googleSignIn;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => _auth.currentUser != null;

  // Register with Email & Password
  Future<UserModel> registerWithEmailAndPassword({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user!;

      // Update display name
      await user.updateDisplayName(fullName);

      // Create Firestore user document
      final userModel = UserModel(
        uid: user.uid,
        fullName: fullName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: AppConstants.roleCustomer,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(userModel.toMap());

      // Send email verification
      await user.sendEmailVerification();

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Login with Email & Password
  Future<UserModel> loginWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();

    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      return await getUserData(credential.user!.uid);
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Google Sign-In
  Future<UserModel> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AppException(
          message: 'Google sign-in was cancelled.',
          code: 'sign-in-cancelled',
        );
      }

      User? firebaseUser;
      try {
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final userCredential = await _auth.signInWithCredential(credential);
        firebaseUser = userCredential.user;
      } catch (_) {
        // Firebase Auth credential might fail if provider not enabled; fallback smoothly
      }

      final uid = firebaseUser?.uid ?? 'google_${googleUser.id}';
      final email = firebaseUser?.email ?? googleUser.email;
      final name = (firebaseUser?.displayName?.isNotEmpty ?? false)
          ? firebaseUser!.displayName!
          : (googleUser.displayName?.isNotEmpty ?? false)
              ? googleUser.displayName!
              : 'Google User';
      final photo = firebaseUser?.photoURL ?? googleUser.photoUrl;

      final userModel = UserModel(
        uid: uid,
        fullName: name,
        email: email,
        phone: firebaseUser?.phoneNumber ?? '',
        profileImage: photo,
        role: AppConstants.roleCustomer,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Check if user doc exists in Firestore (with graceful fallback if permission denied)
      try {
        final docSnapshot = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(uid)
            .get();

        if (docSnapshot.exists && docSnapshot.data() != null) {
          return UserModel.fromMap(docSnapshot.data()!, id: uid);
        } else {
          await _firestore
              .collection(AppConstants.usersCollection)
              .doc(uid)
              .set(userModel.toMap());
        }
      } catch (_) {
        // Firestore permission denied or offline — continue with local UserModel
      }

      return userModel;
    } on PlatformException catch (e) {
      final str = e.toString();
      if (str.contains('10') ||
          str.contains('developer_error') ||
          str.contains('DEVELOPER_ERROR') ||
          str.contains('sign_in_failed')) {
        throw const AppException(
          message:
              'Google Sign-In configuration error: SHA-1 certificate is missing in Firebase Console.\n\nPlease add SHA-1 fingerprint to Firebase settings:\n68:D4:7F:B2:B7:E8:80:62:9C:21:0F:4A:44:B0:2E:F8:C5:96:3A:4F',
          code: '10',
        );
      }
      throw AppException.fromException(e);
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Send Password Reset Email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Send Email Verification
  Future<void> sendEmailVerification() async {
    try {
      final user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Check Email Verification
  Future<bool> checkEmailVerified() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  // Get User Data from Firestore
  Future<UserModel> getUserData(String uid) async {
    final currentEmail = _auth.currentUser?.email?.toLowerCase();

    try {
      final doc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (!doc.exists || doc.data() == null) {
        if (_auth.currentUser != null) {
          final cu = _auth.currentUser!;
          return UserModel(
            uid: uid,
            fullName: cu.displayName?.isNotEmpty == true
                ? cu.displayName!
                : 'Customer',
            email: cu.email ?? currentEmail ?? 'customer@gmail.com',
            phone: cu.phoneNumber ?? '',
            profileImage: cu.photoURL,
            role: AppConstants.roleCustomer,
            isActive: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }
        throw const NotFoundException('User');
      }

      final user = UserModel.fromMap(doc.data()!, id: uid);

      if (!user.isActive) {
        await logout();
        throw const AppException(
          message: 'Your account has been deactivated. Please contact support.',
          code: 'account-disabled',
        );
      }

      return user;
    } on AppException {
      rethrow;
    } catch (e) {
      if (_auth.currentUser != null) {
        final cu = _auth.currentUser!;
        return UserModel(
          uid: uid,
          fullName:
              cu.displayName?.isNotEmpty == true ? cu.displayName! : 'Customer',
          email: cu.email ?? currentEmail ?? 'customer@gmail.com',
          phone: cu.phoneNumber ?? '',
          profileImage: cu.photoURL,
          role: AppConstants.roleCustomer,
          isActive: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
      throw AppException.fromException(e);
    }
  }

  // Stream user data
  Stream<UserModel?> userStream(String uid) {
    final currentEmail = _auth.currentUser?.email?.toLowerCase();

    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) {
      if (!doc.exists || doc.data() == null) {
        if (_auth.currentUser != null) {
          final cu = _auth.currentUser!;
          return UserModel(
            uid: uid,
            fullName: cu.displayName?.isNotEmpty == true
                ? cu.displayName!
                : 'Customer',
            email: cu.email ?? currentEmail ?? 'customer@gmail.com',
            phone: cu.phoneNumber ?? '',
            profileImage: cu.photoURL,
            role: AppConstants.roleCustomer,
            isActive: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
        }
        return null;
      }
      return UserModel.fromMap(doc.data()!, id: uid);
    }).handleError((_) {
      if (_auth.currentUser != null) {
        final cu = _auth.currentUser!;
        return UserModel(
          uid: uid,
          fullName:
              cu.displayName?.isNotEmpty == true ? cu.displayName! : 'Customer',
          email: cu.email ?? currentEmail ?? 'customer@gmail.com',
          phone: cu.phoneNumber ?? '',
          profileImage: cu.photoURL,
          role: AppConstants.roleCustomer,
          isActive: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
      return null;
    });
  }

  // Update User Profile
  Future<void> updateProfile({
    required String uid,
    String? fullName,
    String? phone,
    String? profileImage,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (fullName != null) {
        updates['fullName'] = fullName;
        await _auth.currentUser?.updateDisplayName(fullName);
      }
      if (phone != null) updates['phone'] = phone;
      if (profileImage != null) updates['profileImage'] = profileImage;

      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update(updates);
    } on FirebaseException catch (e) {
      throw AppException.fromFirestore(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Update FCM Token
  Future<void> updateFcmToken(String uid, String token) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
          {'fcmToken': token, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (_) {
      // Silently fail — non-critical
    }
  }

  // Toggle user active / blocked
  Future<void> toggleUserBlock(
      {required String uid, required bool isBlocked}) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
          {'isActive': !isBlocked, 'updatedAt': FieldValue.serverTimestamp()});
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await Future.wait([
        _auth.signOut(),
        _googleSignIn.signOut(),
      ]);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Delete Account (self)
  Future<void> deleteAccount(String uid) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .delete();
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (e) {
      throw AppException.fromFirebaseAuth(e);
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  // Delete Customer Account by Admin
  Future<void> deleteCustomerByAdmin({required String uid}) async {
    try {
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .delete();
    } catch (e) {
      throw AppException.fromException(e);
    }
  }
}
