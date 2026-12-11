import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/auth_user.dart';
import '../utils/streams.dart';
import '../../shared/domain/enums.dart';
import '../../shared/domain/models/profile.dart';
import '../../shared/domain/models/subscription.dart';

/// "Base de datos" en memoria para el modo mock (sin Supabase).
///
/// Los repositorios Mock la comparten y replican las reglas del servidor, para
/// que la UI se comporte igual que con el backend real.
/// Cuentas demo (contraseña [demoPassword]):
///   demo@romie.app (free) · plus@romie.app (plus) · anfitrion@romie.app (owner)
class MockBackend {
  MockBackend({
    this.latency = const Duration(milliseconds: 350),
    bool seed = true,
  }) {
    if (seed) _seed();
  }

  static const demoPassword = 'Romie1234!';

  /// Retardo simulado de red (0 en tests).
  final Duration latency;

  final Map<String, MockAccount> accountsByEmail = {};
  final Map<String, Profile> profiles = {};
  final Map<String, PrivateProfile> privates = {};
  final Map<String, Subscription> subscriptions = {};

  final _authController = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;
  int _idSeq = 100;

  AuthUser? get currentUser => _currentUser;

  Stream<AuthUser?> authStateChanges() =>
      startWith(() => _currentUser, _authController.stream);

  void setCurrentUser(AuthUser? user) {
    _currentUser = user;
    _authController.add(user);
  }

  Future<void> delay() =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency);

  /// Crea cuenta + perfil mínimo + suscripción free (como `handle_new_user`).
  MockAccount createAccount({
    required String email,
    required String password,
    required String displayName,
    bool confirmed = false,
  }) {
    final id = 'mock-user-${_idSeq++}';
    final name = displayName.trim().length >= 2
        ? displayName.trim()
        : 'Nuevo Romie';
    final account = MockAccount(
      id: id,
      email: email.toLowerCase(),
      password: password,
      displayName: name,
      emailConfirmed: confirmed,
    );
    accountsByEmail[account.email] = account;
    profiles[id] = Profile(id: id, displayName: name);
    subscriptions[id] = Subscription(userId: id);
    return account;
  }

  void dispose() => _authController.close();

  void _seed() {
    MockAccount demo(
      String email,
      String name,
      SubscriptionTier tier,
      Profile Function(String id) build,
    ) {
      final a = createAccount(
        email: email,
        password: demoPassword,
        displayName: name,
        confirmed: true,
      );
      profiles[a.id] = build(a.id);
      privates[a.id] = PrivateProfile(
        userId: a.id,
        birthDate: DateTime(2003, 5, 10),
        adultConfirmedAt: DateTime(2026, 1, 1),
        termsAcceptedAt: DateTime(2026, 1, 1),
      );
      subscriptions[a.id] = Subscription(userId: a.id, tier: tier);
      return a;
    }

    demo(
      'demo@romie.app',
      'Sofía Demo',
      SubscriptionTier.free,
      (id) => Profile(
        id: id,
        displayName: 'Sofía Demo',
        bio: 'Estudio Diseño en la Ibero, busco cuarto tranquilo cerca de Metrobús.',
        occupation: 'Estudiante',
        university: 'Universidad Iberoamericana',
        budget: const BudgetRange(min: 5000, max: 8000),
        habits: const LivingHabits(
          schedule: DailySchedule.diurno,
          cleanliness: 4,
        ),
        onboardingCompleted: true,
        modes: const {UserMode.buscoHabitacion, UserMode.buscoRoomie},
        zoneIds: const {1, 3, 17},
      ),
    );
    demo(
      'plus@romie.app',
      'Mateo Plus',
      SubscriptionTier.plus,
      (id) => Profile(
        id: id,
        displayName: 'Mateo Plus',
        bio: 'Ingeniería en el ITAM. Me gusta cocinar y el orden.',
        occupation: 'Estudiante',
        university: 'ITAM',
        budget: const BudgetRange(min: 6000, max: 10000),
        habits: const LivingHabits(
          schedule: DailySchedule.madrugador,
          cleanliness: 5,
          guests: GuestsFrequency.nunca,
        ),
        onboardingCompleted: true,
        modes: const {UserMode.buscoRoomie},
        zoneIds: const {19, 12, 8},
      ),
    );
    demo(
      'anfitrion@romie.app',
      'Laura Anfitriona',
      SubscriptionTier.owner,
      (id) => Profile(
        id: id,
        displayName: 'Laura Anfitriona',
        bio: 'Rento cuartos en mi depa, ambiente respetuoso y seguro.',
        occupation: 'Arquitecta',
        habits: const LivingHabits(cleanliness: 5, hasPets: true),
        onboardingCompleted: true,
        modes: const {UserMode.ofrezcoHabitacion},
        zoneIds: const {1},
      ),
    );
  }
}

class MockAccount {
  MockAccount({
    required this.id,
    required this.email,
    required this.password,
    required this.displayName,
    required this.emailConfirmed,
  });

  final String id;
  final String email;
  final String password;
  final String displayName;
  bool emailConfirmed;

  AuthUser toAuthUser() => AuthUser(
    id: id,
    email: email,
    emailConfirmed: emailConfirmed,
    displayName: displayName,
  );
}

/// Instancia compartida del backend mock (se puede sobrescribir en tests).
final mockBackendProvider = Provider<MockBackend>((ref) {
  final backend = MockBackend();
  ref.onDispose(backend.dispose);
  return backend;
});
