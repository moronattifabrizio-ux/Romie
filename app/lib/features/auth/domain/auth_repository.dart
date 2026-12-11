import 'auth_user.dart';

/// Resultado de un registro.
enum SignUpOutcome {
  /// El proyecto exige confirmar el correo: no hay sesión todavía.
  confirmationRequired,

  /// Sesión iniciada directamente (confirmación desactivada).
  signedIn,
}

/// Contrato de autenticación. Implementaciones: Supabase y Mock.
/// Todas las operaciones lanzan [AuthFailure] ante errores esperados.
abstract interface class AuthRepository {
  /// Emite el usuario actual al suscribirse y luego cada cambio.
  Stream<AuthUser?> authStateChanges();

  AuthUser? get currentUser;

  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> resendConfirmation(String email);

  Future<void> signOut();
}
