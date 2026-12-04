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
  //
  // A session is only created when Firebase Auth accepts the Google
  // credential. There is deliberately no "local only" fallback identity: such
  // a session had no Firebase credentials, so every protected Firestore call
  // would fail while the UI behaved as if the user were signed in.
  Future<UserModel> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw const AppException(
          message: 'Google sign-in was cancelled.',
          code: 'sign-in-cancelled',
        );
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw const AppException(
          message: 'Google sign-in failed. Please try again.',
          code: 'google-sign-in-failed',
        );
      }

      final uid = firebaseUser.uid;
      final userModel = UserModel(
        uid: uid,
        fullName: (firebaseUser.displayName?.isNotEmpty ?? false)
            ? firebaseUser.displayName!
            : (googleUser.displayName?.isNotEmpty ?? false)
                ? googleUser.displayName!
                : 'Google User',
        email: firebaseUser.email ?? googleUser.email,
        phone: firebaseUser.phoneNumber ?? '',
        profileImage: firebaseUser.photoURL ?? googleUser.photoUrl,
        role: AppConstants.roleCustomer,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      try {
        final docRef =
            _firestore.collection(AppConstants.usersCollection).doc(uid);
        final docSnapshot = await docRef.get();
        if (docSnapshot.exists && docSnapshot.data() != null) {
          return UserModel.fromMap(docSnapshot.data()!, id: uid);
        }
        await docRef.set(userModel.toMap());
      } on FirebaseException {
        // Profile read/write failed (e.g. briefly offline). The user IS
        // authenticated with Firebase, so continue with the basic profile.
      }

      return userModel;
    } on PlatformException catch (e) {
      final str = e.toString();
      if (str.contains('ApiException: 10') ||
          str.contains('DEVELOPER_ERROR') ||
          str.contains('developer_error')) {
        throw const AppException(
          message:
              'Google Sign-In is not configured for this build: add the SHA-1 fingerprint of this build in the Firebase Console.',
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
            email: cu.email ?? currentEmail ?? '',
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
          email: cu.email ?? currentEmail ?? '',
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
            email: cu.email ?? currentEmail ?? '',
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
          email: cu.email ?? currentEmail ?? '',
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
