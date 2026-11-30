import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../providers/auth_providers.dart';
import '../../../transaccion/presentation/providers/transaccion_providers.dart';
import '../providers/auth_state.dart';

/// Segundo factor con Google Authenticator (TOTP).
/// - ENROLAR (primera vez): muestra el QR para escanear + pide el primer codigo.
/// - TOTP (ya enrolado): solo pide el codigo de 6 digitos.
class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key});
  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final _codigo = TextEditingController();
  bool _bioDisponible = false;
  bool _usandoBiometrico = false;

  @override
  void initState() {
    super.initState();
    _checarBiometrico();
  }

  Future<void> _checarBiometrico() async {
    final ok = await ref.read(biometricServiceProvider).disponible();
    if (mounted) setState(() => _bioDisponible = ok);
  }

  Future<void> _biometrico() async {
    final ok = await ref.read(biometricServiceProvider)
        .confirmar(motivo: 'Confirma tu identidad para iniciar sesion');
    if (!ok) return;
    _usandoBiometrico = true;
    ref.read(authControllerProvider.notifier).verificar('', confirmadoBiometrico: true);
  }

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  void _verificar({bool forzar = false}) {
    if (_codigo.text.length == 6) {
      ref.read(authControllerProvider.notifier).verificar(_codigo.text, forzarSesion: forzar);
    }
  }

  Future<void> _preguntarForzar(String mensaje) async {
    final forzar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sesion activa'),
        content: Text(mensaje),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cerrar la anterior')),
        ],
      ),
    );
    if (forzar == true) {
      if (_usandoBiometrico) {
        ref.read(authControllerProvider.notifier)
            .verificar('', forzarSesion: true, confirmadoBiometrico: true);
      } else {
        _verificar(forzar: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (prev, next) {
      if (next.status == AuthStatus.autenticado) {
        context.go(next.sesion?.esAdmin == true ? '/admin' : '/home');
      } else if (next.conflictoSesion && next.error != null) {
        _preguntarForzar(next.error!);
      } else if (next.status == AuthStatus.otpPendiente && next.error != null && !next.conflictoSesion) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(next.error!)));
      }
    });

    final estado = ref.watch(authControllerProvider);
    final pre = estado.preAuth;
    final cargando = estado.status == AuthStatus.cargando;
    final enrolar = pre?.enrolar ?? false;

    return Scaffold(
      appBar: AppBar(title: Text(enrolar ? 'Configura tu 2FA' : 'Verificacion')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (enrolar) ...[
                  const Icon(Icons.security, size: 40, color: AppTheme.azul),
                  const SizedBox(height: 10),
                  const Text('Activa Google Authenticator',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text(
                    '1. Instala Google Authenticator (o Authy).\n'
                    '2. Escanea este codigo QR.\n'
                    '3. Escribe el codigo de 6 digitos que aparece.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.gris, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  if (pre?.qr != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE6EBF2)),
                      ),
                      child: Image.memory(
                        base64Decode(pre!.qr!.split(',').last),
                        width: 200,
                        height: 200,
                        gaplessPlayback: true,
                      ),
                    ),
                  const SizedBox(height: 18),
                ] else ...[
                  const Icon(Icons.phonelink_lock, size: 40, color: AppTheme.azul),
                  const SizedBox(height: 10),
                  Text(pre?.mensaje ?? 'Escribe el codigo de Google Authenticator.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                ],
                TextField(
                  controller: _codigo,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 28, letterSpacing: 12),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: const InputDecoration(counterText: '', hintText: '------'),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _verificar(),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: (cargando || _codigo.text.length != 6) ? null : () => _verificar(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: cargando
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(enrolar ? 'Activar y continuar' : 'Verificar'),
                    ),
                  ),
                ),
                if (!enrolar && _bioDisponible) ...[
                  const SizedBox(height: 14),
                  Row(children: const [
                    Expanded(child: Divider()),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('o', style: TextStyle(color: AppTheme.gris))),
                    Expanded(child: Divider()),
                  ]),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: cargando ? null : _biometrico,
                      icon: const Icon(Icons.fingerprint),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Iniciar con huella / rostro'),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
