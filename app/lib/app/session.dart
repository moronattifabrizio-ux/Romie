import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_providers.dart';
import '../features/auth/domain/auth_user.dart';
import '../features/profile/profile_providers.dart';
import '../shared/domain/models/profile.dart';

/// Estado global de la sesión: decide a qué parte de la app puede entrar el usuario.
sealed class SessionState {
  const SessionState();
}

class SessionLoading extends SessionState {
  const SessionLoading();
}

class SessionSignedOut extends SessionState {
  const SessionSignedOut();
}

class SessionAwaitingEmailConfirmation extends SessionState {
  const SessionAwaitingEmailConfirmation(this.email);
  final String email;
}

class SessionNeedsOnboarding extends SessionState {
  const SessionNeedsOnboarding(this.user, this.profile);
  final AuthUser user;
  final Profile? profile;
}

class SessionReady extends SessionState {
  const SessionReady(this.user, this.profile);
  final AuthUser user;
  final Profile profile;
}

class SessionError extends SessionState {
  const SessionError(this.error);
  final Object error;
}

final sessionProvider = Provider<SessionState>((ref) {
  final auth = ref.watch(authUserProvider);
  final pendingEmail = ref.watch(pendingConfirmationEmailProvider);

  if (!auth.hasValue) {
    return auth.hasError ? SessionError(auth.error!) : const SessionLoading();
  }
  final user = auth.value;
  if (user == null) {
    return pendingEmail != null
        ? SessionAwaitingEmailConfirmation(pendingEmail)
        : const SessionSignedOut();
  }
  if (!user.emailConfirmed) return SessionAwaitingEmailConfirmation(user.email);

  final profile = ref.watch(myProfileProvider);
  final p = profile.value;
  // "stale": aún no tenemos el perfil de ESTE usuario (p. ej. recién cambió la sesión).
  final stale = p == null || p.id != user.id;
  if (profile.isLoading && stale) return const SessionLoading();
  if (profile.hasError && stale) return SessionError(profile.error!);
  if (!profile.hasValue) return const SessionLoading();
  if (stale || !p.onboardingCompleted) {
    return SessionNeedsOnboarding(user, stale ? null : p);
  }
  return SessionReady(user, p);
});
