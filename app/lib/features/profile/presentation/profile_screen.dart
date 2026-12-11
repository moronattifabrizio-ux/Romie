import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/romie_theme.dart';
import '../../../core/errors/romie_failure.dart';
import '../../../shared/data/zones_repository.dart';
import '../../../shared/domain/enums.dart';
import '../../../shared/domain/models/profile.dart';
import '../../../shared/domain/models/subscription.dart';
import '../../../shared/utils/formatters.dart';
import '../../auth/auth_providers.dart';
import '../profile_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(myProfileProvider).value;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          IconButton(
            key: const Key('edit-profile'),
            tooltip: 'Editar perfil',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(RomieRoutes.editProfile),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Header(profile: profile),
          const SizedBox(height: 16),
          _ModesCard(profile: profile),
          if (profile.isSeeker) _SearchCard(profile: profile),
          _HabitsCard(habits: profile.habits),
          if (profile.isHost) const _ListingsCard(),
          const _SubscriptionCard(),
          _VisibilityCard(profile: profile),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const Key('sign-out'),
            onPressed: () => ref.read(authControllerProvider).signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }
}

void _showFailure(BuildContext context, Object e) {
  final msg = e is RomieFailure
      ? e.userMessage
      : 'Algo salió mal. Inténtalo de nuevo.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.icon});
  final String title;
  final IconData? icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: RomieColors.surfaceSoft,
    margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: RomieColors.primary),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final initials = profile.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w[0])
        .join()
        .toUpperCase();
    final subtitle = [
      profile.occupation,
      profile.university,
    ].whereType<String>().join(' · ');
    return Column(
      children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: RomieColors.primary,
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 30,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          profile.displayName,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (subtitle.isNotEmpty)
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
        if (profile.bio != null) ...[
          const SizedBox(height: 8),
          Text(profile.bio!, textAlign: TextAlign.center),
        ],
      ],
    );
  }
}

class _ModesCard extends ConsumerStatefulWidget {
  const _ModesCard({required this.profile});
  final Profile profile;

  @override
  ConsumerState<_ModesCard> createState() => _ModesCardState();
}

class _ModesCardState extends ConsumerState<_ModesCard> {
  bool _busy = false;

  Future<void> _toggle(UserMode mode, bool on) async {
    final next = {...widget.profile.modes};
    on ? next.add(mode) : next.remove(mode);
    if (next.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes tener al menos una modalidad activa.'),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(myProfileProvider.notifier).setModes(next);
    } catch (e) {
      if (mounted) _showFailure(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Modalidades',
    icon: Icons.swap_horiz,
    child: Column(
      children: [
        for (final mode in UserMode.values)
          SwitchListTile(
            key: Key('mode-switch-${mode.wire}'),
            contentPadding: EdgeInsets.zero,
            title: Text(mode.label),
            value: widget.profile.modes.contains(mode),
            onChanged: _busy ? null : (on) => _toggle(mode, on),
          ),
        Text(
          'Si dejas de ofrecer habitación, tus publicaciones activas se pausan.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _SearchCard extends ConsumerWidget {
  const _SearchCard({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zones = ref.watch(zonesProvider).value ?? const [];
    final names = zones
        .where((z) => profile.zoneIds.contains(z.id))
        .map((z) => z.colonia)
        .toList();
    final b = profile.budget;
    return _Section(
      title: 'Lo que busco',
      icon: Icons.search,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            b == null
                ? 'Sin presupuesto definido'
                : '${mxn(b.min ?? 0)} – ${mxn(b.max)} al mes',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (profile.moveInDate != null)
            Text('Mudanza desde ${shortDate(profile.moveInDate!)}'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final n in names) Chip(label: Text(n))],
          ),
        ],
      ),
    );
  }
}

class _HabitsCard extends StatelessWidget {
  const _HabitsCard({required this.habits});
  final LivingHabits habits;

  @override
  Widget build(BuildContext context) => _Section(
    title: 'Hábitos de convivencia',
    icon: Icons.self_improvement,
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        Chip(
          avatar: const Icon(Icons.schedule, size: 18),
          label: Text(habits.schedule.label),
        ),
        Chip(
          avatar: const Icon(Icons.cleaning_services_outlined, size: 18),
          label: Text('Limpieza ${habits.cleanliness}/5'),
        ),
        Chip(
          avatar: const Icon(Icons.smoke_free, size: 18),
          label: Text(habits.smoking.label),
        ),
        Chip(
          avatar: const Icon(Icons.groups_outlined, size: 18),
          label: Text(habits.guests.label),
        ),
        Chip(
          avatar: const Icon(Icons.pets, size: 18),
          label: Text(habits.hasPets ? 'Tengo mascota' : 'Sin mascota'),
        ),
        if (!habits.acceptsPets) const Chip(label: Text('No acepto mascotas')),
      ],
    ),
  );
}

class _ListingsCard extends StatelessWidget {
  const _ListingsCard();

  @override
  Widget build(BuildContext context) => const _Section(
    title: 'Mis publicaciones',
    icon: Icons.home_work_outlined,
    child: Text('Publicar y administrar tus habitaciones llega en la Fase 5.'),
  );
}

class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(mySubscriptionProvider).value;
    final limits = ref.watch(planLimitsProvider).value ?? const <PlanLimits>[];
    final tier = sub?.effectiveTier(DateTime.now()) ?? SubscriptionTier.free;
    final plan = limits.where((l) => l.tier == tier).firstOrNull;
    return _Section(
      title: 'Suscripción',
      icon: Icons.workspace_premium_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tier.label,
            key: const Key('subscription-tier'),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (sub?.currentPeriodEnd != null && tier.isPremium)
            Text('Vigente hasta ${shortDate(sub!.currentPeriodEnd!)}'),
          if (plan != null) ...[
            const SizedBox(height: 8),
            _benefit(
              plan.dailyLikeLimit == null
                  ? '"Me interesa" ilimitados'
                  : '${plan.dailyLikeLimit} "Me interesa" al día',
              true,
            ),
            _benefit('Mensajes con tus matches', plan.canMessage),
            _benefit('Filtros avanzados', plan.advancedFilters),
            _benefit('Perfil destacado', plan.profileBoost),
          ],
          if (!tier.isPremium) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Los planes Premium llegan en la Fase 4.'),
                ),
              ),
              child: const Text('Conocer Romie Premium'),
            ),
          ],
        ],
      ),
    );
  }

  static Widget _benefit(String text, bool included) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        Icon(
          included ? Icons.check_circle : Icons.lock_outline,
          size: 18,
          color: included ? RomieColors.match : Colors.grey,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );
}

class _VisibilityCard extends ConsumerWidget {
  const _VisibilityCard({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Section(
    title: 'Privacidad',
    icon: Icons.shield_outlined,
    child: SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Mostrar mi perfil en Discover'),
      subtitle: const Text(
        'Si lo apagas, nadie nuevo podrá verte. Tus matches se conservan.',
      ),
      value: profile.isVisible,
      onChanged: (v) async {
        try {
          await ref
              .read(myProfileProvider.notifier)
              .save(profile.copyWith(isVisible: v));
        } catch (e) {
          if (context.mounted) _showFailure(context, e);
        }
      },
    ),
  );
}
