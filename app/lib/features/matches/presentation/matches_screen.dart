import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/phase_placeholder.dart';

class MatchesScreen extends StatelessWidget {
  const MatchesScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhasePlaceholder(
    title: 'Matches',
    icon: Icons.favorite,
    phase: 4,
    description: 'Tus coincidencias mutuas. Ver un match siempre es gratis.',
  );
}
