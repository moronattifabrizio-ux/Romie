/// Usuario autenticado (independiente del proveedor de auth).
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.emailConfirmed,
    this.displayName,
  });

  final String id;
  final String email;
  final bool emailConfirmed;

  /// Nombre capturado al registrarse (metadata), para precargar el onboarding.
  final String? displayName;

  @override
  bool operator ==(Object other) =>
      other is AuthUser &&
      other.id == id &&
      other.email == email &&
      other.emailConfirmed == emailConfirmed &&
      other.displayName == displayName;

  @override
  int get hashCode => Object.hash(id, email, emailConfirmed, displayName);
}
