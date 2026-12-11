import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/utils/formatters.dart';
import '../../../../shared/widgets/profile_forms/budget_zones_form.dart';
import '../../../../shared/widgets/profile_forms/habits_form.dart';
import '../../../../shared/widgets/profile_forms/modes_selector.dart';
import '../../domain/onboarding_draft.dart';
import '../../domain/onboarding_rules.dart';
import '../onboarding_controller.dart';

/// Paso 1 · Edad (+18) y consentimiento.
class AgeStep extends ConsumerWidget {
  const AgeStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      onboardingControllerProvider.select((s) => s.draft),
    );
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final today = ref.read(clockProvider)();
    final age = draft.birthDate == null
        ? null
        : OnboardingRules.ageOn(draft.birthDate!, today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Romie es solo para personas mayores de 18 años.'),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          key: const Key('birthdate-button'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
          ),
          icon: const Icon(Icons.cake_outlined),
          label: Text(
            draft.birthDate == null
                ? 'Selecciona tu fecha de nacimiento'
                : '${shortDate(draft.birthDate!)} · $age años',
          ),
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate:
                  draft.birthDate ??
                  DateTime(today.year - 20, today.month, today.day),
              firstDate: DateTime(1940),
              lastDate: today,
              helpText: 'Fecha de nacimiento',
              initialEntryMode: DatePickerEntryMode.input,
            );
            if (picked != null) {
              ctrl.update((d) => d.copyWith(birthDate: picked));
            }
          },
        ),
        const SizedBox(height: 8),
        Text(
          'Tu fecha de nacimiento es privada: solo se usa para verificar tu mayoría de edad.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          key: const Key('adult-checkbox'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: draft.adultConfirmed,
          onChanged: (v) =>
              ctrl.update((d) => d.copyWith(adultConfirmed: v ?? false)),
          title: const Text('Confirmo que tengo 18 años o más.'),
        ),
        CheckboxListTile(
          key: const Key('terms-checkbox'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: draft.termsAccepted,
          onChanged: (v) =>
              ctrl.update((d) => d.copyWith(termsAccepted: v ?? false)),
          title: const Text(
            'Acepto los Términos y Condiciones y el Aviso de Privacidad.',
          ),
        ),
      ],
    );
  }
}

/// Paso 2 · Modalidades (multi-selección).
class ModesStep extends ConsumerWidget {
  const ModesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modes = ref.watch(
      onboardingControllerProvider.select((s) => s.draft.modes),
    );
    return ModesSelector(
      selected: modes,
      onChanged: (m) => ref
          .read(onboardingControllerProvider.notifier)
          .update((d) => d.copyWith(modes: m)),
    );
  }
}

/// Paso 3 · Sobre ti.
class AboutStep extends ConsumerWidget {
  const AboutStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.read(onboardingControllerProvider).draft;
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: const Key('about-name'),
          initialValue: draft.displayName,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nombre que verán los demás',
          ),
          maxLength: 40,
          onChanged: (v) => ctrl.update((d) => d.copyWith(displayName: v)),
        ),
        const SizedBox(height: 8),
        TextFormField(
          initialValue: draft.occupation,
          decoration: const InputDecoration(
            labelText: 'Ocupación',
            hintText: 'Estudiante, diseñadora, dev…',
          ),
          maxLength: 60,
          onChanged: (v) => ctrl.update((d) => d.copyWith(occupation: v)),
        ),
        const SizedBox(height: 8),
        Autocomplete<String>(
          initialValue: TextEditingValue(text: draft.university),
          optionsBuilder: (v) => v.text.isEmpty
              ? const Iterable<String>.empty()
              : OnboardingDefaults.universities.where(
                  (u) => u.toLowerCase().contains(v.text.toLowerCase()),
                ),
          onSelected: (u) => ctrl.update((d) => d.copyWith(university: u)),
          fieldViewBuilder: (context, controller, focus, onSubmit) => TextField(
            controller: controller,
            focusNode: focus,
            decoration: const InputDecoration(
              labelText: 'Universidad (opcional)',
            ),
            onChanged: (v) => ctrl.update((d) => d.copyWith(university: v)),
          ),
        ),
        const SizedBox(height: 20),
        TextFormField(
          initialValue: draft.bio,
          maxLines: 4,
          maxLength: OnboardingRules.maxBio,
          decoration: const InputDecoration(
            labelText: 'Sobre ti (opcional)',
            hintText: 'Qué estudias, qué te gusta, cómo es tu día a día…',
            alignLabelWithHint: true,
          ),
          onChanged: (v) => ctrl.update((d) => d.copyWith(bio: v)),
        ),
        Text(
          'No compartas tu dirección, teléfono ni datos sensibles en tu perfil.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Paso 4 · Presupuesto, mudanza y zonas (solo si busca).
class BudgetZonesStep extends ConsumerWidget {
  const BudgetZonesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(
      onboardingControllerProvider.select((s) => s.draft),
    );
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BudgetRangeField(
          min: draft.budgetMin,
          max: draft.budgetMax,
          onChanged: (min, max) =>
              ctrl.update((d) => d.copyWith(budgetMin: min, budgetMax: max)),
        ),
        MoveInDateField(
          value: draft.moveInDate,
          onChanged: (v) => ctrl.update(
            (d) => v == null
                ? d.copyWith(clearMoveInDate: true)
                : d.copyWith(moveInDate: v),
          ),
        ),
        const Divider(height: 32),
        ZonePicker(
          selected: draft.zoneIds,
          onChanged: (z) => ctrl.update((d) => d.copyWith(zoneIds: z)),
        ),
      ],
    );
  }
}

/// Paso 5 · Hábitos de convivencia.
class HabitsStep extends ConsumerWidget {
  const HabitsStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(
      onboardingControllerProvider.select((s) => s.draft.habits),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Con esto calculamos qué tan compatible eres con otras personas. Sé honesto(a) 😉',
        ),
        const SizedBox(height: 16),
        HabitsForm(
          habits: habits,
          onChanged: (h) => ref
              .read(onboardingControllerProvider.notifier)
              .update((d) => d.copyWith(habits: h)),
        ),
      ],
    );
  }
}
