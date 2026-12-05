class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName = '',
    this.photoUrl = '',
    this.emailVerified = true,
    this.providerIds = const [],
  });
  final String uid, email, displayName, photoUrl;
  final bool emailVerified;
  final List<String> providerIds;
}

abstract class AuthGateway {
  bool get isDemo;
  Stream<AppUser?> authStateChanges();
  Future<void> signIn(String email, String password);
  Future<void> signInWithGoogle();
  Future<void> signUp(String name, String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> sendEmailVerification();
  Future<void> refreshUser();
  Future<void> dispose();
}
