import 'package:dio/dio.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/entities/estado_transaccion.dart';
import '../../domain/entities/transaccion.dart';

/// Argumentos del comprobante: la transaccion y la leyenda del producto (opcional).
class ComprobanteArgs {
  final Transaccion tx;
  final String? motivo;
  final String? legend; // leyenda/instrucciones del producto (GestoPago)
  const ComprobanteArgs(this.tx, {this.motivo, this.legend});
}

/// Leyendas fijas de atencion y soporte (las que no dependen del producto).
const String kLegendAtencion =
    'Atencion a clientes: para dudas sobre el producto adquirido, comunicate con el proveedor del servicio.';
const String kLegendSoporte =
    'Soporte GestoPago: conserva tu numero de referencia y este comprobante para cualquier aclaracion.';

/// Comprobante/recibo de la operacion. Compartible, por correo e imprimible (PDF).
class ComprobantePage extends StatelessWidget {
  final ComprobanteArgs args;
  const ComprobantePage({super.key, required this.args});

  Transaccion get tx => args.tx;
  EstadoTransaccion get estado => tx.estado;

  String get _iniciales {
    final base = (tx.servicio ?? tx.nombreProducto ?? '?').trim();
    final partes = base.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (partes.isEmpty) return '?';
    if (partes.length == 1) {
      return partes.first.substring(0, partes.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return (partes[0][0] + partes[1][0]).toUpperCase();
  }

  Widget _banner() => Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFF2F5F9),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        padding: const EdgeInsets.all(14),
        child: Image.network(
          AppConfig.imagenServicio(tx.idServicio),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.navy, AppTheme.grisAzul],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            alignment: Alignment.center,
            child: Text(_iniciales,
                style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
          ),
        ),
      );

  String _fecha(DateTime? f) {
    if (f == null) return '-';
    String d(int n) => n.toString().padLeft(2, '0');
    return '${d(f.day)}/${d(f.month)}/${f.year}  ${d(f.hour)}:${d(f.minute)}';
  }

  String _subtitulo() {
    switch (estado) {
      case EstadoTransaccion.aplicada:
        return 'Tu operacion se realizo correctamente.';
      case EstadoTransaccion.enConfirmacion:
        return 'Tu operacion quedo en confirmacion; aparecera en el historial al confirmarse.';
      case EstadoTransaccion.rechazada:
        return args.motivo ?? 'La operacion fue rechazada por el proveedor. No se realizo ningun cargo.';
      case EstadoTransaccion.noEnviada:
        return 'No se pudo conectar con el proveedor. No se realizo ningun cargo.';
      default:
        return args.motivo ?? 'Estado de la operacion.';
    }
  }

  List<MapEntry<String, String>> _filas() => [
        if ((tx.nombreProducto ?? '').isNotEmpty) MapEntry('Concepto', tx.nombreProducto!),
        if ((tx.servicio ?? '').isNotEmpty) MapEntry('Servicio', tx.servicio!),
        MapEntry('Referencia', tx.referenciaOperacion),
        if (tx.numAutorizacion != null) MapEntry('Autorizacion', tx.numAutorizacion!),
        MapEntry('Cuenta', tx.numeroCuenta),
        MapEntry('Fecha', _fecha(tx.fecha)),
        MapEntry('Estado', estado.etiqueta),
      ];

  List<String> _leyendas() => [
        if ((args.legend ?? '').trim().isNotEmpty) args.legend!.trim(),
        kLegendAtencion,
        kLegendSoporte,
      ];

  String _texto() {
    final b = StringBuffer();
    b.writeln('COMPROBANTE GESTOPAGO');
    b.writeln('Monto: \$${tx.monto.toStringAsFixed(2)}');
    b.writeln(estado.etiqueta);
    for (final f in _filas()) {
      b.writeln('${f.key}: ${f.value}');
    }
    b.writeln('');
    for (final l in _leyendas()) {
      b.writeln(l);
    }
    return b.toString();
  }

  Future<void> _compartir() async {
    try {
      final bytes = await _pdf();
      final ref = tx.referenciaOperacion;
      await Share.shareXFiles(
        [XFile.fromData(bytes, name: 'comprobante_$ref.pdf', mimeType: 'application/pdf')],
        subject: 'Comprobante GestoPago',
        text: 'Comprobante GestoPago',
      );
    } catch (_) {
      // Respaldo: si no se puede compartir el PDF, comparte el texto.
      await Share.share(_texto(), subject: 'Comprobante GestoPago');
    }
  }

  Future<void> _correo() async {
    final uri = Uri(
      scheme: 'mailto',
      query: 'subject=${Uri.encodeComponent('Comprobante GestoPago')}'
          '&body=${Uri.encodeComponent(_texto())}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _imprimir() async {
    await Printing.layoutPdf(onLayout: (format) async => _pdf());
  }

  // ----- PDF estilo comprobante -----
  List<int> _estadoRgb() {
    switch (estado) {
      case EstadoTransaccion.aplicada:
        return [31, 164, 99];
      case EstadoTransaccion.rechazada:
        return [214, 69, 69];
      case EstadoTransaccion.pendiente:
      case EstadoTransaccion.enConfirmacion:
        return [224, 138, 0];
      default:
        return [138, 151, 168];
    }
  }

  Future<Uint8List> _pdf() async {
    final fontR = await PdfGoogleFonts.robotoRegular();
    final fontB = await PdfGoogleFonts.robotoBold();
    final doc = pw.Document(theme: pw.ThemeData.withFont(base: fontR, bold: fontB));
    final navy = PdfColor.fromInt(0xFF0D1B2A);
    final gris = PdfColor.fromInt(0xFF8A97A8);
    final rgb = _estadoRgb();
    final estadoColor = PdfColor(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255);

    // Imagen del producto: bajamos los bytes nosotros (en web networkImage NO lanza en 404
    // y entrega un provider roto que revienta el layout del PDF -> hoja en blanco).
    // Solo usamos la imagen si el GET fue 200 real; si no, va el monograma.
    pw.ImageProvider? img;
    try {
      final resp = await Dio().get<List<int>>(
        AppConfig.imagenServicio(tx.idServicio),
        options: Options(responseType: ResponseType.bytes, validateStatus: (s) => s == 200),
      );
      final data = resp.data;
      if (data != null && data.isNotEmpty) {
        img = pw.MemoryImage(Uint8List.fromList(data));
      }
    } catch (_) {
      img = null;
    }

    final banner = pw.Container(
      height: 90,
      width: double.infinity,
      decoration: pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF2F5F9),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.all(10),
      child: img != null
          ? pw.Image(img, fit: pw.BoxFit.contain)
          : pw.Text(_iniciales,
              style: pw.TextStyle(fontSize: 34, fontWeight: pw.FontWeight.bold, color: navy)),
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(0),
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              color: navy,
              padding: const pw.EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: pw.Text('GestoPago',
                  style: pw.TextStyle(color: PdfColors.white, fontSize: 18, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(22),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  banner,
                  pw.SizedBox(height: 16),
                  pw.Text('Comprobante de operacion', style: pw.TextStyle(fontSize: 12, color: gris)),
                  pw.SizedBox(height: 2),
                  pw.Text('\$${tx.monto.toStringAsFixed(2)}',
                      style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold, color: navy)),
                  pw.SizedBox(height: 2),
                  pw.Text(estado.etiqueta,
                      style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: estadoColor)),
                  pw.SizedBox(height: 14),
                  pw.Divider(color: PdfColor.fromInt(0xFFE2E8F0)),
                  pw.SizedBox(height: 4),
                  ..._filas().map((f) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 4),
                        child: pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(f.key, style: pw.TextStyle(color: gris, fontSize: 11)),
                            pw.Expanded(
                              child: pw.Text(f.value,
                                  textAlign: pw.TextAlign.right,
                                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11, color: navy)),
                            ),
                          ],
                        ),
                      )),
                  pw.SizedBox(height: 12),
                  pw.Divider(color: PdfColor.fromInt(0xFFE2E8F0)),
                  pw.SizedBox(height: 8),
                  ..._leyendas().map((l) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 6),
                        child: pw.Text(l, style: pw.TextStyle(fontSize: 8.5, color: gris)),
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  @override
  Widget build(BuildContext context) {
    final color = estado.color;
    final leyendas = _leyendas();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: Navigator.canPop(context),
        title: const Text('Comprobante'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                _banner(),
                const SizedBox(height: 16),
                Container(
                  height: 76,
                  width: 76,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(estado.icono, color: color, size: 42),
                ),
                const SizedBox(height: 14),
                Text(estado.etiqueta, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(_subtitulo(), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.gris)),
                if ((tx.nombreProducto ?? '').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(tx.nombreProducto!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 6),
                Text('\$${tx.monto.toStringAsFixed(2)}', style: Theme.of(context).textTheme.headlineLarge),
                const SizedBox(height: 20),
                AppCard(
                  child: Column(
                    children: [for (final f in _filas()) _fila(f.key, f.value)],
                  ),
                ),
                const SizedBox(height: 12),
                // Leyendas (producto + atencion + soporte)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F7FB),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < leyendas.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        Text(leyendas[i],
                            style: const TextStyle(fontSize: 11, color: AppTheme.grisAzul, height: 1.35)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _accion(Icons.share, 'Compartir', _compartir)),
                    const SizedBox(width: 10),
                    Expanded(child: _accion(Icons.print_outlined, 'Imprimir', _imprimir)),
                  ],
                ),
                const SizedBox(height: 18),
                PrimaryButton(
                    texto: 'Listo',
                    onPressed: () =>
                        Navigator.canPop(context) ? context.pop() : context.go('/home')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accion(IconData icono, String texto, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 20),
            const SizedBox(height: 4),
            Text(texto, style: const TextStyle(fontSize: 12)),
          ],
        ),
      );

  Widget _fila(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(k, style: const TextStyle(color: AppTheme.gris)),
            Flexible(
              child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}
