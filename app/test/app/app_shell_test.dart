import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:romie/app/app.dart';
import 'package:romie/core/backend/backend_providers.dart';
import 'package:romie/core/config/app_env.dart';

void main() {
  testWidgets('muestra los 5 tabs y navega entre ellos (modo mock)', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appEnvProvider.overrideWithValue(
            AppEnv.resolve(supabaseUrl: '', supabasePublishableKey: ''),
          ),
        ],
        child: const RomieApp(),
      ),
    );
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
    expect(find.text('MOCK'), findsOneWidget);

    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Romie Premium'), findsOneWidget);
  });
}
