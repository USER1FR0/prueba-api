import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../cuenta/domain/entities/cuenta.dart';
import '../providers/admin_providers.dart';
import '../../../transaccion/presentation/providers/transaccion_providers.dart';

/// Apartado para que el ejecutivo ABONE saldo a una cuenta (suma al saldo actual).
class AdminAsignarSaldoPage extends ConsumerStatefulWidget {
  final Cuenta cuenta;
  const AdminAsignarSaldoPage({super.key, required this.cuenta});
  @override
  ConsumerState<AdminAsignarSaldoPage> createState() => _AdminAsignarSaldoPageState();
}

class _AdminAsignarSaldoPageState extends ConsumerState<AdminAsignarSaldoPage> {
  final _monto = TextEditingController();
  final _otp = TextEditingController();
  bool _bioDisponible = false;
  bool _cargando = false;

  double get _montoVal => double.tryParse(_monto.text) ?? 0;
  double get _nuevoSaldo => widget.cuenta.saldo + _montoVal;

  @override
  void initState() {
    super.initState();
    ref.read(biometricServiceProvider).disponible().then((v) {
      if (mounted) setState(() => _bioDisponible = v);
    });
  }

  @override
  void dispose() {
    _monto.dispose();
    _otp.dispose();
    super.dispose();
  }

  void _rapido(double v) => setState(() {
        _monto.text = v.toStringAsFixed(2);
      });

  Future<void> _abonar({bool biometrico = false}) async {
    final m = _montoVal;
    if (m <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa un monto mayor a cero')));
      return;
    }
    if (biometrico) {
      final ok = await ref.read(biometricServiceProvider)
          .confirmar(motivo: 'Confirma el abono con tu biometria');
      if (!ok) return;
    } else if (_otp.text.trim().length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa el codigo de Google Authenticator (6 digitos)')));
      return;
    }
    setState(() => _cargando = true);
    try {
      await ref.read(adminRepositoryProvider).asignarSaldo(
          widget.cuenta.numeroCuenta, m, biometrico ? '' : _otp.text.trim(),
          confirmadoBiometrico: biometrico);
      ref.invalidate(cuentasAdminProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Se abonaron \$${m.toStringAsFixed(2)} a ${widget.cuenta.numeroCuenta}')));
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
      }
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cuenta;
    return Scaffold(
      appBar: AppBar(title: const Text('Asignar saldo')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Cabecera: cuenta + saldo actual
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.navy, AppTheme.grisAzul],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_outlined, color: Colors.white70),
                        const SizedBox(width: 8),
                        Text(c.numeroCuenta,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(c.estatus,
                              style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Saldo actual', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    Text('\$${c.saldo.toStringAsFixed(2)}',
                        style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Monto a abonar', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _monto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(prefixText: '\$ ', hintText: '0.00'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [100.0, 200.0, 500.0, 1000.0]
                    .map((v) => ActionChip(
                          label: Text('+\$${v.toStringAsFixed(0)}'),
                          onPressed: () => _rapido(v),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 20),
              const Text('Codigo de Google Authenticator',
                  style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextField(
                controller: _otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 6),
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: '000000',
                  helperText: 'Abonar es una operacion sensible: confirma con tu 2FA',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 20),
              // Vista previa
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.exito.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _fila('Saldo actual', '\$${c.saldo.toStringAsFixed(2)}', AppTheme.gris),
                    _fila('Abono', '+\$${_montoVal.toStringAsFixed(2)}', AppTheme.azul),
                    const Divider(),
                    _fila('Nuevo saldo', '\$${_nuevoSaldo.toStringAsFixed(2)}', AppTheme.exito, grande: true),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: (_cargando || _montoVal <= 0 || _otp.text.trim().length != 6) ? null : _abonar,
                icon: _cargando
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.add_card),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Abonar saldo'),
                ),
              ),
              if (_bioDisponible) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: (_cargando || _montoVal <= 0) ? null : () => _abonar(biometrico: true),
                    icon: const Icon(Icons.fingerprint),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text('Abonar con huella / rostro'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _fila(String k, String v, Color color, {bool grande = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: TextStyle(color: grande ? null : AppTheme.gris, fontSize: grande ? 15 : 13,
                fontWeight: grande ? FontWeight.w700 : FontWeight.normal)),
            Text(v, style: TextStyle(color: color, fontSize: grande ? 20 : 14, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
