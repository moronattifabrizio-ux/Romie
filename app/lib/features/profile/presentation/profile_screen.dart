import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/phase_placeholder.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhasePlaceholder(
    title: 'Perfil',
    icon: Icons.person,
    phase: 2,
    description:
        'Tu perfil, hábitos, modalidades, publicaciones y suscripción.',
  );
}
