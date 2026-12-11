import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/phase_placeholder.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhasePlaceholder(
    title: 'Messages',
    icon: Icons.chat_bubble,
    phase: 4,
    description: 'Chat en tiempo real con tus matches (Romie Premium).',
  );
}
