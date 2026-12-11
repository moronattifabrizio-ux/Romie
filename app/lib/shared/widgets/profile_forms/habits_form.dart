import 'package:material_ui/material_ui.dart';

import '../../domain/enums.dart';
import '../../domain/models/profile.dart';

/// Formulario de hábitos de convivencia (insumo del score de compatibilidad).
class HabitsForm extends StatelessWidget {
  const HabitsForm({super.key, required this.habits, required this.onChanged});

  final LivingHabits habits;
  final ValueChanged<LivingHabits> onChanged;

  static const _cleanLabels = [
    'Muy relajado',
    'Relajado',
    'Normal',
    'Ordenado',
    'Muy ordenado',
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Horario', style: text.titleSmall),
        _Choices<DailySchedule>(
          values: DailySchedule.values,
          selected: habits.schedule,
          label: (v) => v.label,
          onSelected: (v) => onChanged(habits.copyWith(schedule: v)),
        ),
        const SizedBox(height: 20),
        Text(
          'Limpieza y orden: ${_cleanLabels[habits.cleanliness - 1]}',
          style: text.titleSmall,
        ),
        Slider(
          key: const Key('cleanliness-slider'),
          value: habits.cleanliness.toDouble(),
          min: 1,
          max: 5,
          divisions: 4,
          label: _cleanLabels[habits.cleanliness - 1],
          onChanged: (v) => onChanged(habits.copyWith(cleanliness: v.round())),
        ),
        const SizedBox(height: 12),
        Text('Tabaco', style: text.titleSmall),
        _Choices<SmokingHabit>(
          values: SmokingHabit.values,
          selected: habits.smoking,
          label: (v) => v.label,
          onSelected: (v) => onChanged(habits.copyWith(smoking: v)),
        ),
        const SizedBox(height: 20),
        Text('Visitas', style: text.titleSmall),
        _Choices<GuestsFrequency>(
          values: GuestsFrequency.values,
          selected: habits.guests,
          label: (v) => v.label,
          onSelected: (v) => onChanged(habits.copyWith(guests: v)),
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tengo mascota'),
          value: habits.hasPets,
          onChanged: (v) => onChanged(habits.copyWith(hasPets: v)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Acepto convivir con mascotas'),
          value: habits.acceptsPets,
          onChanged: (v) => onChanged(habits.copyWith(acceptsPets: v)),
        ),
      ],
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final v in values)
        ChoiceChip(
          label: Text(label(v)),
          selected: v == selected,
          onSelected: (_) => onSelected(v),
        ),
    ],
  );
}
