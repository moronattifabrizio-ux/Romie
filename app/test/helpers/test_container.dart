import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:romie/core/backend/backend_providers.dart';
import 'package:romie/core/config/app_env.dart';
import 'package:romie/core/mock/mock_backend.dart';
import 'package:romie/features/onboarding/presentation/onboarding_controller.dart';

/// Fecha fija de las pruebas.
final testToday = DateTime(2026, 12, 11);

final mockEnv = AppEnv.resolve(supabaseUrl: '', supabasePublishableKey: '');

/// Overrides comunes: modo mock sin latencia y reloj fijo.
List<Override> testOverrides(MockBackend backend) => [
  appEnvProvider.overrideWithValue(mockEnv),
  mockBackendProvider.overrideWithValue(backend),
  clockProvider.overrideWithValue(() => testToday),
];

ProviderContainer makeContainer([MockBackend? backend]) =>
    ProviderContainer.test(
      overrides: testOverrides(backend ?? MockBackend(latency: Duration.zero)),
      retry: (_, _) => null,
    );
