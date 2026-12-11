import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../auth_providers.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_validators.dart';
import 'auth_widgets.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider)
          .signUp(
            email: _email.text,
            password: _password.text,
            displayName: _name.text,
          );
      // El router lleva a "Revisa tu correo".
    } on AuthFailure catch (f) {
      if (mounted) setState(() => _error = f.userMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthScaffold(
    title: 'Crea tu cuenta',
    subtitle: 'Te enviaremos un correo para verificar que eres tú.',
    children: [
      Form(
        key: _form,
        child: Column(
          children: [
            TextFormField(
              key: const Key('signup-name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.givenName],
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: AuthValidators.displayName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('signup-email'),
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Correo'),
              validator: AuthValidators.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('signup-password'),
              controller: _password,
              obscureText: _obscure,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: 'Contraseña',
                helperText:
                    'Mínimo ${AuthValidators.minPasswordLength} caracteres, con letras y números',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: AuthValidators.password,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      InlineError(_error),
      BusyButton(label: 'Crear cuenta', busy: _busy, onPressed: _submit),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => context.pushReplacement(RomieRoutes.signIn),
        child: const Text('¿Ya tienes cuenta? Inicia sesión'),
      ),
    ],
  );
}
