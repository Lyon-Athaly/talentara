class AppUser {
  const AppUser({required this.uid, required this.email});
  final String uid, email;
}

abstract class AuthGateway {
  bool get isDemo;
  Stream<AppUser?> authStateChanges();
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> dispose();
}
