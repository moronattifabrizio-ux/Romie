import '../enums.dart';

/// Estado de suscripción (tabla `subscriptions`, solo lectura en el cliente).
class Subscription {
  const Subscription({
    required this.userId,
    this.tier = SubscriptionTier.free,
    this.status = SubscriptionStatus.active,
    this.currentPeriodEnd,
  });

  final String userId;
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime? currentPeriodEnd;

  /// Mismo criterio que `private.current_tier()` en la base de datos.
  SubscriptionTier effectiveTier(DateTime now) {
    final notExpired =
        currentPeriodEnd == null || currentPeriodEnd!.isAfter(now);
    return status.grantsAccess && notExpired ? tier : SubscriptionTier.free;
  }

  factory Subscription.fromJson(Map<String, dynamic> j) => Subscription(
    userId: j['user_id'] as String,
    tier: SubscriptionTier.fromWire(j['tier'] as String?),
    status: SubscriptionStatus.fromWire(j['status'] as String?),
    currentPeriodEnd: j['current_period_end'] == null
        ? null
        : DateTime.parse(j['current_period_end'] as String),
  );
}

/// Límites por plan (tabla `plan_limits`). `dailyLikeLimit == null` = ilimitado.
class PlanLimits {
  const PlanLimits({
    required this.tier,
    required this.dailyLikeLimit,
    required this.canMessage,
    required this.advancedFilters,
    required this.profileBoost,
    required this.maxActiveListings,
  });

  final SubscriptionTier tier;
  final int? dailyLikeLimit;
  final bool canMessage;
  final bool advancedFilters;
  final bool profileBoost;
  final int maxActiveListings;

  factory PlanLimits.fromJson(Map<String, dynamic> j) => PlanLimits(
    tier: SubscriptionTier.fromWire(j['tier'] as String?),
    dailyLikeLimit: (j['daily_like_limit'] as num?)?.toInt(),
    canMessage: j['can_message'] as bool,
    advancedFilters: j['advanced_filters'] as bool,
    profileBoost: j['profile_boost'] as bool,
    maxActiveListings: (j['max_active_listings'] as num).toInt(),
  );
}
