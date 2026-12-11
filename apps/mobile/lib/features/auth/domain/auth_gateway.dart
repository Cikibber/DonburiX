import 'customer.dart';

/// Real sign-in provider (Firebase Auth with Google). Null in demo mode and
/// in tests, where [SessionNotifier] keeps its local simulated login.
abstract interface class AuthGateway {
  Customer? get current;
  Stream<Customer?> get changes;
  Future<void> signInWithGoogle();
  Future<void> signOut();

  /// Kitchen staff = signed in and listed in `admins/{uid}`.
  Future<bool> isStaff();
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}
