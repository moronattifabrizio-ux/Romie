import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../features/onboarding/domain/onboarding_draft.dart';
import '../../../features/onboarding/domain/onboarding_rules.dart';
import '../../data/zones_repository.dart';
import '../../domain/models/zone.dart';
import '../../utils/formatters.dart';

/// Rango de presupuesto mensual (MXN).
class BudgetRangeField extends StatelessWidget {
  const BudgetRangeField({
    super.key,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final int min;
  final int max;
  final void Function(int min, int max) onChanged;

  @override
  Widget build(BuildContext context) {
    const floor = OnboardingDefaults.budgetFloor;
    const ceiling = OnboardingDefaults.budgetCeiling;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Presupuesto mensual',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        Text(
          '${mxn(min)} – ${mxn(max)}${max >= ceiling ? '+' : ''} al mes',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        RangeSlider(
          values: RangeValues(
            min.clamp(floor, ceiling).toDouble(),
            max.clamp(floor, ceiling).toDouble(),
          ),
          min: floor.toDouble(),
          max: ceiling.toDouble(),
          divisions: (ceiling - floor) ~/ OnboardingDefaults.budgetStep,
          labels: RangeLabels(mxn(min), mxn(max)),
          onChanged: (v) => onChanged(v.start.round(), v.end.round()),
        ),
      ],
    );
  }
}

/// Selector de colonias agrupadas por alcaldía (máximo [OnboardingRules.maxZones]).
class ZonePicker extends ConsumerWidget {
  const ZonePicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zones = ref.watch(zonesProvider);
    return zones.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => TextButton.icon(
        onPressed: () => ref.invalidate(zonesProvider),
        icon: const Icon(Icons.refresh),
        label: const Text('No pudimos cargar las colonias. Reintentar'),
      ),
      data: (list) {
        final byAlcaldia = <String, List<Zone>>{};
        for (final z in list) {
          byAlcaldia.putIfAbsent(z.alcaldia, () => []).add(z);
        }
        final full = selected.length >= OnboardingRules.maxZones;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Zonas de interés (${selected.length}/${OnboardingRules.maxZones})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            for (final entry in byAlcaldia.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 4),
                child: Text(
                  entry.key,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final z in entry.value)
                    FilterChip(
                      key: Key('zone-${z.slug}'),
                      label: Text(z.colonia),
                      selected: selected.contains(z.id),
                      onSelected: !selected.contains(z.id) && full
                          ? null
                          : (on) => onChanged(
                              on
                                  ? {...selected, z.id}
                                  : ({...selected}..remove(z.id)),
                            ),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Fecha de mudanza opcional.
class MoveInDateField extends StatelessWidget {
  const MoveInDateField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.event_outlined),
      title: const Text('¿Cuándo te quieres mudar?'),
      subtitle: Text(value == null ? 'Opcional' : shortDate(value!)),
      trailing: value == null
          ? null
          : IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value ?? today.add(const Duration(days: 30)),
          firstDate: today,
          lastDate: today.add(const Duration(days: 365)),
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}
