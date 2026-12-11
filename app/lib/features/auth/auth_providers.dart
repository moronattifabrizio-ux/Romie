import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/backend_providers.dart';
import '../../core/mock/mock_backend.dart';
import 'data/mock_auth_repository.dart';
import 'data/supabase_auth_repository.dart';
import 'domain/auth_failure.dart';
import 'domain/auth_repository.dart';
import 'domain/auth_user.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final env = ref.watch(appEnvProvider);
  return env.isMock
      ? MockAuthRepository(ref.watch(mockBackendProvider))
      : SupabaseAuthRepository(ref.watch(supabaseClientProvider));
});

/// Usuario autenticado actual (o null).
final authUserProvider = StreamProvider<AuthUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges().distinct(),
);

/// Correo registrado que espera confirmación (no hay sesión todavía).
final pendingConfirmationEmailProvider =
    NotifierProvider<PendingConfirmationEmail, String?>(
      PendingConfirmationEmail.new,
    );

class PendingConfirmationEmail extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? email) => state = email;
}

/// Casos de uso de autenticación que la UI invoca.
final authControllerProvider = Provider<AuthController>(AuthController.new);

class AuthController {
  AuthController(this._ref);
  final Ref _ref;

  AuthRepository get _repo => _ref.read(authRepositoryProvider);
  PendingConfirmationEmail get _pending =>
      _ref.read(pendingConfirmationEmailProvider.notifier);

  Future<void> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final outcome = await _repo.signUp(
      email: email,
      password: password,
      displayName: displayName,
    );
    _pending.set(
      outcome == SignUpOutcome.confirmationRequired ? email.trim() : null,
    );
  }

  /// Si el correo no está confirmado, deja la sesión en "revisa tu correo".
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _repo.signIn(email: email, password: password);
      _pending.set(null);
    } on AuthFailure catch (f) {
      if (f.kind == AuthFailureKind.emailNotConfirmed) {
        _pending.set(email.trim());
      }
      rethrow;
    }
  }

  Future<void> resendConfirmation(String email) =>
      _repo.resendConfirmation(email);

  /// Regresa del estado "revisa tu correo" a la pantalla de bienvenida.
  void cancelPendingConfirmation() => _pending.set(null);

  Future<void> signOut() async {
    _pending.set(null);
    await _repo.signOut();
  }
}
