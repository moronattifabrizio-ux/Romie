import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/backend/backend_providers.dart';
import '../domain/models/zone.dart';
import 'cdmx_zones.dart';

abstract interface class ZonesRepository {
  Future<List<Zone>> fetchZones();
}

class SupabaseZonesRepository implements ZonesRepository {
  SupabaseZonesRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<Zone>> fetchZones() async {
    final rows = await _client
        .from('zones')
        .select()
        .order('alcaldia')
        .order('colonia');
    return [for (final r in rows) Zone.fromJson(r)];
  }
}

class MockZonesRepository implements ZonesRepository {
  const MockZonesRepository();
  @override
  Future<List<Zone>> fetchZones() async => cdmxZones;
}

final zonesRepositoryProvider = Provider<ZonesRepository>((ref) {
  final env = ref.watch(appEnvProvider);
  return env.isMock
      ? const MockZonesRepository()
      : SupabaseZonesRepository(ref.watch(supabaseClientProvider));
});

/// Catálogo de colonias (se carga una vez).
final zonesProvider = FutureProvider<List<Zone>>(
  (ref) => ref.watch(zonesRepositoryProvider).fetchZones(),
);
