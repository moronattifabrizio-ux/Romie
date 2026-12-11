import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romie/app/session.dart';
import 'package:romie/core/errors/romie_failure.dart';
import 'package:romie/core/mock/mock_backend.dart';
import 'package:romie/features/auth/auth_providers.dart';
import 'package:romie/features/auth/data/mock_auth_repository.dart';
import 'package:romie/features/onboarding/domain/onboarding_rules.dart';
import 'package:romie/features/onboarding/presentation/onboarding_controller.dart';
import 'package:romie/features/profile/profile_providers.dart';
import 'package:romie/shared/domain/enums.dart';

import '../../helpers/test_container.dart';

Future<({ProviderContainer c, MockBackend backend})> _newConfirmedUser() async {
  final backend = MockBackend(latency: Duration.zero);
  final c = makeContainer(backend);
  c.listen(sessionProvider, (_, _) {});
  await c.read(authUserProvider.future);
  await c
      .read(authControllerProvider)
      .signUp(email: 'lu@unam.mx', password: 'Segura123', displayName: 'Lucía');
  await (c.read(authRepositoryProvider) as MockAuthRepository)
      .debugConfirmEmail('lu@unam.mx');
  await pumpEventQueue();
  return (c: c, backend: backend);
}

void main() {
  test('el nombre del registro precarga el onboarding', () async {
    final (:c, backend: _) = await _newConfirmedUser();
    expect(c.read(onboardingControllerProvider).draft.displayName, 'Lucía');
  });

  test('no avanza si el paso es inválido y muestra los avisos', () async {
    final (:c, backend: _) = await _newConfirmedUser();
    final ctrl = c.read(onboardingControllerProvider.notifier);
    expect(ctrl.next(), isFalse);
    expect(
      c.read(onboardingControllerProvider).issues,
      contains(OnboardingIssue.birthDateMissing),
    );
    expect(c.read(onboardingControllerProvider).step, OnboardingStep.edad);
  });

  test(
    'flujo completo buscador: 5 pasos → perfil completo → sesión lista',
    () async {
      final (:c, :backend) = await _newConfirmedUser();
      final ctrl = c.read(onboardingControllerProvider.notifier);

      ctrl.update(
        (d) => d.copyWith(
          birthDate: DateTime(2003, 4, 2),
          adultConfirmed: true,
          termsAccepted: true,
        ),
      );
      expect(ctrl.next(), isTrue);
      ctrl.update(
        (d) =>
            d.copyWith(modes: {UserMode.buscoHabitacion, UserMode.buscoRoomie}),
      );
      expect(ctrl.next(), isTrue);
      ctrl.update(
        (d) => d.copyWith(university: 'UNAM', occupation: 'Estudiante'),
      );
      expect(ctrl.next(), isTrue);
      expect(
        c.read(onboardingControllerProvider).step,
        OnboardingStep.presupuestoZonas,
      );
      ctrl.update(
        (d) => d.copyWith(budgetMin: 3500, budgetMax: 6000, zoneIds: {13, 14}),
      );
      expect(ctrl.next(), isTrue);
      expect(c.read(onboardingControllerProvider).isLast, isTrue);

      expect(await ctrl.submit(), isTrue);
      await pumpEventQueue();

      final session = c.read(sessionProvider);
      expect(session, isA<SessionReady>());
      final p = (session as SessionReady).profile;
      expect(p.modes, {UserMode.buscoHabitacion, UserMode.buscoRoomie});
      expect(p.budget!.max, 6000);
      expect(p.zoneIds, {13, 14});
      expect(backend.privates[p.id]!.birthDate, DateTime(2003, 4, 2));
    },
  );

  test('solo anfitrión: 4 pasos y sin presupuesto', () async {
    final (:c, backend: _) = await _newConfirmedUser();
    final ctrl = c.read(onboardingControllerProvider.notifier);
    ctrl.update(
      (d) => d.copyWith(
        birthDate: DateTime(1985, 1, 1),
        adultConfirmed: true,
        termsAccepted: true,
      ),
    );
    ctrl.next();
    ctrl.update((d) => d.copyWith(modes: {UserMode.ofrezcoHabitacion}));
    expect(c.read(onboardingControllerProvider).steps.length, 4);
    ctrl.next();
    ctrl.next();
    expect(c.read(onboardingControllerProvider).step, OnboardingStep.habitos);
    expect(await ctrl.submit(), isTrue);
    expect(c.read(myProfileProvider).value!.budget, isNull);
  });

  test('si el servidor rechaza, muestra el error y no completa', () async {
    final (:c, :backend) = await _newConfirmedUser();
    // El correo deja de estar verificado (p. ej. cambio de correo pendiente).
    backend.accountsByEmail['lu@unam.mx']!.emailConfirmed = false;
    final ctrl = c.read(onboardingControllerProvider.notifier);
    ctrl.update(
      (d) => d.copyWith(
        birthDate: DateTime(2000, 1, 1),
        adultConfirmed: true,
        termsAccepted: true,
        modes: {UserMode.buscoRoomie},
        zoneIds: {1},
      ),
    );
    expect(await ctrl.submit(), isFalse);
    final state = c.read(onboardingControllerProvider);
    expect(state.failure?.kind, RomieFailureKind.onboardingIncomplete);
    expect(state.failure?.userMessage, contains('correo'));
    expect(c.read(sessionProvider), isA<SessionNeedsOnboarding>());
  });

  test('enviar con un paso inválido regresa a ese paso', () async {
    final (:c, backend: _) = await _newConfirmedUser();
    final ctrl = c.read(onboardingControllerProvider.notifier);
    ctrl.update(
      (d) => d.copyWith(
        birthDate: DateTime(2000, 1, 1),
        adultConfirmed: true,
        termsAccepted: true,
        modes: {UserMode.buscoRoomie},
      ),
    );
    expect(await ctrl.submit(), isFalse);
    expect(
      c.read(onboardingControllerProvider).step,
      OnboardingStep.presupuestoZonas,
    );
    expect(c.read(onboardingControllerProvider).issues, [
      OnboardingIssue.noZones,
    ]);
  });
}
