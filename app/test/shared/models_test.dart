import 'package:flutter_test/flutter_test.dart';
import 'package:romie/shared/domain/enums.dart';
import 'package:romie/shared/domain/models/listing.dart';
import 'package:romie/shared/domain/models/match.dart';
import 'package:romie/shared/domain/models/profile.dart';
import 'package:romie/shared/domain/models/subscription.dart';

void main() {
  group('Profile', () {
    final json = {
      'id': 'u1',
      'display_name': 'Sofía',
      'budget_min': 5000,
      'budget_max': 8000,
      'schedule': 'diurno',
      'cleanliness': 4,
      'smoking': 'no_fumo',
      'has_pets': false,
      'accepts_pets': true,
      'guests': 'ocasional',
      'move_in_date': '2027-01-15',
      'onboarding_completed': true,
      'user_modes': [
        {'mode': 'busco_habitacion', 'is_active': true},
        {'mode': 'busco_roomie', 'is_active': true},
        {'mode': 'ofrezco_habitacion', 'is_active': false},
      ],
      'profile_zones': [
        {'zone_id': 1},
        {'zone_id': 3},
      ],
    };

    test('parsea hábitos, presupuesto, multi-modalidad y zonas', () {
      final p = Profile.fromJson(json);
      expect(p.habits.schedule, DailySchedule.diurno);
      expect(p.habits.cleanliness, 4);
      expect(p.budget!.contains(7000), isTrue);
      expect(p.budget!.contains(9000), isFalse);
      expect(p.modes, {UserMode.buscoHabitacion, UserMode.buscoRoomie});
      expect(p.isHost, isFalse, reason: 'modalidad inactiva no cuenta');
      expect(p.zoneIds, {1, 3});
    });

    test('toUpdateJson solo incluye columnas editables', () {
      final keys = Profile.fromJson(json).toUpdateJson().keys;
      expect(keys, isNot(contains('id')));
      expect(keys, isNot(contains('onboarding_completed')));
      expect(keys, contains('budget_max'));
    });
  });

  group('Listing', () {
    test('no expone domicilio y omite is_featured al escribir', () {
      final l = Listing.fromJson({
        'id': 'l1',
        'owner_id': 'u2',
        'title': 'Cuarto en Roma Norte',
        'monthly_rent': 8500,
        'zone_id': 1,
        'amenities': ['wifi', 'lavadora', 'desconocido'],
        'status': 'active',
        'is_featured': true,
        'listing_photos': [
          {'storage_path': 'b.jpg', 'position': 1},
          {'storage_path': 'a.jpg', 'position': 0},
        ],
      });
      expect(l.amenities, {Amenity.wifi, Amenity.lavadora});
      expect(l.photoPaths, ['a.jpg', 'b.jpg']);
      final write = l.toWriteJson();
      expect(write.containsKey('is_featured'), isFalse);
      expect(
        write.keys.any((k) => k.contains('address') || k.contains('exact')),
        isFalse,
      );
    });
  });

  group('Subscription', () {
    final now = DateTime.utc(2026, 12, 9);
    test('plan vencido o cancelado se comporta como free', () {
      expect(
        Subscription(
          userId: 'u',
          tier: SubscriptionTier.plus,
          currentPeriodEnd: now.subtract(const Duration(days: 1)),
        ).effectiveTier(now),
        SubscriptionTier.free,
      );
      expect(
        const Subscription(
          userId: 'u',
          tier: SubscriptionTier.plus,
          status: SubscriptionStatus.canceled,
        ).effectiveTier(now),
        SubscriptionTier.free,
      );
      expect(
        Subscription(
          userId: 'u',
          tier: SubscriptionTier.owner,
          currentPeriodEnd: now.add(const Duration(days: 3)),
        ).effectiveTier(now),
        SubscriptionTier.owner,
      );
    });
  });

  test('Match.otherUserId', () {
    final m = Match.fromJson({
      'id': 'm',
      'user_a': 'a',
      'user_b': 'b',
      'created_at': '2026-12-09T10:00:00Z',
    });
    expect(m.otherUserId('a'), 'b');
    expect(m.otherUserId('b'), 'a');
  });
}
