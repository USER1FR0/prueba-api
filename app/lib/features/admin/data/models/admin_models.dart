import '../../../cuenta/domain/entities/cuenta.dart';
import '../../domain/entities/cliente_resumen.dart';
import '../../domain/entities/usuario_resumen.dart';

class AdminModels {
  static ClienteResumen cliente(Map<String, dynamic> j) {
    final partes = [
      j['nombre'], j['segundoNombre'], j['apellidoPaterno'], j['apellidoMaterno']
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' ');
    return ClienteResumen(
      id: (j['id'] as num).toInt(),
      nombreCompleto: partes,
      correo: (j['correo'] as String?) ?? '',
      activo: j['activo'] == true,
    );
  }

  static UsuarioResumen usuario(Map<String, dynamic> j) => UsuarioResumen(
        id: (j['id'] as num).toInt(),
        clienteId: (j['clienteId'] as num?)?.toInt(),
        correo: (j['correo'] as String?) ?? '',
        activo: j['activo'] == true,
      );

  static Cuenta cuenta(Map<String, dynamic> j) => Cuenta(
        numeroCuenta: (j['numeroCuenta'] as String?) ?? '',
        saldo: (j['saldo'] as num?)?.toDouble() ?? 0,
        estatus: (j['estatus'] as String?) ?? 'ACTIVA',
      );
}
