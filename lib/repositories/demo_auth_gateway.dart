import 'dart:async';

import '../domain/app_failure.dart';
import 'auth_gateway.dart';

/// Hanya digunakan oleh main_demo.dart dan pengujian, tidak oleh main.dart.
class DemoAuthGateway implements AuthGateway {
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _user;
  @override
  bool get isDemo => true;
  @override
  Stream<AppUser?> authStateChanges() => Stream.multi((output) {
    final subscription = _changes.stream.listen(
      output.add,
      onError: output.addError,
    );
    output.add(_user);
    output.onCancel = subscription.cancel;
  });
  @override
  Future<void> signIn(String email, String password) async {
    if (email.trim().toLowerCase() != 'hr@talentara.demo' ||
        password != 'Demo123!') {
      throw const AppFailure(
        'Gunakan akun demo yang tertera pada halaman login.',
      );
    }
    _user = const AppUser(
      uid: 'demo_hr',
      email: 'hr@talentara.demo',
      displayName: 'HR Demo',
      providerIds: ['password'],
    );
    _changes.add(_user);
  }

  @override
  Future<void> signInWithGoogle() async {
    throw const AppFailure('Login Google tidak digunakan pada mode demo.');
  }

  @override
  Future<void> signUp(String name, String email, String password) async {
    throw const AppFailure('Pendaftaran akun tidak digunakan pada mode demo.');
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _changes.add(null);
  }

  @override
  Future<void> resetPassword(String email) async {
    throw const AppFailure('Mode demo menggunakan kata sandi Demo123!');
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> refreshUser() async {}

  @override
  Future<void> dispose() => _changes.close();
}
