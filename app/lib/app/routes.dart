import 'session.dart';

abstract final class RomieRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const verifyEmail = '/verify-email';
  static const onboarding = '/onboarding';

  static const discover = '/discover';
  static const explore = '/explore';
  static const matches = '/matches';
  static const messages = '/messages';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';

  static const _preAuth = {
    splash,
    welcome,
    signIn,
    signUp,
    verifyEmail,
    onboarding,
  };
}

/// Regla pura de navegación: a dónde debe ir el usuario según su sesión.
/// Devuelve `null` si puede quedarse en [path].
String? sessionRedirect(SessionState session, String path) {
  String? onlyAllow(Set<String> allowed, String fallback) =>
      allowed.contains(path) ? null : fallback;

  return switch (session) {
    SessionLoading() ||
    SessionError() => onlyAllow({RomieRoutes.splash}, RomieRoutes.splash),
    SessionSignedOut() => onlyAllow({
      RomieRoutes.welcome,
      RomieRoutes.signIn,
      RomieRoutes.signUp,
    }, RomieRoutes.welcome),
    SessionAwaitingEmailConfirmation() => onlyAllow({
      RomieRoutes.verifyEmail,
      RomieRoutes.signIn,
    }, RomieRoutes.verifyEmail),
    SessionNeedsOnboarding() => onlyAllow({
      RomieRoutes.onboarding,
    }, RomieRoutes.onboarding),
    SessionReady() =>
      RomieRoutes._preAuth.contains(path) ? RomieRoutes.discover : null,
  };
}
