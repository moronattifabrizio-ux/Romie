import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_providers.dart';
import '../domain/onboarding_rules.dart';
import 'onboarding_controller.dart';
import 'steps/onboarding_steps.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  static Widget _body(OnboardingStep step) => switch (step) {
    OnboardingStep.edad => const AgeStep(),
    OnboardingStep.modalidades => const ModesStep(),
    OnboardingStep.sobreTi => const AboutStep(),
    OnboardingStep.presupuestoZonas => const BudgetZonesStep(),
    OnboardingStep.habitos => const HabitsStep(),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final messages = [
      ...state.issues.map((i) => i.message),
      if (state.failure != null) state.failure!.userMessage,
    ];

    return PopScope(
      canPop: state.isFirst,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ctrl.back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: state.isFirst
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: ctrl.back,
                ),
          title: Text(
            'Paso ${state.stepIndex + 1} de ${state.steps.length}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          actions: [
            TextButton(
              onPressed: () => ref.read(authControllerProvider).signOut(),
              child: const Text('Salir'),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: state.progress),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey(state.step),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        state.step.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 16),
                      _body(state.step),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final m in messages)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(m, style: TextStyle(color: scheme.error)),
                      ),
                    FilledButton(
                      key: const Key('onboarding-next'),
                      onPressed: state.submitting
                          ? null
                          : () => state.isLast ? ctrl.submit() : ctrl.next(),
                      child: state.submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : Text(
                              state.isLast ? 'Crear mi perfil' : 'Continuar',
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
