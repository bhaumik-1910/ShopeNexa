import 'package:firebase_auth/firebase_auth.dart';

class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  const AppException({
    required this.message,
    this.code,
    this.originalError,
  });

  @override
  String toString() => message;

  static AppException fromFirebaseAuth(FirebaseAuthException e) {
    final message = _firebaseAuthMessages[e.code] ?? 
        'An unexpected authentication error occurred. Please try again.';
    return AppException(message: message, code: e.code, originalError: e);
  }

  static AppException fromFirestore(FirebaseException e) {
    final message = _firestoreMessages[e.code] ??
        'A database error occurred. Please try again.';
    return AppException(message: message, code: e.code, originalError: e);
  }

  static AppException fromException(dynamic e) {
    if (e is AppException) return e;
    if (e is FirebaseAuthException) return fromFirebaseAuth(e);
    if (e is FirebaseException) return fromFirestore(e);
    
    final raw = e?.toString() ?? 'An unexpected error occurred.';
    if (raw.contains('network') || raw.contains('SocketException')) {
      return const AppException(
        message: 'No internet connection. Please check your network and try again.',
        code: 'network-error',
      );
    }

    if (raw.contains('developer_error') ||
        raw.contains('DEVELOPER_ERROR') ||
        raw.contains('ApiException: 10')) {
      return const AppException(
        message: 'Google Sign-In error (code 10): SHA-1 fingerprint is missing in Firebase Console.',
        code: '10',
      );
    }

    if (raw.contains('12500')) {
      return const AppException(
        message: 'Google Sign-In failed (code 12500): Please enable Google provider in Firebase Console.',
        code: '12500',
      );
    }

    final cleaned = raw
        .replaceAll('PlatformException(', '')
        .replaceAll('Exception:', '')
        .trim();

    return AppException(
      message: cleaned.isNotEmpty ? cleaned : 'Something went wrong. Please try again.',
      originalError: e,
    );
  }

  static const Map<String, String> _firebaseAuthMessages = {
    'user-not-found': 'No account found with this email address.',
    'wrong-password': 'Incorrect password. Please try again.',
    'email-already-in-use': 'An account with this email already exists.',
    'invalid-email': 'Please enter a valid email address.',
    'weak-password': 'Password is too weak. Use at least 8 characters with numbers and uppercase letters.',
    'user-disabled': 'This account has been disabled. Please contact support.',
    'too-many-requests': 'Too many failed attempts. Please try again later.',
    'operation-not-allowed': 'Email/Password sign-in is not enabled in Firebase Console. Please enable it in Firebase Console > Authentication > Sign-in method.',
    'account-exists-with-different-credential': 'An account with this email already exists with a different sign-in method.',
    'invalid-credential': 'The provided credentials are invalid or expired.',
    'network-request-failed': 'Network error. Please check your connection.',
    'requires-recent-login': 'Please log in again to complete this action.',
    'email-not-verified': 'Please verify your email address first.',
    'invalid-verification-code': 'Invalid verification code.',
    'quota-exceeded': 'Service temporarily unavailable. Please try again later.',
    'INVALID_LOGIN_CREDENTIALS': 'Invalid email or password.',
  };

  static const Map<String, String> _firestoreMessages = {
    'permission-denied': 'You do not have permission to perform this action.',
    'not-found': 'The requested data was not found.',
    'already-exists': 'This record already exists.',
    'resource-exhausted': 'Service temporarily unavailable. Please try again.',
    'failed-precondition': 'Operation failed. Please try again.',
    'aborted': 'Operation was aborted. Please try again.',
    'out-of-range': 'Invalid value provided.',
    'unavailable': 'Service is temporarily unavailable. Please try again.',
    'data-loss': 'Data error occurred. Please try again.',
    'unauthenticated': 'Please sign in to continue.',
  };
}

/// The user dismissed the payment sheet. The pending order/PaymentIntent is
/// kept so a retry reuses it instead of creating another one.
class PaymentCancelledException extends AppException {
  const PaymentCancelledException()
      : super(message: 'Payment was cancelled.', code: 'payment-cancelled');
}

class NetworkException extends AppException {
  const NetworkException()
      : super(
          message: 'No internet connection. Please check your network.',
          code: 'network-error',
        );
}

class UnauthorizedException extends AppException {
  const UnauthorizedException()
      : super(
          message: 'You are not authorized to perform this action.',
          code: 'unauthorized',
        );
}

class NotFoundException extends AppException {
  const NotFoundException(String item)
      : super(
          message: '$item not found.',
          code: 'not-found',
        );
}

class ValidationException extends AppException {
  const ValidationException(String message)
      : super(message: message, code: 'validation-error');
}
