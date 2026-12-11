import 'package:flutter_test/flutter_test.dart';
import 'package:romie/app/session.dart';
import 'package:romie/core/mock/mock_backend.dart';
import 'package:romie/features/auth/auth_providers.dart';
import 'package:romie/features/auth/data/mock_auth_repository.dart';
import 'package:romie/features/auth/domain/auth_failure.dart';
import 'package:romie/features/auth/domain/auth_validators.dart';

import '../../helpers/test_container.dart';

void main() {
  group('AuthValidators', () {
    test('correo', () {
      expect(AuthValidators.email('ana@unam.mx'), isNull);
      expect(AuthValidators.email('ana@unam'), isNotNull);
      expect(AuthValidators.email(''), isNotNull);
    });
    test('contraseña: 8+ caracteres con letras y números', () {
      expect(AuthValidators.password('corta1'), isNotNull);
      expect(AuthValidators.password('solotexto'), isNotNull);
      expect(AuthValidators.password('Romie1234!'), isNull);
    });
  });

  group('AuthFailure.fromCode', () {
    test('mapea códigos de Supabase Auth', () {
      expect(
        AuthFailure.fromCode('invalid_credentials').kind,
        AuthFailureKind.invalidCredentials,
      );
      expect(
        AuthFailure.fromCode('email_not_confirmed').kind,
        AuthFailureKind.emailNotConfirmed,
      );
      expect(
        AuthFailure.fromCode('user_already_exists').kind,
        AuthFailureKind.emailAlreadyRegistered,
      );
      expect(AuthFailure.fromCode('algo_raro').kind, AuthFailureKind.unknown);
    });
  });

  group('Flujo de auth (mock)', () {
    test('registro → revisa tu correo → confirmar → onboarding', () async {
      final backend = MockBackend(latency: Duration.zero);
      final c = makeContainer(backend);
      final sub = c.listen(sessionProvider, (_, _) {});
      await c.read(authUserProvider.future);
      expect(sub.read(), isA<SessionSignedOut>());

      await c
          .read(authControllerProvider)
          .signUp(
            email: 'nueva@unam.mx',
            password: 'Segura123',
            displayName: 'Nueva',
          );
      expect(sub.read(), isA<SessionAwaitingEmailConfirmation>());

      // Iniciar sesión sin confirmar → error y sigue esperando confirmación.
      await expectLater(
        c
            .read(authControllerProvider)
            .signIn(email: 'nueva@unam.mx', password: 'Segura123'),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.emailNotConfirmed,
          ),
        ),
      );
      expect(sub.read(), isA<SessionAwaitingEmailConfirmation>());

      await (c.read(authRepositoryProvider) as MockAuthRepository)
          .debugConfirmEmail('nueva@unam.mx');
      await pumpEventQueue();
      expect(sub.read(), isA<SessionNeedsOnboarding>());
    });

    test(
      'cuenta demo con perfil completo → lista; cerrar sesión → fuera',
      () async {
        final c = makeContainer();
        final sub = c.listen(sessionProvider, (_, _) {});
        await c.read(authUserProvider.future);
        await c
            .read(authControllerProvider)
            .signIn(
              email: 'demo@romie.app',
              password: MockBackend.demoPassword,
            );
        await pumpEventQueue();
        expect(sub.read(), isA<SessionReady>());

        await c.read(authControllerProvider).signOut();
        await pumpEventQueue();
        expect(sub.read(), isA<SessionSignedOut>());
      },
    );

    test('contraseña incorrecta', () async {
      final c = makeContainer();
      await expectLater(
        c
            .read(authControllerProvider)
            .signIn(email: 'demo@romie.app', password: 'mala1234'),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.invalidCredentials,
          ),
        ),
      );
    });

    test('correo ya registrado', () async {
      final c = makeContainer();
      await expectLater(
        c
            .read(authControllerProvider)
            .signUp(
              email: 'DEMO@romie.app',
              password: 'Segura123',
              displayName: 'X Y',
            ),
        throwsA(
          isA<AuthFailure>().having(
            (f) => f.kind,
            'kind',
            AuthFailureKind.emailAlreadyRegistered,
          ),
        ),
      );
    });
  });
}
