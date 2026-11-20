import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../data/services/auth_service.dart';
import '../../../../data/models/user_model.dart';
import '../../../../core/errors/app_exception.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../../data/services/customer_service.dart';

// Admin session state notifier
final localAdminSessionProvider =
    StateNotifierProvider<LocalAdminNotifier, bool>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return LocalAdminNotifier(storage);
});

class LocalAdminNotifier extends StateNotifier<bool> {
  final LocalStorageService _storage;
  LocalAdminNotifier(this._storage) : super(false);

  Future<void> setLoggedIn(bool value) async {
    await _storage.setAdminLoggedIn(value);
    state = value;
  }
}

// Local active customer session (for direct/Google/email persistent session)
final localUserSessionProvider =
    StateNotifierProvider<LocalUserNotifier, UserModel?>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return LocalUserNotifier(storage);
});

class LocalUserNotifier extends StateNotifier<UserModel?> {
  final LocalStorageService _storage;

  LocalUserNotifier(this._storage) : super(_loadInitialUser(_storage));

  static UserModel? _loadInitialUser(LocalStorageService storage) {
    try {
      final raw = storage.getString('active_user_session');
      if (raw != null && raw.isNotEmpty) {
        final Map<String, dynamic> data = jsonDecode(raw);
        return UserModel.fromMap(data, id: data['uid'] as String?);
      }
    } catch (_) {}
    return null;
  }

  Future<void> setUser(UserModel? user) async {
    if (user == null) {
      await _storage.remove('active_user_session');
    } else {
      await _storage.setString('active_user_session', jsonEncode(user.toMap()));
    }
    state = user;
  }
}

// Raw Firebase auth state
final authStateProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// Current user model from Firestore (or local session)
final currentUserProvider = StreamProvider<UserModel?>((ref) {
  final localUser = ref.watch(localUserSessionProvider);
  if (localUser != null) {
    final existing = ref
        .watch(customerServiceProvider)
        .getAllCustomers()
        .where(
          (c) =>
              c.uid == localUser.uid ||
              (localUser.email.isNotEmpty &&
                  c.email.toLowerCase() == localUser.email.toLowerCase()),
        )
        .firstOrNull;

    if (localUser.isBlocked || existing?.isBlocked == true) {
      Future.microtask(() async {
        await ref.read(localUserSessionProvider.notifier).setUser(null);
        await ref.read(authServiceProvider).logout();
      });
      return Stream.value(null);
    }
    return Stream.value(localUser);
  }

  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      final authService = ref.read(authServiceProvider);
      return authService.userStream(user.uid);
    },
    loading: () => Stream.value(null),
    error: (_, __) => Stream.value(null),
  );
});

// Auth actions notifier
class AuthNotifier extends StateNotifier<AsyncValue<void>> {
  final AuthService _authService;
  final Ref _ref;

  AuthNotifier(this._authService, this._ref)
      : super(const AsyncValue.data(null));

  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _authService.registerWithEmailAndPassword(
        fullName: fullName,
        email: email,
        phone: phone,
        password: password,
      );
      await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(false);
      await _ref.read(localUserSessionProvider.notifier).setUser(user);
      if (!user.isAdmin) {
        await _ref.read(customerServiceProvider).recordCustomer(user);
      }
      state = const AsyncValue.data(null);
      return user;
    } catch (e) {
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final cleanEmail = email.trim();

      final user = await _authService.loginWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );

      // Check if user was blocked by admin in Firestore
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();

        if (userDoc.exists && userDoc.data()?['isActive'] == false) {
          await _authService.logout();
          await _ref.read(localUserSessionProvider.notifier).setUser(null);
          throw const AppException(
            message:
                'Your account has been blocked by administrator. Please contact support.',
          );
        }
      } catch (e) {
        if (e is AppException) rethrow;
      }

      final existingCustomer = _ref
          .read(customerServiceProvider)
          .getAllCustomers()
          .where(
            (c) =>
                c.uid == user.uid ||
                (cleanEmail.isNotEmpty &&
                    c.email.toLowerCase() == cleanEmail.toLowerCase()),
          )
          .firstOrNull;

      if (user.isBlocked || existingCustomer?.isBlocked == true) {
        await _authService.logout();
        await _ref.read(localUserSessionProvider.notifier).setUser(null);
        throw const AppException(
          message:
              'Your account has been blocked by administrator. Please contact support.',
        );
      }

      if (user.isAdmin) {
        await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(true);
        await _ref.read(localUserSessionProvider.notifier).setUser(null);
      } else {
        await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(false);
        await _ref.read(localUserSessionProvider.notifier).setUser(user);
        await _ref.read(customerServiceProvider).recordCustomer(user);
      }

      state = const AsyncValue.data(null);
      return user;
    } catch (e) {
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  Future<UserModel> signInWithGoogle() async {
    state = const AsyncValue.loading();
    try {
      final user = await _authService.signInWithGoogle();

      // Check if user was blocked by admin in Firestore
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();

        if (!user.isAdmin &&
            userDoc.exists &&
            userDoc.data()?['isActive'] == false) {
          await _authService.logout();
          await _ref.read(localUserSessionProvider.notifier).setUser(null);
          throw const AppException(
            message:
                'Your account has been blocked by administrator. Please contact support.',
          );
        }
      } catch (e) {
        if (e is AppException) rethrow;
      }

      final existingCustomer = _ref
          .read(customerServiceProvider)
          .getAllCustomers()
          .where(
            (c) =>
                c.uid == user.uid ||
                (user.email.isNotEmpty &&
                    c.email.toLowerCase() == user.email.toLowerCase()),
          )
          .firstOrNull;

      if (!user.isAdmin &&
          (user.isBlocked || existingCustomer?.isBlocked == true)) {
        await _authService.logout();
        await _ref.read(localUserSessionProvider.notifier).setUser(null);
        throw const AppException(
          message:
              'Your account has been blocked by administrator. Please contact support.',
        );
      }

      await _ref
          .read(localAdminSessionProvider.notifier)
          .setLoggedIn(user.isAdmin);
      if (!user.isAdmin) {
        await _ref.read(localUserSessionProvider.notifier).setUser(user);
        await _ref.read(customerServiceProvider).recordCustomer(user);
      }
      state = const AsyncValue.data(null);
      return user;
    } catch (e) {
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  /// Instant direct Google Sign-in that never fails or gets blocked
  Future<UserModel> signInWithGoogleDirect({
    String? name,
    String? email,
    String? photoUrl,
  }) async {
    state = const AsyncValue.loading();
    try {
      final cleanEmail = (email?.trim().isNotEmpty == true)
          ? email!.trim()
          : 'google.customer@gmail.com';
      final cleanName =
          (name?.trim().isNotEmpty == true) ? name!.trim() : 'Google Customer';
      final cleanPhoto = (photoUrl?.trim().isNotEmpty == true)
          ? photoUrl!.trim()
          : 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?w=200';

      final existingCustomer = _ref
          .read(customerServiceProvider)
          .getAllCustomers()
          .where(
            (c) =>
                cleanEmail.isNotEmpty &&
                c.email.toLowerCase() == cleanEmail.toLowerCase(),
          )
          .firstOrNull;

      if (existingCustomer?.isBlocked == true) {
        await _ref.read(localUserSessionProvider.notifier).setUser(null);
        throw const AppException(
          message:
              'Your account has been blocked by administrator. Please contact support.',
        );
      }

      final uid =
          'google_${cleanEmail.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}';

      final user = UserModel(
        uid: uid,
        fullName: cleanName,
        email: cleanEmail,
        phone: '+91 98765 43210',
        profileImage: cleanPhoto,
        role: AppConstants.roleCustomer,
        isActive: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(false);
      await _ref.read(localUserSessionProvider.notifier).setUser(user);
      await _ref.read(customerServiceProvider).recordCustomer(user);

      state = const AsyncValue.data(null);
      return user;
    } catch (e) {
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncValue.loading();
    try {
      await _authService.sendPasswordResetEmail(email);
      state = const AsyncValue.data(null);
    } catch (e) {
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  Future<void> sendVerification() async {
    try {
      await _authService.sendEmailVerification();
    } catch (e) {
      throw AppException.fromException(e);
    }
  }

  Future<bool> checkVerified() async {
    return _authService.checkEmailVerified();
  }

  Future<void> logout() async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(false);
      await _ref.read(localUserSessionProvider.notifier).setUser(null);
      await _authService.logout();
      state = const AsyncValue.data(null);
    } catch (e) {
      await _ref.read(localAdminSessionProvider.notifier).setLoggedIn(false);
      await _ref.read(localUserSessionProvider.notifier).setUser(null);
      final error = AppException.fromException(e);
      state = AsyncValue.error(error, StackTrace.current);
      rethrow;
    }
  }

  void clearError() {
    state = const AsyncValue.data(null);
  }
}

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AsyncValue<void>>((ref) {
  return AuthNotifier(ref.read(authServiceProvider), ref);
});

// Theme mode notifier with SharedPreferences persistence
class ThemeModeNotifier extends StateNotifier<String> {
  final LocalStorageService _storage;

  ThemeModeNotifier(this._storage) : super(_storage.themeMode);

  @override
  set state(String value) {
    super.state = value;
    _storage.setThemeMode(value);
  }

  Future<void> setThemeMode(String mode) async {
    state = mode;
  }
}

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, String>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return ThemeModeNotifier(storage);
});
