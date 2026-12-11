import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:romie/shared/domain/enums.dart';

/// Garantiza que los enums de Dart y los de PostgreSQL no se desincronicen.
void main() {
  final migrations = Directory('../supabase/migrations');
  final sql = migrations
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.sql'))
      .map((f) => f.readAsStringSync())
      .join('\n');

  List<String> sqlEnum(String name) {
    final match = RegExp(
      'create type public\\.$name as enum \\(([^;]*?)\\);',
      dotAll: true,
    ).firstMatch(sql);
    expect(match, isNotNull, reason: 'No se encontró el enum SQL $name');
    final body = match!.group(1)!.replaceAll(RegExp(r'--[^\n]*'), '');
    return RegExp(r"'([a-z0-9_]+)'")
        .allMatches(body)
        .map((m) => m.group(1)!)
        .toList();
  }

  final contracts = <String, List<WireEnum>>{
    'user_mode': UserMode.values,
    'subscription_tier': SubscriptionTier.values,
    'subscription_status': SubscriptionStatus.values,
    'daily_schedule': DailySchedule.values,
    'smoking_habit': SmokingHabit.values,
    'guests_frequency': GuestsFrequency.values,
    'interest_target': InterestTarget.values,
    'interest_action': InterestAction.values,
    'listing_status': ListingStatus.values,
    'room_type': RoomType.values,
    'report_target': ReportTarget.values,
    'report_reason': ReportReason.values,
    'report_status': ReportStatus.values,
  };

  for (final entry in contracts.entries) {
    test('enum ${entry.key} coincide con SQL', () {
      expect(entry.value.map((e) => e.wire).toList(), sqlEnum(entry.key));
    });
  }

  test('Amenity coincide con el CHECK de listings.amenities', () {
    final check = RegExp(
      r'amenities <@ array\[(.*?)\]::text\[\]',
      dotAll: true,
    ).firstMatch(sql);
    expect(check, isNotNull);
    final values = RegExp(r"'([a-z0-9_]+)'")
        .allMatches(check!.group(1)!)
        .map((m) => m.group(1))
        .toList();
    expect(Amenity.values.map((a) => a.wire).toList(), values);
  });

  test('plan_limits semilla: free tiene 10 likes y no puede chatear', () {
    expect(sql, contains("('free',     10,   false, false, false, 1)"));
  });
}
