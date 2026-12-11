import '../enums.dart';

/// Hábitos de convivencia: insumo del motor de compatibilidad (Fase 3).
class LivingHabits {
  const LivingHabits({
    this.schedule = DailySchedule.flexible,
    this.cleanliness = 3,
    this.smoking = SmokingHabit.noFumo,
    this.hasPets = false,
    this.acceptsPets = true,
    this.guests = GuestsFrequency.ocasional,
  }) : assert(cleanliness >= 1 && cleanliness <= 5);

  final DailySchedule schedule;

  /// 1 (relajado) … 5 (muy ordenado).
  final int cleanliness;
  final SmokingHabit smoking;
  final bool hasPets;
  final bool acceptsPets;
  final GuestsFrequency guests;

  factory LivingHabits.fromJson(Map<String, dynamic> j) => LivingHabits(
    schedule: DailySchedule.fromWire(j['schedule'] as String?),
    cleanliness: (j['cleanliness'] as num?)?.toInt() ?? 3,
    smoking: SmokingHabit.fromWire(j['smoking'] as String?),
    hasPets: j['has_pets'] as bool? ?? false,
    acceptsPets: j['accepts_pets'] as bool? ?? true,
    guests: GuestsFrequency.fromWire(j['guests'] as String?),
  );

  LivingHabits copyWith({
    DailySchedule? schedule,
    int? cleanliness,
    SmokingHabit? smoking,
    bool? hasPets,
    bool? acceptsPets,
    GuestsFrequency? guests,
  }) => LivingHabits(
    schedule: schedule ?? this.schedule,
    cleanliness: cleanliness ?? this.cleanliness,
    smoking: smoking ?? this.smoking,
    hasPets: hasPets ?? this.hasPets,
    acceptsPets: acceptsPets ?? this.acceptsPets,
    guests: guests ?? this.guests,
  );

  Map<String, dynamic> toJson() => {
    'schedule': schedule.wire,
    'cleanliness': cleanliness,
    'smoking': smoking.wire,
    'has_pets': hasPets,
    'accepts_pets': acceptsPets,
    'guests': guests.wire,
  };
}

/// Rango de presupuesto mensual en MXN.
class BudgetRange {
  const BudgetRange({this.min, required this.max})
    : assert(min == null || min <= max);

  final int? min;
  final int max;

  bool contains(int amount) => amount <= max && (min == null || amount >= min!);
}

/// Perfil PÚBLICO (tabla `profiles`). No contiene fecha de nacimiento:
/// esa vive en [PrivateProfile] y solo la lee su dueño.
class Profile {
  const Profile({
    required this.id,
    required this.displayName,
    this.bio,
    this.avatarPath,
    this.occupation,
    this.university,
    this.budget,
    this.habits = const LivingHabits(),
    this.moveInDate,
    this.isVisible = true,
    this.onboardingCompleted = false,
    this.modes = const {},
    this.zoneIds = const {},
  });

  final String id;
  final String displayName;
  final String? bio;
  final String? avatarPath;
  final String? occupation;
  final String? university;
  final BudgetRange? budget;
  final LivingHabits habits;
  final DateTime? moveInDate;
  final bool isVisible;
  final bool onboardingCompleted;

  /// Modalidades activas (`user_modes`).
  final Set<UserMode> modes;

  /// Zonas de interés (`profile_zones`).
  final Set<int> zoneIds;

  bool get isHost => modes.contains(UserMode.ofrezcoHabitacion);

  /// Copia. Para borrar campos opcionales usa los flags `clear*`.
  Profile copyWith({
    String? displayName,
    String? bio,
    String? avatarPath,
    String? occupation,
    String? university,
    BudgetRange? budget,
    LivingHabits? habits,
    DateTime? moveInDate,
    bool? isVisible,
    bool? onboardingCompleted,
    Set<UserMode>? modes,
    Set<int>? zoneIds,
    bool clearBudget = false,
    bool clearMoveInDate = false,
    bool clearBio = false,
    bool clearOccupation = false,
    bool clearUniversity = false,
  }) => Profile(
    id: id,
    displayName: displayName ?? this.displayName,
    bio: clearBio ? null : (bio ?? this.bio),
    avatarPath: avatarPath ?? this.avatarPath,
    occupation: clearOccupation ? null : (occupation ?? this.occupation),
    university: clearUniversity ? null : (university ?? this.university),
    budget: clearBudget ? null : (budget ?? this.budget),
    habits: habits ?? this.habits,
    moveInDate: clearMoveInDate ? null : (moveInDate ?? this.moveInDate),
    isVisible: isVisible ?? this.isVisible,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    modes: modes ?? this.modes,
    zoneIds: zoneIds ?? this.zoneIds,
  );
  bool get isSeeker => modes.any((m) => m.isSeeker);

  /// Acepta la fila de `profiles` y, opcionalmente, los embebidos de PostgREST
  /// `user_modes(mode,is_active)` y `profile_zones(zone_id)`.
  factory Profile.fromJson(Map<String, dynamic> j) {
    final budgetMax = (j['budget_max'] as num?)?.toInt();
    final modes = <UserMode>{
      for (final m in (j['user_modes'] as List? ?? const []))
        if ((m as Map)['is_active'] != false)
          UserMode.fromWire(m['mode'] as String?),
    };
    final zones = <int>{
      for (final z in (j['profile_zones'] as List? ?? const []))
        ((z as Map)['zone_id'] as num).toInt(),
    };
    return Profile(
      id: j['id'] as String,
      displayName: j['display_name'] as String,
      bio: j['bio'] as String?,
      avatarPath: j['avatar_path'] as String?,
      occupation: j['occupation'] as String?,
      university: j['university'] as String?,
      budget: budgetMax == null
          ? null
          : BudgetRange(
              min: (j['budget_min'] as num?)?.toInt(),
              max: budgetMax,
            ),
      habits: LivingHabits.fromJson(j),
      moveInDate: j['move_in_date'] == null
          ? null
          : DateTime.parse(j['move_in_date'] as String),
      isVisible: j['is_visible'] as bool? ?? true,
      onboardingCompleted: j['onboarding_completed'] as bool? ?? false,
      modes: modes,
      zoneIds: zones,
    );
  }

  /// Columnas editables por el usuario (coinciden con el GRANT UPDATE de la migración 004).
  Map<String, dynamic> toUpdateJson() => {
    'display_name': displayName,
    'bio': bio,
    'avatar_path': avatarPath,
    'occupation': occupation,
    'university': university,
    'budget_min': budget?.min,
    'budget_max': budget?.max,
    ...habits.toJson(),
    'move_in_date': moveInDate?.toIso8601String().substring(0, 10),
    'is_visible': isVisible,
  };
}

/// Datos privados (tabla `profile_private`): solo el dueño.
class PrivateProfile {
  const PrivateProfile({
    required this.userId,
    required this.birthDate,
    this.adultConfirmedAt,
    this.termsAcceptedAt,
  });

  final String userId;
  final DateTime birthDate;
  final DateTime? adultConfirmedAt;
  final DateTime? termsAcceptedAt;

  factory PrivateProfile.fromJson(Map<String, dynamic> j) => PrivateProfile(
    userId: j['user_id'] as String,
    birthDate: DateTime.parse(j['birth_date'] as String),
    adultConfirmedAt: _ts(j['adult_confirmed_at']),
    termsAcceptedAt: _ts(j['terms_accepted_at']),
  );

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'birth_date': birthDate.toIso8601String().substring(0, 10),
    'adult_confirmed_at': adultConfirmedAt?.toUtc().toIso8601String(),
    'terms_accepted_at': termsAcceptedAt?.toUtc().toIso8601String(),
  };
}

DateTime? _ts(Object? v) => v == null ? null : DateTime.parse(v as String);
