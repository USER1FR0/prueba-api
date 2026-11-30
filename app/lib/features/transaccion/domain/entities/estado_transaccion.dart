import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

enum EstadoTransaccion { pendiente, enConfirmacion, aplicada, rechazada, noEnviada, desconocido }

EstadoTransaccion estadoDesde(String? v) {
  switch (v) {
    case 'PENDIENTE':
      return EstadoTransaccion.pendiente;
    case 'EN_CONFIRMACION':
      return EstadoTransaccion.enConfirmacion;
    case 'APLICADA':
      return EstadoTransaccion.aplicada;
    case 'RECHAZADA':
      return EstadoTransaccion.rechazada;
    case 'NO_ENVIADA':
      return EstadoTransaccion.noEnviada;
    default:
      return EstadoTransaccion.desconocido;
  }
}

extension EstadoTransaccionUi on EstadoTransaccion {
  String get etiqueta {
    switch (this) {
      case EstadoTransaccion.pendiente:
        return 'En proceso';
      case EstadoTransaccion.enConfirmacion:
        return 'En confirmacion';
      case EstadoTransaccion.aplicada:
        return 'Exitosa';
      case EstadoTransaccion.rechazada:
        return 'Rechazada';
      case EstadoTransaccion.noEnviada:
        return 'No enviada';
      case EstadoTransaccion.desconocido:
        return 'Desconocido';
    }
  }

  Color get color {
    switch (this) {
      case EstadoTransaccion.aplicada:
        return AppTheme.exito;
      case EstadoTransaccion.pendiente:
      case EstadoTransaccion.enConfirmacion:
        return AppTheme.advertencia;
      case EstadoTransaccion.rechazada:
        return AppTheme.error;
      case EstadoTransaccion.noEnviada:
      case EstadoTransaccion.desconocido:
        return AppTheme.gris;
    }
  }

  IconData get icono {
    switch (this) {
      case EstadoTransaccion.aplicada:
        return Icons.check_circle;
      case EstadoTransaccion.pendiente:
      case EstadoTransaccion.enConfirmacion:
        return Icons.hourglass_top;
      case EstadoTransaccion.rechazada:
        return Icons.cancel;
      case EstadoTransaccion.noEnviada:
        return Icons.cloud_off;
      case EstadoTransaccion.desconocido:
        return Icons.help_outline;
    }
  }
}
