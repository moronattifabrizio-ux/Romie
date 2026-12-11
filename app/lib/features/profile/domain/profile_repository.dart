import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/profile.dart';
import '../../onboarding/domain/onboarding_draft.dart';

/// Contrato de perfil. Implementaciones: Supabase y Mock.
/// Los errores de negocio se lanzan como `RomieFailure`.
abstract interface class ProfileRepository {
  /// Perfil propio con modalidades y zonas, o `null` si aún no existe.
  Future<Profile?> fetchMyProfile(String userId);

  Future<PrivateProfile?> fetchMyPrivate(String userId);

  /// Guarda todo el onboarding de forma atómica y devuelve el perfil completo.
  Future<Profile> completeOnboarding(String userId, OnboardingDraft draft);

  /// Actualiza datos editables (nombre, bio, ocupación, presupuesto, hábitos…).
  Future<void> updateProfile(Profile profile);

  Future<void> setModes(String userId, Set<UserMode> modes);

  Future<void> setZones(String userId, Set<int> zoneIds);
}
