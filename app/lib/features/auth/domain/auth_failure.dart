/// Errores de autenticación con mensaje para el usuario (español MX).
enum AuthFailureKind {
  invalidCredentials,
  emailNotConfirmed,
  emailAlreadyRegistered,
  weakPassword,
  rateLimited,
  network,
  unknown,
}

class AuthFailure implements Exception {
  const AuthFailure(this.kind, [this.rawMessage]);

  final AuthFailureKind kind;
  final String? rawMessage;

  /// Traduce los códigos de error de Supabase Auth.
  factory AuthFailure.fromCode(String? code, [String? message]) {
    final kind = switch (code) {
      'invalid_credentials' => AuthFailureKind.invalidCredentials,
      'email_not_confirmed' => AuthFailureKind.emailNotConfirmed,
      'user_already_exists' ||
      'email_exists' => AuthFailureKind.emailAlreadyRegistered,
      'weak_password' => AuthFailureKind.weakPassword,
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' => AuthFailureKind.rateLimited,
      _ => AuthFailureKind.unknown,
    };
    return AuthFailure(kind, message);
  }

  String get userMessage => switch (kind) {
    AuthFailureKind.invalidCredentials => 'Correo o contraseña incorrectos.',
    AuthFailureKind.emailNotConfirmed =>
      'Aún no confirmas tu correo. Revisa tu bandeja de entrada.',
    AuthFailureKind.emailAlreadyRegistered =>
      'Ya existe una cuenta con este correo. Inicia sesión.',
    AuthFailureKind.weakPassword => 'La contraseña es muy débil. Usa al menos 8 caracteres con letras y números.',
    AuthFailureKind.rateLimited =>
      'Demasiados intentos. Espera un momento e inténtalo de nuevo.',
    AuthFailureKind.network => 'Sin conexión. Revisa tu internet.',
    AuthFailureKind.unknown =>
      'No pudimos completar la acción. Inténtalo de nuevo.',
  };

  @override
  String toString() => 'AuthFailure($kind, $rawMessage)';
}
