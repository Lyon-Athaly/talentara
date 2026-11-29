import 'package:firebase_auth/firebase_auth.dart';

import '../repositories/auth_gateway.dart';
import 'firebase_errors.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;
  @override
  bool get isDemo => false;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) =>
        user == null ? null : AppUser(uid: user.uid, email: user.email ?? ''),
  );

  @override
  Future<void> signIn(String email, String password) => firebaseGuard(() async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  });

  @override
  Future<void> signOut() => firebaseGuard(_auth.signOut);

  @override
  Future<void> resetPassword(String email) =>
      firebaseGuard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  // Instance FirebaseAuth dimiliki SDK; subscription dimiliki AppState.
  @override
  Future<void> dispose() async {}
}
