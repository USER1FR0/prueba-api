import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/dropdown_buscable.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import 'perfil_providers.dart';

/// Edicion del cliente: SOLO telefono, direccion y ocupacion.
/// La direccion se autollena por codigo postal (igual que el registro).
class PerfilEditarPage extends ConsumerStatefulWidget {
  const PerfilEditarPage({super.key});
  @override
  ConsumerState<PerfilEditarPage> createState() => _PerfilEditarPageState();
}

class _PerfilEditarPageState extends ConsumerState<PerfilEditarPage> {
  final _formKey = GlobalKey<FormState>();
  final _telMovil = TextEditingController();
  final _telAlt = TextEditingController();
  final _calle = TextEditingController();
  final _numExt = TextEditingController();
  final _numInt = TextEditingController();
  final _municipio = TextEditingController();
  final _estado = TextEditingController();
  final _cp = TextEditingController();
  String? _ocupacion;
  String? _colonia;
  List<String> _colonias = [];
  bool _cpCargando = false;
  String? _cpError;

  bool _cargando = false;
  bool _prefilled = false;

  static const _ocupaciones = [
    'Administracion', 'Agricultura / Ganaderia', 'Arquitectura', 'Artes / Diseno',
    'Comercio / Ventas', 'Construccion', 'Contabilidad / Finanzas', 'Derecho',
    'Docencia / Educacion', 'Enfermeria / Salud', 'Gastronomia / Cocina', 'Ingenieria',
    'Mecanica', 'Medicina', 'Oficios varios', 'Programacion / TI', 'Seguridad',
    'Servicios domesticos', 'Transporte / Chofer', 'Estudiante', 'Jubilado', 'Hogar',
    'Desempleado', 'Otro'
  ];

  @override
  void dispose() {
    for (final c in [_telMovil, _telAlt, _calle, _numExt, _numInt, _municipio, _estado, _cp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _buscarCp(String cp) async {
    if (cp.length != 5) return;
    setState(() {
      _cpCargando = true;
      _cpError = null;
    });
    try {
      final datos = await ref.read(dioClientProvider).get('/codigos-postales/$cp');
      final d = datos as Map<String, dynamic>;
      final colonias = (d['colonias'] as List?)?.map((e) => e.toString()).toList() ?? const [];
      if (!mounted) return;
      setState(() {
        _estado.text = (d['estado'] as String?) ?? '';
        _municipio.text = (d['municipio'] as String?) ?? '';
        _colonias = colonias;
        _colonia = colonias.length == 1 ? colonias.first : null;
        _cpCargando = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _cpCargando = false;
        _cpError = e.mensaje;
        _colonias = [];
        _colonia = null;
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_colonia == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selecciona tu colonia (busca por codigo postal)')));
      return;
    }
    final cambios = <String, dynamic>{
      'telefonoMovil': _telMovil.text.trim(),
      if (_telAlt.text.trim().isNotEmpty) 'telefonoAlterno': _telAlt.text.trim(),
      if (_ocupacion != null) 'ocupacion': _ocupacion,
      'domicilio': {
        'calle': _calle.text.trim(),
        'numeroExterior': _numExt.text.trim(),
        if (_numInt.text.trim().isNotEmpty) 'numeroInterior': _numInt.text.trim(),
        'colonia': _colonia,
        'municipio': _municipio.text.trim(),
        'estado': _estado.text.trim(),
        'codigoPostal': _cp.text.trim(),
        'pais': 'MX',
      },
    };

    setState(() => _cargando = true);
    try {
      await ref.read(perfilRepositoryProvider).editarMiPerfil(cambios);
      ref.invalidate(miPerfilProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Datos actualizados')));
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(miPerfilProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Editar datos')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (p) {
          if (!_prefilled) {
            _telMovil.text = p.telefonoMovil ?? '';
            _telAlt.text = p.telefonoAlterno ?? '';
            _calle.text = p.calle ?? '';
            _numExt.text = p.numeroExterior ?? '';
            _numInt.text = p.numeroInterior ?? '';
            _municipio.text = p.municipio ?? '';
            _estado.text = p.estado ?? '';
            _cp.text = p.codigoPostal ?? '';
            if ((p.colonia ?? '').isNotEmpty) {
              _colonia = p.colonia;
              _colonias = [p.colonia!];
            }
            _ocupacion = _ocupaciones.contains(p.ocupacion) ? p.ocupacion : null;
            _prefilled = true;
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text('Solo puedes editar tu telefono, direccion y ocupacion. '
                        'Nombre, correo, CURP, RFC y saldo no se modifican aqui.',
                        style: TextStyle(color: AppTheme.gris, fontSize: 12)),
                    const SizedBox(height: 16),
                    _titulo('Contacto'),
                    _campo(_telMovil, 'Telefono movil', req: true, telefono: true),
                    _campo(_telAlt, 'Telefono alterno (opcional)', telefono: true),
                    _titulo('Ocupacion'),
                    DropdownBuscable<String>(
                      label: 'Ocupacion',
                      valor: _ocupacion,
                      opciones: _ocupaciones.map((e) => OpcionDropdown<String>(e, e)).toList(),
                      onChanged: (v) => setState(() => _ocupacion = v),
                    ),
                    const SizedBox(height: 12),
                    _titulo('Direccion'),
                    _cpField(),
                    if (_cpError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(_cpError!, style: const TextStyle(color: AppTheme.error, fontSize: 12)),
                      ),
                    _campo(_estado, 'Estado', req: true, readOnly: true),
                    _campo(_municipio, 'Municipio', req: true, readOnly: true),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: DropdownBuscable<String>(
                        label: 'Colonia',
                        valor: _colonia,
                        opciones: _colonias.map((e) => OpcionDropdown<String>(e, e)).toList(),
                        onChanged: (v) => setState(() => _colonia = v),
                        validator: (v) => v == null ? 'Selecciona la colonia' : null,
                      ),
                    ),
                    _campo(_calle, 'Calle', req: true, max: 60),
                    _campo(_numExt, 'Numero exterior', req: true, max: 10),
                    _campo(_numInt, 'Numero interior (opcional)', max: 10),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _cargando ? null : _guardar,
                      child: _cargando
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text('Guardar cambios'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _titulo(String t) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.grisAzul)),
      );

  Widget _cpField() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _cp,
          keyboardType: TextInputType.number,
          maxLength: 5,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Codigo postal',
            counterText: '',
            suffixIcon: _cpCargando
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                : IconButton(icon: const Icon(Icons.search), onPressed: () => _buscarCp(_cp.text)),
          ),
          onChanged: (v) {
            if (v.length == 5) _buscarCp(v);
          },
          validator: (v) => (v == null || v.length != 5) ? 'CP de 5 digitos' : null,
        ),
      );

  Widget _campo(TextEditingController c, String label,
      {bool req = false, bool telefono = false, bool readOnly = false, int? max}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        readOnly: readOnly,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        keyboardType: telefono ? TextInputType.phone : TextInputType.text,
        maxLength: telefono ? 10 : max,
        inputFormatters: telefono ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: (v) {
          final val = (v ?? '').trim();
          if (req && val.isEmpty) return 'Campo obligatorio';
          if (val.isEmpty) return null;
          if (telefono && val.length != 10) return 'Deben ser 10 digitos';
          return null;
        },
      ),
    );
  }
}
