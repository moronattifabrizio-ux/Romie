import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/profile.dart';

/// Borrador inmutable del onboarding. Lógica pura: sin Flutter ni Supabase.
class OnboardingDraft {
  const OnboardingDraft({
    this.birthDate,
    this.adultConfirmed = false,
    this.termsAccepted = false,
    this.modes = const {},
    this.displayName = '',
    this.occupation = '',
    this.university = '',
    this.bio = '',
    this.budgetMin = OnboardingDefaults.budgetMin,
    this.budgetMax = OnboardingDefaults.budgetMax,
    this.zoneIds = const {},
    this.moveInDate,
    this.habits = const LivingHabits(),
  });

  final DateTime? birthDate;
  final bool adultConfirmed;
  final bool termsAccepted;
  final Set<UserMode> modes;
  final String displayName;
  final String occupation;
  final String university;
  final String bio;
  final int budgetMin;
  final int budgetMax;
  final Set<int> zoneIds;
  final DateTime? moveInDate;
  final LivingHabits habits;

  /// Busca habitación o roomie (requiere presupuesto y zonas).
  bool get isSeeker => modes.any((m) => m.isSeeker);

  OnboardingDraft copyWith({
    DateTime? birthDate,
    bool? adultConfirmed,
    bool? termsAccepted,
    Set<UserMode>? modes,
    String? displayName,
    String? occupation,
    String? university,
    String? bio,
    int? budgetMin,
    int? budgetMax,
    Set<int>? zoneIds,
    DateTime? moveInDate,
    bool clearMoveInDate = false,
    LivingHabits? habits,
  }) => OnboardingDraft(
    birthDate: birthDate ?? this.birthDate,
    adultConfirmed: adultConfirmed ?? this.adultConfirmed,
    termsAccepted: termsAccepted ?? this.termsAccepted,
    modes: modes ?? this.modes,
    displayName: displayName ?? this.displayName,
    occupation: occupation ?? this.occupation,
    university: university ?? this.university,
    bio: bio ?? this.bio,
    budgetMin: budgetMin ?? this.budgetMin,
    budgetMax: budgetMax ?? this.budgetMax,
    zoneIds: zoneIds ?? this.zoneIds,
    moveInDate: clearMoveInDate ? null : (moveInDate ?? this.moveInDate),
    habits: habits ?? this.habits,
  );
}

abstract final class OnboardingDefaults {
  static const budgetMin = 4000;
  static const budgetMax = 8000;

  /// Rango del selector de presupuesto (MXN/mes).
  static const budgetFloor = 1000;
  static const budgetCeiling = 30000;
  static const budgetStep = 500;

  /// Universidades sugeridas en CDMX (el campo acepta cualquier texto).
  static const universities = [
    'UNAM',
    'IPN',
    'UAM',
    'ITAM',
    'Universidad Iberoamericana',
    'Tec de Monterrey CCM',
    'Universidad Anáhuac',
    'La Salle',
    'CIDE',
    'Universidad Panamericana',
    'UACM',
    'Colmex',
  ];
}
