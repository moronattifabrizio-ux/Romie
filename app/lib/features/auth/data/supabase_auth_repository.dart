import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../../core/utils/streams.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Deep link al que regresa el enlace de confirmación del correo
/// (configurado en AndroidManifest.xml, Info.plist y supabase/config.jsonc).
const authRedirectUrl = 'app.romie://login-callback';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);
  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  static AuthUser? _map(User? u) => u == null
      ? null
      : AuthUser(
          id: u.id,
          email: u.email ?? '',
          emailConfirmed: u.emailConfirmedAt != null,
          displayName: u.userMetadata?['display_name'] as String?,
        );

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() => startWith(
    () => currentUser,
    _auth.onAuthStateChange.map((s) => _map(s.session?.user)),
  );

  @override
  Future<SignUpOutcome> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _guard(() async {
    final res = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': displayName.trim()},
      emailRedirectTo: kIsWeb ? null : authRedirectUrl,
    );
    return res.session == null
        ? SignUpOutcome.confirmationRequired
        : SignUpOutcome.signedIn;
  });

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(
        () => _auth.signInWithPassword(email: email.trim(), password: password),
      );

  @override
  Future<void> resendConfirmation(String email) => _guard(
    () => _auth.resend(
      type: OtpType.signup,
      email: email.trim(),
      emailRedirectTo: kIsWeb ? null : authRedirectUrl,
    ),
  );

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on AuthException catch (e) {
      throw AuthFailure.fromCode(e.code, e.message);
    }
  }
}
