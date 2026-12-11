import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_env.dart';

/// Se sobrescribe en `main.dart` con el entorno real.
final appEnvProvider = Provider<AppEnv>(
  (ref) =>
      throw UnimplementedError('appEnvProvider debe sobrescribirse en main()'),
);

/// Cliente de Supabase. Solo debe leerse cuando el modo es [BackendMode.supabase];
/// los repositorios eligen implementación Supabase o Mock según [appEnvProvider].
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  final env = ref.watch(appEnvProvider);
  if (env.isMock) {
    throw StateError(
      'Supabase no está configurado: la app corre en modo mock.',
    );
  }
  return Supabase.instance.client;
});
