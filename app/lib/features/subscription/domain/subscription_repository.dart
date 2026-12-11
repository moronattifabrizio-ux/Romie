import '../../../shared/domain/models/subscription.dart';

abstract interface class SubscriptionRepository {
  Future<Subscription> fetchMySubscription(String userId);
  Future<List<PlanLimits>> fetchPlanLimits();
}
