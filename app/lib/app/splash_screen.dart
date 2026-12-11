import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../features/auth/auth_providers.dart';
import '../features/auth/presentation/auth_widgets.dart';
import '../features/profile/profile_providers.dart';
import 'session.dart';

/// Carga inicial de la sesión (o error con reintento).
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const RomieLogo(size: 48),
            const SizedBox(height: 32),
            if (session is SessionError) ...[
              const Text('No pudimos cargar tu cuenta.'),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () {
                  ref.invalidate(authUserProvider);
                  ref.invalidate(myProfileProvider);
                },
                child: const Text('Reintentar'),
              ),
              TextButton(
                onPressed: () => ref.read(authControllerProvider).signOut(),
                child: const Text('Cerrar sesión'),
              ),
            ] else
              const CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
