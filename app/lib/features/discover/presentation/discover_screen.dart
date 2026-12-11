import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/phase_placeholder.dart';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhasePlaceholder(
    title: 'Discover',
    icon: Icons.style,
    phase: 3,
    description: 'Tarjetas mixtas (roomies y habitaciones) con % de compatibilidad explicable.',
  );
}
