import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../catalogo/domain/entities/producto.dart';
import '../../../cuenta/domain/entities/cuenta.dart';
import '../../../cuenta/presentation/cuenta_providers.dart';
import '../providers/transaccion_providers.dart';
import 'comprobante_page.dart';

class CompraPage extends ConsumerStatefulWidget {
  final Producto producto;
  const CompraPage({super.key, required this.producto});

  @override
  ConsumerState<CompraPage> createState() => _CompraPageState();
}

class _CompraPageState extends ConsumerState<CompraPage> {
  final _formKey = GlobalKey<FormState>();
  String? _numeroCuenta;
  final _telefono = TextEditingController();
  final _referencia = TextEditingController();
  final _monto = TextEditingController();
  final _codigo = TextEditingController();
  bool _navego = false;
  bool _bioDisponible = false;

  bool get _pideTelefono => widget.producto.esRecarga && !widget.producto.esCanjeable;

  @override
  void initState() {
    super.initState();
    if (widget.producto.precio != null) {
      _monto.text = widget.producto.precio!.toStringAsFixed(2);
    }
    ref.read(biometricServiceProvider).disponible().then((v) {
      if (mounted) setState(() => _bioDisponible = v);
    });
  }

  @override
  void dispose() {
    _telefono.dispose();
    _referencia.dispose();
    _monto.dispose();
    _codigo.dispose();
    super.dispose();
  }

  double _saldoCuenta() {
    final cuentas = ref.read(misCuentasProvider).value ?? const <Cuenta>[];
    for (final c in cuentas) {
      if (c.numeroCuenta == _numeroCuenta) return c.saldo;
    }
    return 0;
  }

  void _pagar() {
    if (_numeroCuenta == null) {
      _aviso('Selecciona una cuenta');
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final p = widget.producto;
    final monto = double.tryParse(_monto.text) ?? (p.precio ?? 0);
    if (monto <= 0) {
      _aviso('El monto debe ser mayor a cero');
      return;
    }
    if (monto > _saldoCuenta()) {
      _aviso('Saldo insuficiente en la cuenta seleccionada');
      return;
    }
    ref.read(compraControllerProvider.notifier).iniciar(
          idServicio: p.idServicio,
          idProducto: p.idProducto,
          numeroCuenta: _numeroCuenta!,
          monto: monto,
          telefono: _pideTelefono ? _telefono.text : null,
          referencia: p.esServicio ? _referencia.text : null,
        );
  }

  void _confirmar() {
    if (_codigo.text.length == 6) {
      ref.read(compraControllerProvider.notifier).confirmarOtp(_codigo.text);
    }
  }

  void _aviso(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final p = widget.producto;
    final cuentas = ref.watch(misCuentasProvider);
    final estado = ref.watch(compraControllerProvider);
    final cargando = estado.status == CompraStatus.cargando;
    final pideCodigo = estado.status == CompraStatus.otpEnviado;

    ref.listen<CompraState>(compraControllerProvider, (prev, next) {
      if (_navego) return;
      if (next.status == CompraStatus.aplicada ||
          next.status == CompraStatus.enConfirmacion ||
          next.status == CompraStatus.rechazada) {
        _navego = true;
        // Refresca saldo y historial automaticamente (sin recargar la pagina).
        ref.invalidate(misCuentasProvider);
        ref.invalidate(historialControllerProvider);
        final args = ComprobanteArgs(next.resultado!, motivo: next.mensaje, legend: p.legend);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.pushReplacement('/comprobante', extra: args);
        });
      } else if (next.status == CompraStatus.error && next.mensaje != null) {
        _aviso(next.mensaje!);
      } else if (next.status == CompraStatus.otpEnviado && next.mensaje != null) {
        _aviso(next.mensaje!); // codigo incorrecto
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar compra')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(p.nombre, style: Theme.of(context).textTheme.titleLarge),
                Text(p.servicio, style: const TextStyle(color: AppTheme.gris)),
                const SizedBox(height: 20),
                // ---- Datos de la compra (deshabilitados al pedir codigo) ----
                AbsorbPointer(
                  absorbing: pideCodigo,
                  child: Opacity(
                    opacity: pideCodigo ? 0.5 : 1,
                    child: Column(
                      children: [
                        cuentas.when(
                          loading: () => const Center(
                              child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
                          error: (e, _) => Text('No se pudieron cargar tus cuentas: $e',
                              style: const TextStyle(color: AppTheme.error)),
                          data: (lista) {
                            final activas = lista.where((c) => c.activa).toList();
                            if (activas.isEmpty) {
                              return const Text('No tienes cuentas activas.',
                                  style: TextStyle(color: AppTheme.error));
                            }
                            if (activas.length == 1) {
                              _numeroCuenta = activas.first.numeroCuenta;
                              final c = activas.first;
                              return InputDecorator(
                                decoration: const InputDecoration(labelText: 'Cuenta'),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(c.numeroCuenta, style: const TextStyle(fontWeight: FontWeight.w600)),
                                    Text('Saldo: \$${c.saldo.toStringAsFixed(2)}',
                                        style: const TextStyle(color: AppTheme.gris)),
                                  ],
                                ),
                              );
                            }
                            return DropdownButtonFormField<String>(
                              value: _numeroCuenta,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Cuenta'),
                              items: activas
                                  .map((Cuenta c) => DropdownMenuItem(
                                        value: c.numeroCuenta,
                                        child: Text('${c.numeroCuenta}  ·  \$${c.saldo.toStringAsFixed(2)}'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _numeroCuenta = v),
                              validator: (_) => _numeroCuenta == null ? 'Selecciona una cuenta' : null,
                            );
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _monto,
                          readOnly: p.esRecarga,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          decoration: const InputDecoration(labelText: 'Monto', prefixText: '\$ '),
                          validator: (v) {
                            final m = double.tryParse(v ?? '');
                            return (m == null || m <= 0) ? 'Monto invalido' : null;
                          },
                        ),
                        if (_pideTelefono) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _telefono,
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(labelText: 'Telefono a recargar', counterText: ''),
                            validator: (v) => (v == null || v.length != 10) ? 'Telefono de 10 digitos' : null,
                          ),
                        ],
                        if (p.esServicio) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _referencia,
                            maxLength: 30,
                            decoration: const InputDecoration(labelText: 'Referencia del servicio', counterText: ''),
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Ingresa la referencia' : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ---- Confirmacion: codigo TOTP inline (web) o boton Pagar ----
                if (pideCodigo) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.azul.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.phonelink_lock, color: AppTheme.azul, size: 32),
                        const SizedBox(height: 10),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Codigo de Google Authenticator',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _codigo,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 6),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                          decoration: const InputDecoration(
                            counterText: '',
                            hintText: '000000',
                            helperText: 'Confirma esta operacion con tu 2FA',
                          ),
                          onChanged: (_) => setState(() {}),
                          onSubmitted: (_) => _confirmar(),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _codigo.text.length != 6 ? null : _confirmar,
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text('Confirmar compra'),
                            ),
                          ),
                        ),
                        if (_bioDisponible) ...[
                          const SizedBox(height: 4),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => ref.read(compraControllerProvider.notifier).confirmarBiometrico(),
                              icon: const Icon(Icons.fingerprint),
                              label: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text('Confirmar con huella / rostro'),
                              ),
                            ),
                          ),
                        ],
                        TextButton(
                          onPressed: () => ref.read(compraControllerProvider.notifier).reiniciar(),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                ] else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: cargando ? null : _pagar,
                      icon: cargando
                          ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.lock),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(cargando ? 'Procesando...' : 'Pagar'),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'En web confirmas con Google Authenticator; en movil con tu biometria.',
                  style: TextStyle(fontSize: 12, color: AppTheme.gris),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
