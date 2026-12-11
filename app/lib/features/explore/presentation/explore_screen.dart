import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/phase_placeholder.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhasePlaceholder(
    title: 'Explore',
    icon: Icons.manage_search,
    phase: 3,
    description: 'Búsqueda por alcaldía, colonia y rango de precio.',
  );
}
