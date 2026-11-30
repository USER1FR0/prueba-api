import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/auth_providers.dart';
import '../providers/auth_state.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _password = TextEditingController();
  bool _verPass = false;

  @override
  void dispose() {
    _correo.dispose();
    _password.dispose();
    super.dispose();
  }

  void _enviar() {
    if (_formKey.currentState!.validate()) {
      final local = _correo.text.trim();
      final correo = local.contains('@') ? local : '$local@gmail.com';
      ref.read(authControllerProvider.notifier).login(correo, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (next.status == AuthStatus.otpPendiente && prev?.status != AuthStatus.otpPendiente) {
        context.go('/otp');
      }
      if (next.status == AuthStatus.error && next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next.error!)));
      }
    });

    final cargando = ref.watch(authControllerProvider).status == AuthStatus.cargando;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 72,
                    width: 72,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 18),
                  Text('GestoPago',
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text('Tu dinero, simple y seguro.',
                      style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.6))),
                  const SizedBox(height: 28),
                  AppCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _correo,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                                labelText: 'Correo',
                                prefixIcon: Icon(Icons.mail_outline),
                                suffixText: '@gmail.com',
                                hintText: 'tucorreo'),
                            validator: (v) {
                              final val = (v ?? '').trim();
                              if (val.isEmpty) return 'Ingresa tu correo';
                              final local = val.contains('@') ? val.split('@').first : val;
                              return RegExp(r'^[a-zA-Z0-9._%+-]{3,}$').hasMatch(local)
                                  ? null
                                  : 'Correo invalido';
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            obscureText: !_verPass,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _enviar(),
                            decoration: InputDecoration(
                              labelText: 'Contrasena',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_verPass ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _verPass = !_verPass),
                              ),
                            ),
                            validator: (v) =>
                                (v == null || v.isEmpty) ? 'Ingresa tu contrasena' : null,
                          ),
                          const SizedBox(height: 22),
                          PrimaryButton(
                            texto: 'Continuar',
                            cargando: cargando,
                            onPressed: _enviar,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => context.push('/registro'),
                    child: const Text('Crear cuenta nueva'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
