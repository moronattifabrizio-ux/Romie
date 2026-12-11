import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:romie/core/errors/romie_failure.dart';
import 'package:romie/core/mock/mock_backend.dart';
import 'package:romie/features/auth/auth_providers.dart';
import 'package:romie/features/profile/profile_providers.dart';
import 'package:romie/shared/domain/enums.dart';
import 'package:romie/shared/domain/models/profile.dart';

import '../../helpers/test_container.dart';

void main() {
  Future<ProviderContainer> signedIn(String email) async {
    final c = makeContainer();
    c.listen(myProfileProvider, (_, _) {});
    await c.read(authUserProvider.future);
    await c
        .read(authControllerProvider)
        .signIn(email: email, password: MockBackend.demoPassword);
    await pumpEventQueue();
    await c.read(myProfileProvider.future);
    return c;
  }

  test('cambiar de modalidad (roomie → también arrendador)', () async {
    final c = await signedIn('demo@romie.app');
    await c.read(myProfileProvider.notifier).setModes({
      UserMode.buscoRoomie,
      UserMode.ofrezcoHabitacion,
    });
    final Profile p = c.read(myProfileProvider).value!;
    expect(p.isHost, isTrue);
    expect(p.modes.contains(UserMode.buscoHabitacion), isFalse);
  });

  test('anfitrión sin presupuesto no puede activar búsqueda', () async {
    final c = await signedIn('anfitrion@romie.app');
    await expectLater(
      c.read(myProfileProvider.notifier).setModes({UserMode.buscoRoomie}),
      throwsA(
        isA<RomieFailure>().having(
          (f) => f.detail,
          'detail',
          'BUDGET_REQUIRED',
        ),
      ),
    );
  });

  test('editar perfil persiste hábitos y zonas', () async {
    final c = await signedIn('demo@romie.app');
    final Profile p = c.read(myProfileProvider).value!;
    await c
        .read(myProfileProvider.notifier)
        .save(
          p.copyWith(
            habits: p.habits.copyWith(cleanliness: 2),
            zoneIds: {8, 9},
            clearBio: true,
          ),
        );
    // Se vuelve a leer del "servidor".
    c.invalidate(myProfileProvider);
    final reloaded = (await c.read(myProfileProvider.future))!;
    expect(reloaded.habits.cleanliness, 2);
    expect(reloaded.zoneIds, {8, 9});
    expect(reloaded.bio, isNull);
    expect(reloaded.modes, p.modes, reason: 'editar no toca modalidades');
  });

  test('suscripción del plan Plus', () async {
    final c = await signedIn('plus@romie.app');
    final sub = await c.read(mySubscriptionProvider.future);
    expect(sub!.tier, SubscriptionTier.plus);
  });
}
