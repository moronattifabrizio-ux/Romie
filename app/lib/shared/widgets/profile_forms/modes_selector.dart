import 'package:material_ui/material_ui.dart';

import '../../domain/enums.dart';

/// Selector multi-modalidad con tarjetas grandes.
class ModesSelector extends StatelessWidget {
  const ModesSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<UserMode> selected;
  final ValueChanged<Set<UserMode>> onChanged;

  static const _info = {
    UserMode.buscoHabitacion: (
      Icons.bed_outlined,
      'Quiero rentar un cuarto disponible.',
    ),
    UserMode.buscoRoomie: (
      Icons.people_alt_outlined,
      'Quiero encontrar con quién rentar un depa.',
    ),
    UserMode.ofrezcoHabitacion: (
      Icons.home_work_outlined,
      'Tengo un cuarto y busco a quién rentárselo.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final mode in UserMode.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            // Accesibilidad: cada tarjeta se anuncia como un botón seleccionable.
            child: MergeSemantics(
              child: Semantics(
                button: true,
                selected: selected.contains(mode),
                child: Material(
                  color: selected.contains(mode)
                      ? scheme.primary.withValues(alpha: 0.08)
                      : scheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: selected.contains(mode)
                          ? scheme.primary
                          : scheme.outlineVariant,
                      width: selected.contains(mode) ? 2 : 1,
                    ),
                  ),
                  child: InkWell(
                    key: Key('mode-${mode.wire}'),
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      final next = {...selected};
                      next.contains(mode) ? next.remove(mode) : next.add(mode);
                      onChanged(next);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            _info[mode]!.$1,
                            size: 32,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mode.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _info[mode]!.$2,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            selected.contains(mode)
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: selected.contains(mode)
                                ? scheme.primary
                                : scheme.outline,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        Text(
          'Puedes elegir varias y cambiarlas cuando quieras desde tu perfil.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
