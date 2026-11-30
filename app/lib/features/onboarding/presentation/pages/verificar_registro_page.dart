import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../providers/onboarding_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class VerificarRegistroPage extends ConsumerStatefulWidget {
  final String correo;
  const VerificarRegistroPage({super.key, required this.correo});
  @override
  ConsumerState<VerificarRegistroPage> createState() => _VerificarRegistroPageState();
}

class _VerificarRegistroPageState extends ConsumerState<VerificarRegistroPage> {
  final _codigo = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  void _verificar() {
    if (_codigo.text.length == 6) {
      ref.read(verificacionRegistroControllerProvider.notifier)
          .verificar(widget.correo, _codigo.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(verificacionRegistroControllerProvider);

    ref.listen<VerificacionState>(verificacionRegistroControllerProvider, (prev, next) {
      if (next.exito) {
        // Si quien registra es un ejecutivo (sigue autenticado), vuelve al panel; si es
        // auto-registro de un cliente nuevo, va a iniciar sesion.
        final esAdmin = ref.read(authControllerProvider).sesion?.esAdmin ?? false;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            icon: const Icon(Icons.verified, color: AppTheme.exito, size: 40),
            title: const Text('Correo verificado'),
            content: Text(esAdmin
                ? 'La cuenta del cliente quedo activa.'
                : 'Tu cuenta esta activa. Ya puedes iniciar sesion.'),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.go(esAdmin ? '/admin/clientes' : '/login');
                },
                child: Text(esAdmin ? 'Volver al panel' : 'Iniciar sesion'),
              ),
            ],
          ),
        );
      }
      if (next.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next.error!)));
      }
      if (next.info != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next.info!)));
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Verifica tu correo')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: AppCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mark_email_unread_outlined, size: 44, color: AppTheme.azul),
                  const SizedBox(height: 14),
                  Text('Enviamos un codigo a\n${widget.correo}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _codigo,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 28, letterSpacing: 12, fontWeight: FontWeight.bold),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(counterText: '', hintText: '------'),
                    onSubmitted: (_) => _verificar(),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    texto: 'Verificar',
                    cargando: estado.cargando,
                    onPressed: _verificar,
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => ref.read(verificacionRegistroControllerProvider.notifier)
                        .reenviar(widget.correo),
                    child: const Text('Reenviar codigo'),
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
