import 'package:flutter_test/flutter_test.dart';
import 'package:romie/app/routes.dart';
import 'package:romie/app/session.dart';
import 'package:romie/features/auth/domain/auth_user.dart';
import 'package:romie/shared/domain/models/profile.dart';

void main() {
  const user = AuthUser(id: 'u', email: 'u@x.mx', emailConfirmed: true);
  const ready = SessionReady(
    user,
    Profile(id: 'u', displayName: 'U', onboardingCompleted: true),
  );

  test('cargando → splash', () {
    expect(
      sessionRedirect(const SessionLoading(), RomieRoutes.discover),
      RomieRoutes.splash,
    );
    expect(sessionRedirect(const SessionLoading(), RomieRoutes.splash), isNull);
  });

  test('sin sesión: solo bienvenida, login y registro', () {
    const s = SessionSignedOut();
    expect(sessionRedirect(s, RomieRoutes.signIn), isNull);
    expect(sessionRedirect(s, RomieRoutes.signUp), isNull);
    expect(sessionRedirect(s, RomieRoutes.messages), RomieRoutes.welcome);
    expect(sessionRedirect(s, RomieRoutes.onboarding), RomieRoutes.welcome);
  });

  test('esperando confirmación: verificación o login', () {
    const s = SessionAwaitingEmailConfirmation('a@b.mx');
    expect(sessionRedirect(s, RomieRoutes.welcome), RomieRoutes.verifyEmail);
    expect(sessionRedirect(s, RomieRoutes.signIn), isNull);
  });

  test('onboarding pendiente: no entra a los tabs', () {
    const s = SessionNeedsOnboarding(user, null);
    expect(sessionRedirect(s, RomieRoutes.discover), RomieRoutes.onboarding);
    expect(sessionRedirect(s, RomieRoutes.onboarding), isNull);
  });

  test('lista: sale de pantallas de auth, permanece en los tabs', () {
    expect(
      sessionRedirect(ready, RomieRoutes.onboarding),
      RomieRoutes.discover,
    );
    expect(sessionRedirect(ready, RomieRoutes.welcome), RomieRoutes.discover);
    expect(sessionRedirect(ready, RomieRoutes.editProfile), isNull);
    expect(sessionRedirect(ready, RomieRoutes.messages), isNull);
  });
}
