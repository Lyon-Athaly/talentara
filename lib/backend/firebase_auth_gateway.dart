import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/app_failure.dart';
import '../repositories/auth_gateway.dart';
import 'firebase_errors.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
    : _auth = auth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn.instance;
  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleInitialization;
  @override
  bool get isDemo => false;

  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_appUser);

  AppUser? _appUser(User? user) => user == null
      ? null
      : AppUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName ?? '',
          photoUrl: user.photoURL ?? '',
          emailVerified: user.emailVerified,
          providerIds: user.providerData
              .map((provider) => provider.providerId)
              .toSet()
              .toList(growable: false),
        );

  @override
  Future<void> signIn(String email, String password) => firebaseGuard(() async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  });

  Future<void> _initializeGoogle() => _googleInitialization ??= () async {
    const configuredClientId = String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
    );
    await _googleSignIn.initialize(
      serverClientId: configuredClientId.isEmpty ? null : configuredClientId,
    );
  }();

  @override
  Future<void> signInWithGoogle() async {
    try {
      await _initializeGoogle();
      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppFailure(
          'Google tidak memberikan token login. Periksa konfigurasi OAuth.',
          code: 'google-token-missing',
        );
      }
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const AppFailure('Login dengan Google dibatalkan.');
      }
      throw const AppFailure(
        'Login Google belum berhasil. Periksa SHA-1 dan OAuth Client ID.',
        code: 'google-sign-in-failed',
      );
    } catch (error) {
      throw firebaseFailure(error);
    }
  }

  @override
  Future<void> signUp(String name, String email, String password) =>
      firebaseGuard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        final user = credential.user;
        if (user == null) {
          throw const AppFailure('Akun belum berhasil dibuat.');
        }
        await user.updateDisplayName(name.trim());
        await user.sendEmailVerification();
        await user.reload();
      });

  @override
  Future<void> signOut() => firebaseGuard(() async {
    final usedGoogle = _auth.currentUser?.providerData.any(
      (provider) => provider.providerId == 'google.com',
    );
    await _auth.signOut();
    if (usedGoogle == true) {
      try {
        await _initializeGoogle();
        await _googleSignIn.signOut();
      } catch (_) {
        // Firebase sudah logout; kegagalan membersihkan pemilih akun tidak
        // boleh mempertahankan sesi aplikasi.
      }
    }
  });

  @override
  Future<void> resetPassword(String email) =>
      firebaseGuard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() => firebaseGuard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AppFailure('Silakan masuk terlebih dahulu.');
    if (!user.emailVerified) await user.sendEmailVerification();
  });

  @override
  Future<void> refreshUser() => firebaseGuard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AppFailure('Silakan masuk terlebih dahulu.');
    await user.reload();
    await _auth.currentUser?.getIdToken(true);
    await _auth.currentUser?.reload();
  });

  // Instance FirebaseAuth dimiliki SDK; subscription dimiliki AppState.
  @override
  Future<void> dispose() async {}
}
