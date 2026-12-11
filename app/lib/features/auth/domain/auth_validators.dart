/// Validaciones puras de formularios de auth. Devuelven `null` si es válido.
abstract final class AuthValidators {
  static const minPasswordLength = 8; // igual que supabase/config.jsonc

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Escribe tu correo.';
    if (!_email.hasMatch(v)) return 'Ese correo no parece válido.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.length < minPasswordLength) {
      return 'Usa al menos $minPasswordLength caracteres.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Combina letras y números.';
    }
    return null;
  }

  static String? displayName(String? value) {
    final v = value?.trim() ?? '';
    if (v.length < 2) return 'Escribe tu nombre (mínimo 2 letras).';
    if (v.length > 40) return 'Máximo 40 caracteres.';
    return null;
  }
}
