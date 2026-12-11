/// Configuración de entorno resuelta en compilación.
///
/// Se inyecta con `--dart-define-from-file=.env` (ver `.env.example`).
/// Si faltan las credenciales de Supabase, la app arranca en modo [BackendMode.mock]
/// con datos semilla locales, para poder desarrollar UI sin backend.
enum BackendMode { supabase, mock }

class AppEnv {
  const AppEnv({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.backendMode,
  });

  final String supabaseUrl;
  final String supabasePublishableKey;
  final BackendMode backendMode;

  bool get isMock => backendMode == BackendMode.mock;

  factory AppEnv.fromEnvironment() => AppEnv.resolve(
    supabaseUrl: const String.fromEnvironment('SUPABASE_URL'),
    supabasePublishableKey: const String.fromEnvironment(
      'SUPABASE_PUBLISHABLE_KEY',
    ),
    forcedBackend: const String.fromEnvironment('ROMIE_BACKEND'),
  );

  /// Lógica pura (testeable) para decidir el modo de backend.
  factory AppEnv.resolve({
    required String supabaseUrl,
    required String supabasePublishableKey,
    String forcedBackend = '',
  }) {
    final hasCredentials =
        supabaseUrl.trim().isNotEmpty &&
        supabasePublishableKey.trim().isNotEmpty;
    final mode = forcedBackend == 'mock' || !hasCredentials
        ? BackendMode.mock
        : BackendMode.supabase;
    return AppEnv(
      supabaseUrl: supabaseUrl.trim(),
      supabasePublishableKey: supabasePublishableKey.trim(),
      backendMode: mode,
    );
  }
}
