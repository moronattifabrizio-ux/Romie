import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/romie_failure.dart';
import '../../../shared/domain/models/profile.dart';
import '../../../shared/widgets/profile_forms/budget_zones_form.dart';
import '../../../shared/widgets/profile_forms/habits_form.dart';
import '../../auth/domain/auth_validators.dart';
import '../../onboarding/domain/onboarding_draft.dart';
import '../../onboarding/domain/onboarding_rules.dart';
import '../profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late Profile _p;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _p = ref.read(myProfileProvider).value!;
    if (_p.isSeeker && _p.budget == null) {
      _p = _p.copyWith(
        budget: const BudgetRange(
          min: OnboardingDefaults.budgetMin,
          max: OnboardingDefaults.budgetMax,
        ),
      );
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_p.isSeeker && _p.zoneIds.isEmpty) {
      setState(() => _error = OnboardingIssue.noZones.message);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(myProfileProvider.notifier).save(_p);
      if (mounted) context.pop();
    } on RomieFailure catch (f) {
      if (mounted) setState(() => _error = f.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _clean(String v) => v.trim().isEmpty ? null : v.trim();

  @override
  Widget build(BuildContext context) {
    final budget = _p.budget;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar perfil'),
        actions: [
          TextButton(
            key: const Key('save-profile'),
            onPressed: _busy ? null : _save,
            child: const Text('Guardar'),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            TextFormField(
              key: const Key('edit-name'),
              initialValue: _p.displayName,
              decoration: const InputDecoration(labelText: 'Nombre'),
              maxLength: 40,
              validator: AuthValidators.displayName,
              onChanged: (v) => _p = _p.copyWith(displayName: v.trim()),
            ),
            TextFormField(
              initialValue: _p.occupation,
              decoration: const InputDecoration(labelText: 'Ocupación'),
              maxLength: 60,
              onChanged: (v) => _p = _clean(v) == null
                  ? _p.copyWith(clearOccupation: true)
                  : _p.copyWith(occupation: _clean(v)),
            ),
            TextFormField(
              initialValue: _p.university,
              decoration: const InputDecoration(labelText: 'Universidad'),
              maxLength: 80,
              onChanged: (v) => _p = _clean(v) == null
                  ? _p.copyWith(clearUniversity: true)
                  : _p.copyWith(university: _clean(v)),
            ),
            TextFormField(
              initialValue: _p.bio,
              maxLines: 4,
              maxLength: OnboardingRules.maxBio,
              decoration: const InputDecoration(
                labelText: 'Sobre ti',
                alignLabelWithHint: true,
              ),
              onChanged: (v) => _p = _clean(v) == null
                  ? _p.copyWith(clearBio: true)
                  : _p.copyWith(bio: _clean(v)),
            ),
            if (_p.isSeeker && budget != null) ...[
              const Divider(height: 32),
              BudgetRangeField(
                min: budget.min ?? 0,
                max: budget.max,
                onChanged: (min, max) => setState(
                  () => _p = _p.copyWith(
                    budget: BudgetRange(min: min, max: max),
                  ),
                ),
              ),
              MoveInDateField(
                value: _p.moveInDate,
                onChanged: (v) => setState(
                  () => _p = v == null
                      ? _p.copyWith(clearMoveInDate: true)
                      : _p.copyWith(moveInDate: v),
                ),
              ),
              const SizedBox(height: 8),
              ZonePicker(
                selected: _p.zoneIds,
                onChanged: (z) => setState(() => _p = _p.copyWith(zoneIds: z)),
              ),
            ],
            const Divider(height: 32),
            Text('Hábitos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            HabitsForm(
              habits: _p.habits,
              onChanged: (h) => setState(() => _p = _p.copyWith(habits: h)),
            ),
          ],
        ),
      ),
    );
  }
}
