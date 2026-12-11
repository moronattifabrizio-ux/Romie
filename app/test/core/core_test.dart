import 'package:flutter_test/flutter_test.dart';
import 'package:romie/core/config/app_env.dart';
import 'package:romie/core/errors/romie_failure.dart';

void main() {
  group('AppEnv.resolve', () {
    test('sin credenciales → mock', () {
      expect(
        AppEnv.resolve(supabaseUrl: '', supabasePublishableKey: '').backendMode,
        BackendMode.mock,
      );
    });
    test('con credenciales → supabase', () {
      expect(
        AppEnv.resolve(
          supabaseUrl: 'https://x.supabase.co',
          supabasePublishableKey: 'sb_publishable_x',
        ).backendMode,
        BackendMode.supabase,
      );
    });
    test('ROMIE_BACKEND=mock fuerza mock aunque haya credenciales', () {
      expect(
        AppEnv.resolve(
          supabaseUrl: 'https://x',
          supabasePublishableKey: 'k',
          forcedBackend: 'mock',
        ).isMock,
        isTrue,
      );
    });
  });

  group('RomieFailure.fromDatabase', () {
    test('mapea códigos propios RMxxx', () {
      expect(
        RomieFailure.fromDatabase(code: 'RM001').kind,
        RomieFailureKind.dailyLikeLimitReached,
      );
      expect(
        RomieFailure.fromDatabase(code: 'RM003').kind,
        RomieFailureKind.underage,
      );
      expect(
        RomieFailure.fromDatabase(code: '42501').kind,
        RomieFailureKind.forbidden,
      );
      expect(
        RomieFailure.fromDatabase(code: 'XX000').kind,
        RomieFailureKind.unknown,
      );
    });
    test('mensaje de onboarding según detail', () {
      final f = RomieFailure.fromDatabase(
        code: 'RM004',
        details: 'EMAIL_NOT_VERIFIED',
      );
      expect(f.userMessage, contains('correo'));
    });
  });
}
