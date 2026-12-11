import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/romie_failure.dart';
import '../../../core/mock/mock_backend.dart';
import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/subscription.dart';
import '../domain/subscription_repository.dart';

class SupabaseSubscriptionRepository implements SubscriptionRepository {
  SupabaseSubscriptionRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<Subscription> fetchMySubscription(String userId) async {
    try {
      final row = await _client
          .from('subscriptions')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      return row == null
          ? Subscription(userId: userId)
          : Subscription.fromJson(row);
    } on PostgrestException catch (e) {
      throw RomieFailure.fromPostgrest(e);
    }
  }

  @override
  Future<List<PlanLimits>> fetchPlanLimits() async {
    final rows = await _client.from('plan_limits').select();
    return [for (final r in rows) PlanLimits.fromJson(r)];
  }
}

class MockSubscriptionRepository implements SubscriptionRepository {
  MockSubscriptionRepository(this._db);
  final MockBackend _db;

  /// Espejo de la semilla de `plan_limits` (migración 001).
  static const planLimits = [
    PlanLimits(
      tier: SubscriptionTier.free,
      dailyLikeLimit: 10,
      canMessage: false,
      advancedFilters: false,
      profileBoost: false,
      maxActiveListings: 1,
    ),
    PlanLimits(
      tier: SubscriptionTier.plus,
      dailyLikeLimit: null,
      canMessage: true,
      advancedFilters: true,
      profileBoost: false,
      maxActiveListings: 1,
    ),
    PlanLimits(
      tier: SubscriptionTier.express,
      dailyLikeLimit: null,
      canMessage: true,
      advancedFilters: true,
      profileBoost: true,
      maxActiveListings: 1,
    ),
    PlanLimits(
      tier: SubscriptionTier.owner,
      dailyLikeLimit: null,
      canMessage: true,
      advancedFilters: true,
      profileBoost: true,
      maxActiveListings: 5,
    ),
    PlanLimits(
      tier: SubscriptionTier.business,
      dailyLikeLimit: null,
      canMessage: true,
      advancedFilters: true,
      profileBoost: true,
      maxActiveListings: 50,
    ),
  ];

  @override
  Future<Subscription> fetchMySubscription(String userId) async {
    await _db.delay();
    return _db.subscriptions[userId] ?? Subscription(userId: userId);
  }

  @override
  Future<List<PlanLimits>> fetchPlanLimits() async => planLimits;
}
