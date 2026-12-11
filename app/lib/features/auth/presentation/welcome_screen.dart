import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/romie_theme.dart';
import '../../../core/backend/backend_providers.dart';
import '../../../core/mock/mock_backend.dart';
import 'auth_widgets.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMock = ref.watch(appEnvProvider).isMock;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: RomieColors.surfaceSoft,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Center(child: RomieLogo(size: 56)),
              const SizedBox(height: 24),
              Text(
                'Find your people.\nFind your place.',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Encuentra roomie o habitación en CDMX con personas compatibles contigo.',
                textAlign: TextAlign.center,
                style: text.bodyLarge,
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => context.push(RomieRoutes.signUp),
                child: const Text('Crear cuenta'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                onPressed: () => context.push(RomieRoutes.signIn),
                child: const Text('Ya tengo cuenta'),
              ),
              if (isMock) ...[
                const SizedBox(height: 16),
                Text(
                  'Modo demo · prueba con demo@romie.app, plus@romie.app o anfitrion@romie.app '
                  '(contraseña ${MockBackend.demoPassword})',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
