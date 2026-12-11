import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:romie/shared/data/cdmx_zones.dart';

void main() {
  test('catálogo mock de colonias = semilla SQL de public.zones', () {
    final sql = File(
      '../supabase/migrations/20261209000100_enums_and_reference.sql',
    ).readAsStringSync();
    final rows =
        RegExp(
              r"\(\s*(\d+), '([^']+)',\s*'([^']+)',\s*'([^']+)',\s*([\d.]+), (-[\d.]+)\)",
            )
            .allMatches(sql)
            .map(
              (m) =>
                  '${m[1]}|${m[2]}|${m[3]}|${m[4]}|${double.parse(m[5]!)}|${double.parse(m[6]!)}',
            )
            .toList();
    final dart = cdmxZones
        .map(
          (z) =>
              '${z.id}|${z.alcaldia}|${z.colonia}|${z.slug}|${z.centroidLat}|${z.centroidLng}',
        )
        .toList();
    expect(dart, rows);
  });
}
