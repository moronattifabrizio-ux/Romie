import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/session.dart';
import '../../../core/backend/backend_providers.dart';
import '../auth_providers.dart';
import '../data/mock_auth_repository.dart';
import '../domain/auth_failure.dart';
import 'auth_widgets.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  static const _cooldown = 60;
  int _secondsLeft = 0;
  Timer? _timer;
  String? _message;
  String? _error;

  /// Correo pendiente, tomado del estado de sesión.
  String get _email => switch (ref.read(sessionProvider)) {
    SessionAwaitingEmailConfirmation(:final email) => email,
    _ => '',
  };

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() {
      _message = null;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider).resendConfirmation(_email);
      if (!mounted) return;
      setState(() {
        _message = 'Te enviamos otro correo.';
        _secondsLeft = _cooldown;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted || _secondsLeft <= 1) {
          t.cancel();
          if (mounted) setState(() => _secondsLeft = 0);
        } else {
          setState(() => _secondsLeft--);
        }
      });
    } on AuthFailure catch (f) {
      if (mounted) setState(() => _error = f.userMessage);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(sessionProvider);
    final isMock = ref.watch(appEnvProvider).isMock;
    final auth = ref.read(authControllerProvider);
    return AuthScaffold(
      title: 'Revisa tu correo 📬',
      subtitle:
          'Enviamos un enlace de verificación a $_email. Ábrelo desde este '
          'teléfono para activar tu cuenta.',
      children: [
        InlineError(_error),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_message!),
          ),
        if (isMock) ...[
          FilledButton.icon(
            key: const Key('mock-confirm-email'),
            onPressed: () =>
                (ref.read(authRepositoryProvider) as MockAuthRepository)
                    .debugConfirmEmail(_email),
            icon: const Icon(Icons.mark_email_read_outlined),
            label: const Text('Simular confirmación (modo demo)'),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: () => context.push(
            Uri(
              path: RomieRoutes.signIn,
              queryParameters: {'email': _email},
            ).toString(),
          ),
          child: const Text('Ya lo confirmé, iniciar sesión'),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _secondsLeft > 0 ? null : _resend,
          child: Text(
            _secondsLeft > 0
                ? 'Reenviar en $_secondsLeft s'
                : 'Reenviar correo',
          ),
        ),
        TextButton(
          onPressed: auth.cancelPendingConfirmation,
          child: const Text('Usar otro correo'),
        ),
      ],
    );
  }
}
