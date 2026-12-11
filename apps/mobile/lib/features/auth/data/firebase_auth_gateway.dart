import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/security_log.dart';
import '../domain/auth_gateway.dart';
import '../domain/customer.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({required this.auth, required this.firestore});

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;

  static Customer? _toCustomer(User? user) {
    if (user == null || user.email == null) return null;
    final name = (user.displayName ?? '').trim();
    return Customer(
      name: name.isEmpty ? user.email!.split('@').first : name,
      email: user.email!.toLowerCase(),
    );
  }

  @override
  Customer? get current => _toCustomer(auth.currentUser);

  @override
  Stream<Customer?> get changes => auth.authStateChanges().map(_toCustomer);

  @override
  Future<void> signInWithGoogle() async {
    final provider = GoogleAuthProvider()..addScope('email');
    try {
      // One path for Android and web: Android opens a Custom Tab, web a popup.
      if (kIsWeb) {
        await auth.signInWithPopup(provider);
      } else {
        await auth.signInWithProvider(provider);
      }
      logSecurityEvent('auth.login_ok', level: 'info');
    } on FirebaseAuthException catch (error) {
      logSecurityEvent('auth.login_failed', fields: {'code': error.code});
      throw AuthFailure(_message(error.code));
    }
  }

  @override
  Future<void> signOut() async {
    await auth.signOut();
    logSecurityEvent('auth.logout', level: 'info');
  }

  @override
  Future<bool> isStaff() async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return false;
    // Errors propagate so the kitchen screen can offer a retry.
    return (await firestore.doc('admins/$uid').get()).exists;
  }

  static String _message(String code) => switch (code) {
    'web-context-canceled' ||
    'popup-closed-by-user' ||
    'canceled' => 'Masuk dibatalkan.',
    'network-request-failed' => 'Tidak ada koneksi. Coba lagi.',
    'operation-not-allowed' => 'Masuk dengan Google belum diaktifkan.',
    _ => 'Gagal masuk dengan Google. Coba lagi.',
  };
}
