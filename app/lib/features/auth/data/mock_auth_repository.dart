import '../../../core/mock/mock_backend.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Auth en memoria. Simula la verificación de correo con [debugConfirmEmail].
class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db);
  final MockBackend _db;

  @override
  AuthUser? get currentUser => _db.currentUser;

  @override
  Stream<AuthUser?> authStateChanges() => _db.authStateChanges();

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    await _db.delay();
    final key = email.trim().toLowerCase();
    if (_db.accountsByEmail.containsKey(key)) {
      throw const AuthFailure(AuthFailureKind.emailAlreadyRegistered);
    }
    _db.createAccount(email: key, password: password, displayName: displayName);
    return SignUpOutcome.confirmationRequired;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _db.delay();
    final account = _db.accountsByEmail[email.trim().toLowerCase()];
    if (account == null || account.password != password) {
      throw const AuthFailure(AuthFailureKind.invalidCredentials);
    }
    if (!account.emailConfirmed) {
      throw const AuthFailure(AuthFailureKind.emailNotConfirmed);
    }
    _db.setCurrentUser(account.toAuthUser());
  }

  @override
  Future<void> resendConfirmation(String email) => _db.delay();

  @override
  Future<void> signOut() async {
    await _db.delay();
    _db.setCurrentUser(null);
  }

  /// Equivale a abrir el enlace del correo: confirma e inicia sesión.
  Future<void> debugConfirmEmail(String email) async {
    await _db.delay();
    final account = _db.accountsByEmail[email.trim().toLowerCase()];
    if (account == null) return;
    account.emailConfirmed = true;
    _db.setCurrentUser(account.toAuthUser());
  }
}
