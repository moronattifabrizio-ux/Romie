import '../../../core/errors/romie_failure.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/profile.dart';
import '../../onboarding/domain/onboarding_draft.dart';
import '../../onboarding/domain/onboarding_rules.dart';
import '../domain/profile_repository.dart';

/// Perfil en memoria. Replica las reglas del servidor (RPC + triggers).
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final MockBackend _db;
  final DateTime Function() _clock;

  @override
  Future<Profile?> fetchMyProfile(String userId) async {
    await _db.delay();
    return _db.profiles[userId];
  }

  @override
  Future<PrivateProfile?> fetchMyPrivate(String userId) async {
    await _db.delay();
    return _db.privates[userId];
  }

  @override
  Future<Profile> completeOnboarding(String userId, OnboardingDraft d) async {
    await _db.delay();
    final account = _db.accountsByEmail.values
        .where((a) => a.id == userId)
        .firstOrNull;
    if (account == null || !account.emailConfirmed) {
      throw const RomieFailure(
        RomieFailureKind.onboardingIncomplete,
        detail: 'EMAIL_NOT_VERIFIED',
      );
    }
    final issues = OnboardingRules.validateAll(d, _clock());
    if (issues.isNotEmpty) throw _toFailure(issues.first);

    final now = _clock();
    _db.privates[userId] = PrivateProfile(
      userId: userId,
      birthDate: d.birthDate!,
      adultConfirmedAt: now,
      termsAcceptedAt: now,
    );
    String? clean(String s) => s.trim().isEmpty ? null : s.trim();
    final profile = Profile(
      id: userId,
      displayName: d.displayName.trim(),
      occupation: clean(d.occupation),
      university: clean(d.university),
      bio: clean(d.bio),
      budget: d.isSeeker
          ? BudgetRange(min: d.budgetMin, max: d.budgetMax)
          : null,
      habits: d.habits,
      moveInDate: d.moveInDate,
      onboardingCompleted: true,
      modes: {...d.modes},
      zoneIds: d.isSeeker ? {...d.zoneIds} : const {},
    );
    _db.profiles[userId] = profile;
    return profile;
  }

  @override
  Future<void> updateProfile(Profile profile) async {
    await _db.delay();
    final current = _db.profiles[profile.id];
    if (current == null) throw const RomieFailure(RomieFailureKind.forbidden);
    // Modalidades y zonas se cambian solo con setModes/setZones (como en el servidor).
    _db.profiles[profile.id] = profile.copyWith(
      modes: current.modes,
      zoneIds: current.zoneIds,
      onboardingCompleted: current.onboardingCompleted,
    );
  }

  @override
  Future<void> setModes(String userId, Set<UserMode> modes) async {
    await _db.delay();
    final current = _db.profiles[userId]!;
    if (modes.isEmpty) {
      throw const RomieFailure(
        RomieFailureKind.onboardingIncomplete,
        detail: 'NO_ACTIVE_MODE',
      );
    }
    if (modes.any((m) => m.isSeeker) &&
        current.onboardingCompleted &&
        current.budget == null) {
      throw const RomieFailure(
        RomieFailureKind.onboardingIncomplete,
        detail: 'BUDGET_REQUIRED',
      );
    }
    _db.profiles[userId] = current.copyWith(modes: {...modes});
  }

  @override
  Future<void> setZones(String userId, Set<int> zoneIds) async {
    await _db.delay();
    if (zoneIds.length > OnboardingRules.maxZones) {
      throw const RomieFailure(
        RomieFailureKind.unknown,
        detail: 'TOO_MANY_ZONES',
      );
    }
    _db.profiles[userId] = _db.profiles[userId]!.copyWith(
      zoneIds: {...zoneIds},
    );
  }

  static RomieFailure _toFailure(OnboardingIssue issue) => switch (issue) {
    OnboardingIssue.underage => const RomieFailure(RomieFailureKind.underage),
    OnboardingIssue.birthDateMissing ||
    OnboardingIssue.adultNotConfirmed => const RomieFailure(
      RomieFailureKind.onboardingIncomplete,
      detail: 'ADULT_NOT_CONFIRMED',
    ),
    OnboardingIssue.termsNotAccepted => const RomieFailure(
      RomieFailureKind.onboardingIncomplete,
      detail: 'TERMS_NOT_ACCEPTED',
    ),
    OnboardingIssue.noModes => const RomieFailure(
      RomieFailureKind.onboardingIncomplete,
      detail: 'NO_ACTIVE_MODE',
    ),
    OnboardingIssue.budgetInvalid => const RomieFailure(
      RomieFailureKind.onboardingIncomplete,
      detail: 'BUDGET_REQUIRED',
    ),
    _ => RomieFailure(RomieFailureKind.unknown, detail: issue.name),
  };
}
