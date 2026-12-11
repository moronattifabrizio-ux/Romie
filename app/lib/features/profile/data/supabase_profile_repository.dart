import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/romie_failure.dart';
import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/profile.dart';
import '../../onboarding/domain/onboarding_draft.dart';
import '../domain/profile_repository.dart';

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);
  final SupabaseClient _client;

  static const _profileSelect =
      '*, user_modes(mode,is_active), profile_zones(zone_id)';

  String _date(DateTime d) => d.toIso8601String().substring(0, 10);

  @override
  Future<Profile?> fetchMyProfile(String userId) => _guard(() async {
    final row = await _client
        .from('profiles')
        .select(_profileSelect)
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  });

  @override
  Future<PrivateProfile?> fetchMyPrivate(String userId) => _guard(() async {
    final row = await _client
        .from('profile_private')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    return row == null ? null : PrivateProfile.fromJson(row);
  });

  @override
  Future<Profile> completeOnboarding(String userId, OnboardingDraft d) =>
      _guard(() async {
        await _client.rpc(
          'complete_onboarding',
          params: {
            'p_display_name': d.displayName.trim(),
            'p_birth_date': _date(d.birthDate!),
            'p_adult_confirmed': d.adultConfirmed,
            'p_terms_accepted': d.termsAccepted,
            'p_modes': [for (final m in d.modes) m.wire],
            'p_occupation': d.occupation,
            'p_university': d.university,
            'p_bio': d.bio,
            'p_budget_min': d.isSeeker ? d.budgetMin : null,
            'p_budget_max': d.isSeeker ? d.budgetMax : null,
            'p_zone_ids': d.isSeeker ? d.zoneIds.toList() : <int>[],
            'p_schedule': d.habits.schedule.wire,
            'p_cleanliness': d.habits.cleanliness,
            'p_smoking': d.habits.smoking.wire,
            'p_has_pets': d.habits.hasPets,
            'p_accepts_pets': d.habits.acceptsPets,
            'p_guests': d.habits.guests.wire,
            'p_move_in_date': d.moveInDate == null
                ? null
                : _date(d.moveInDate!),
          },
        );
        return (await fetchMyProfile(userId))!;
      });

  @override
  Future<void> updateProfile(Profile profile) => _guard(
    () => _client
        .from('profiles')
        .update(profile.toUpdateJson())
        .eq('id', profile.id),
  );

  @override
  Future<void> setModes(String userId, Set<UserMode> modes) => _guard(
    () => _client.rpc(
      'set_my_modes',
      params: {
        'p_modes': [for (final m in modes) m.wire],
      },
    ),
  );

  @override
  Future<void> setZones(String userId, Set<int> zoneIds) => _guard(
    () => _client.rpc('set_my_zones', params: {'p_zone_ids': zoneIds.toList()}),
  );

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostgrestException catch (e) {
      throw RomieFailure.fromPostgrest(e);
    }
  }
}
