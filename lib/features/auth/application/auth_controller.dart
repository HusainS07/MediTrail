import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/services/firebase_service.dart';

final authControllerProvider = Provider<AuthController>((ref) {
  return AuthController(ref.watch(firebaseServiceProvider));
});

class AuthController {
  const AuthController(this._firebaseService);

  final FirebaseService _firebaseService;

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _firebaseService.signInWithEmail(email: email, password: password);
  }

  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
  }) async {
    return _firebaseService.createUserWithEmail(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _firebaseService.signOut();
  }

  Future<void> resetPassword({required String email}) async {
    await _firebaseService.resetPassword(email: email);
  }
}
