import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:romie/app/app.dart';
import 'package:romie/core/mock/mock_backend.dart';
import 'package:romie/features/onboarding/presentation/onboarding_controller.dart';

import '../helpers/test_container.dart';

Future<void> _pumpApp(WidgetTester tester, MockBackend backend) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: testOverrides(backend),
      retry: (_, _) => null,
      child: const RomieApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapNext(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('onboarding-next')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cuenta demo: inicia sesión, ve los 5 tabs y su perfil', (
    tester,
  ) async {
    await _pumpApp(tester, MockBackend(latency: Duration.zero));
    expect(find.text('Find your people.\nFind your place.'), findsOneWidget);

    await tester.tap(find.text('Ya tengo cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('signin-email')),
      'demo@romie.app',
    );
    await tester.enterText(
      find.byKey(const Key('signin-password')),
      MockBackend.demoPassword,
    );
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();

    for (final label in [
      'Discover',
      'Explore',
      'Matches',
      'Messages',
      'Profile',
    ]) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Sofía Demo'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('subscription-tier')), 300);
    expect(find.byKey(const Key('subscription-tier')), findsOneWidget);
    expect(find.text('Gratis'), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(const Key('sign-out')), 300);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Crear cuenta'), findsOneWidget);
  });

  testWidgets('registro → verificación → onboarding completo → Discover', (
    tester,
  ) async {
    await _pumpApp(tester, MockBackend(latency: Duration.zero));

    await tester.tap(find.text('Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('signup-name')), 'Lucía');
    await tester.enterText(
      find.byKey(const Key('signup-email')),
      'lucia@unam.mx',
    );
    await tester.enterText(
      find.byKey(const Key('signup-password')),
      'Segura123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Crear cuenta'));
    await tester.pumpAndSettle();

    expect(find.text('Revisa tu correo 📬'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mock-confirm-email')));
    await tester.pumpAndSettle();

    // Paso 1: edad (la fecha se fija por el controlador; el date picker es nativo).
    expect(find.text('Verifica tu edad'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container
        .read(onboardingControllerProvider.notifier)
        .update((d) => d.copyWith(birthDate: DateTime(2004, 6, 15)));
    await tester.pumpAndSettle();
    await _tapNext(tester);
    expect(find.text('Confirma que eres mayor de edad.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('adult-checkbox')));
    await tester.tap(find.byKey(const Key('terms-checkbox')));
    await tester.pumpAndSettle();
    await _tapNext(tester);

    // Paso 2: modalidades
    await tester.tap(find.byKey(const Key('mode-busco_roomie')));
    await tester.pumpAndSettle();
    await _tapNext(tester);

    // Paso 3: sobre ti (nombre precargado del registro)
    expect(find.widgetWithText(TextFormField, 'Lucía'), findsOneWidget);
    await _tapNext(tester);

    // Paso 4: presupuesto y zonas
    await tester.scrollUntilVisible(find.byKey(const Key('zone-copilco')), 200);
    await tester.tap(find.byKey(const Key('zone-copilco')));
    await tester.pumpAndSettle();
    await _tapNext(tester);

    // Paso 5: hábitos → crear perfil
    expect(find.text('Tus hábitos de convivencia'), findsOneWidget);
    await tester.tap(find.text('Nocturno'));
    await tester.pumpAndSettle();
    await _tapNext(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Lucía'), findsOneWidget);
    expect(find.text('Copilco'), findsOneWidget);
    expect(find.text('Nocturno'), findsOneWidget);
  });
}
