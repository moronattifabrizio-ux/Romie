import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backend/backend_providers.dart';
import '../../core/mock/mock_backend.dart';
import '../../shared/domain/enums.dart';
import '../../shared/domain/models/profile.dart';
import '../../shared/domain/models/subscription.dart';
import '../auth/auth_providers.dart';
import '../onboarding/domain/onboarding_draft.dart';
import '../subscription/data/subscription_repositories.dart';
import '../subscription/domain/subscription_repository.dart';
import 'data/mock_profile_repository.dart';
import 'data/supabase_profile_repository.dart';
import 'domain/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final env = ref.watch(appEnvProvider);
  return env.isMock
      ? MockProfileRepository(ref.watch(mockBackendProvider))
      : SupabaseProfileRepository(ref.watch(supabaseClientProvider));
});

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  final env = ref.watch(appEnvProvider);
  return env.isMock
      ? MockSubscriptionRepository(ref.watch(mockBackendProvider))
      : SupabaseSubscriptionRepository(ref.watch(supabaseClientProvider));
});

/// Id del usuario con sesión (null si no hay).
final currentUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authUserProvider).value?.id,
);

/// Perfil propio. Las acciones lanzan `RomieFailure` si el servidor las rechaza.
final myProfileProvider = AsyncNotifierProvider<MyProfileNotifier, Profile?>(
  MyProfileNotifier.new,
);

class MyProfileNotifier extends AsyncNotifier<Profile?> {
  ProfileRepository get _repo => ref.read(profileRepositoryProvider);

  String get _uid {
    final id = ref.read(currentUserIdProvider);
    if (id == null) throw StateError('No hay sesión activa');
    return id;
  }

  @override
  Future<Profile?> build() async {
    final uid = ref.watch(currentUserIdProvider);
    if (uid == null) return null;
    return ref.watch(profileRepositoryProvider).fetchMyProfile(uid);
  }

  Future<void> completeOnboarding(OnboardingDraft draft) async {
    final profile = await _repo.completeOnboarding(_uid, draft);
    state = AsyncData(profile);
  }

  /// Guarda datos editables y, si cambiaron, las zonas.
  Future<void> save(Profile updated) async {
    final current = state.value;
    await _repo.updateProfile(updated);
    if (current == null ||
        current.zoneIds.length != updated.zoneIds.length ||
        !current.zoneIds.containsAll(updated.zoneIds)) {
      await _repo.setZones(_uid, updated.zoneIds);
    }
    state = AsyncData(updated.copyWith(modes: current?.modes));
  }

  Future<void> setModes(Set<UserMode> modes) async {
    await _repo.setModes(_uid, modes);
    final current = state.value;
    if (current != null) state = AsyncData(current.copyWith(modes: {...modes}));
  }
}

final mySubscriptionProvider = FutureProvider<Subscription?>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;
  return ref.watch(subscriptionRepositoryProvider).fetchMySubscription(uid);
});

final planLimitsProvider = FutureProvider<List<PlanLimits>>(
  (ref) => ref.watch(subscriptionRepositoryProvider).fetchPlanLimits(),
);
