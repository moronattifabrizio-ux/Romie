import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/romie_failure.dart';
import '../../auth/auth_providers.dart';
import '../../profile/profile_providers.dart';
import '../domain/onboarding_draft.dart';
import '../domain/onboarding_rules.dart';

/// Reloj inyectable (los tests fijan la fecha).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

class OnboardingState {
  const OnboardingState({
    required this.draft,
    this.stepIndex = 0,
    this.issues = const [],
    this.submitting = false,
    this.failure,
  });

  final OnboardingDraft draft;
  final int stepIndex;

  /// Problemas del paso actual tras intentar avanzar.
  final List<OnboardingIssue> issues;
  final bool submitting;
  final RomieFailure? failure;

  List<OnboardingStep> get steps => OnboardingRules.stepsFor(draft);
  OnboardingStep get step => steps[stepIndex.clamp(0, steps.length - 1)];
  bool get isFirst => stepIndex == 0;
  bool get isLast => stepIndex >= steps.length - 1;
  double get progress => (stepIndex + 1) / steps.length;

  OnboardingState copyWith({
    OnboardingDraft? draft,
    int? stepIndex,
    List<OnboardingIssue>? issues,
    bool? submitting,
    RomieFailure? failure,
    bool clearFailure = false,
  }) => OnboardingState(
    draft: draft ?? this.draft,
    stepIndex: stepIndex ?? this.stepIndex,
    issues: issues ?? this.issues,
    submitting: submitting ?? this.submitting,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

final onboardingControllerProvider =
    NotifierProvider<OnboardingController, OnboardingState>(
      OnboardingController.new,
    );

class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() {
    // Se reinicia si cambia el usuario (p. ej. cerrar sesión y registrar otra cuenta).
    ref.watch(currentUserIdProvider);
    final user = ref.read(authUserProvider).value;
    return OnboardingState(
      draft: OnboardingDraft(displayName: user?.displayName ?? ''),
    );
  }

  DateTime get _today => ref.read(clockProvider)();

  /// Modifica el borrador. Limpia los avisos del paso.
  void update(OnboardingDraft Function(OnboardingDraft d) change) {
    final draft = change(state.draft);
    // Si cambian las modalidades, la cantidad de pasos puede cambiar.
    final maxIndex = OnboardingRules.stepsFor(draft).length - 1;
    state = state.copyWith(
      draft: draft,
      stepIndex: state.stepIndex.clamp(0, maxIndex),
      issues: const [],
      clearFailure: true,
    );
  }

  /// Avanza si el paso actual es válido. Devuelve `true` si avanzó.
  bool next() {
    final issues = OnboardingRules.validateStep(
      state.step,
      state.draft,
      _today,
    );
    if (issues.isNotEmpty) {
      state = state.copyWith(issues: issues);
      return false;
    }
    if (state.isLast) return false;
    state = state.copyWith(stepIndex: state.stepIndex + 1, issues: const []);
    return true;
  }

  void back() {
    if (state.isFirst) return;
    state = state.copyWith(
      stepIndex: state.stepIndex - 1,
      issues: const [],
      clearFailure: true,
    );
  }

  /// Envía todo. Al terminar, la sesión pasa a "lista" y el router abre Discover.
  Future<bool> submit() async {
    // Lleva al usuario al primer paso con problemas.
    final steps = state.steps;
    for (var i = 0; i < steps.length; i++) {
      final issues = OnboardingRules.validateStep(
        steps[i],
        state.draft,
        _today,
      );
      if (issues.isNotEmpty) {
        state = state.copyWith(stepIndex: i, issues: issues);
        return false;
      }
    }
    state = state.copyWith(submitting: true, clearFailure: true);
    try {
      await ref
          .read(myProfileProvider.notifier)
          .completeOnboarding(state.draft);
      if (ref.mounted) state = state.copyWith(submitting: false);
      return true;
    } on RomieFailure catch (f) {
      if (ref.mounted) state = state.copyWith(submitting: false, failure: f);
      return false;
    }
  }
}
