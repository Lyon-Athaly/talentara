/// Pesan yang aman ditampilkan ke pengguna, tanpa rincian akun atau token.
class AppFailure implements Exception {
  const AppFailure(this.message, {this.code = 'operation-failed'});
  final String message;
  final String code;
  @override
  String toString() => message;
}
