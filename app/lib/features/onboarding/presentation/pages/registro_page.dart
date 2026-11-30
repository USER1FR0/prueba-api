import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/dropdown_buscable.dart';
import '../../../../core/catalogos/paises.dart';
import '../../../../core/catalogos/paises_provider.dart';
import '../../domain/entities/registro_cliente.dart';
import '../providers/onboarding_providers.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class RegistroPage extends ConsumerStatefulWidget {
  const RegistroPage({super.key});
  @override
  ConsumerState<RegistroPage> createState() => _RegistroPageState();
}

class _RegistroPageState extends ConsumerState<RegistroPage> {
  final _keys = List.generate(5, (_) => GlobalKey<FormState>());
  int _step = 0;
  bool _correoVerificado = false;
  String? _correoVerif;
  bool _verificandoCorreo = false;

  final _nombre = TextEditingController();
  final _segNombre = TextEditingController();
  final _apPaterno = TextEditingController();
  final _apMaterno = TextEditingController();
  final _curp = TextEditingController();
  final _rfc = TextEditingController();
  final _correo = TextEditingController();
  final _telMovil = TextEditingController();
  final _telAlt = TextEditingController();
  final _empresa = TextEditingController();
  final _calle = TextEditingController();
  final _numExt = TextEditingController();
  final _numInt = TextEditingController();
  final _cp = TextEditingController();
  final _estado = TextEditingController();
  final _municipio = TextEditingController();
  final _coloniaManual = TextEditingController();
  final _password = TextEditingController();
  final _passwordConf = TextEditingController();

  DateTime? _fechaNac;
  String? _sexo;
  String? _estadoCivil;
  String? _colonia;
  String? _ocupacion;
  String? _rangoIngreso;
  bool _cpManual = false;
  String? _paisIso = 'MX';
  String? _nacionalidad = 'Mexicano';
  bool _verPass = false;
  bool _verPassConf = false;
  bool _verificando = false;
  final Map<String, String?> _errDup = {}; // 'correo'/'curp'/'rfc' -> mensaje

  Future<void> _checarDup(String tipo, String valor) async {
    final v = valor.trim();
    if (v.isEmpty) return;
    final ctrl = ref.read(registroControllerProvider.notifier);
    String? err;
    if (tipo == 'correo') {
      err = await ctrl.checarDisponibilidad(correo: '$v@gmail.com');
    } else if (tipo == 'curp') {
      err = await ctrl.checarDisponibilidad(curp: v);
    } else if (tipo == 'rfc') {
      err = await ctrl.checarDisponibilidad(rfc: v);
    }
    if (!mounted) return;
    setState(() => _errDup[tipo] = err);
  }

  static const _pasos = ['Personales', 'Contacto', 'Laboral', 'Domicilio', 'Acceso'];
  static const _sexos = {'MASCULINO': 'Masculino', 'FEMENINO': 'Femenino', 'OTRO': 'Otro'};
  static const _estadosCiviles = {
    'SOLTERO': 'Soltero(a)', 'CASADO': 'Casado(a)', 'DIVORCIADO': 'Divorciado(a)',
    'VIUDO': 'Viudo(a)', 'UNION_LIBRE': 'Union libre',
  };
  static const _ocupaciones = [
    'Administracion', 'Agricultura / Ganaderia', 'Arquitectura', 'Artes / Diseno',
    'Comercio / Ventas', 'Construccion', 'Contabilidad / Finanzas', 'Derecho',
    'Docencia / Educacion', 'Enfermeria / Salud', 'Gastronomia / Cocina', 'Ingenieria',
    'Mecanica', 'Medicina', 'Oficios varios', 'Programacion / TI', 'Seguridad',
    'Servicios domesticos', 'Transporte / Chofer', 'Estudiante', 'Jubilado', 'Hogar',
    'Desempleado', 'Otro'
  ];
  static const _ingresos = <String, double>{
    'Menos de \$10,000': 5000, '\$10,000 a \$20,000': 15000,
    '\$20,000 a \$40,000': 30000, 'Mas de \$40,000': 50000,
  };
  static final _reCurp = RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$');
  static final _reRfc = RegExp(r'^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$');
  static final _rePass = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^A-Za-z0-9]).{8,}$');

  @override
  void dispose() {
    for (final c in [
      _nombre, _segNombre, _apPaterno, _apMaterno, _curp, _rfc, _correo,
      _telMovil, _telAlt, _empresa, _calle, _numExt, _numInt, _cp, _estado, _municipio,
      _coloniaManual, _password, _passwordConf
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _correoCompleto => '${_correo.text.trim()}@gmail.com';
  bool get _correoOk => RegExp(r'^[a-zA-Z0-9._%+-]{3,}$').hasMatch(_correo.text.trim());
  bool get _estaVerificado => _correoVerificado && _correoVerif == _correoCompleto;

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  void _aviso(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _pickFecha() async {
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(hoy.year - 25),
      firstDate: DateTime(1900),
      lastDate: DateTime(hoy.year - 18, hoy.month, hoy.day),
    );
    if (d != null) setState(() => _fechaNac = d);
  }

  Future<void> _avanzar() async {
    if (!(_keys[_step].currentState?.validate() ?? true)) return;
    if (_step == 0 && _fechaNac == null) {
      _aviso('Selecciona tu fecha de nacimiento');
      return;
    }

    // Si hay un duplicado ya detectado en este paso, no avanzar.
    if ((_step == 0 && (_errDup['curp'] != null || _errDup['rfc'] != null)) ||
        (_step == 1 && _errDup['correo'] != null)) {
      _aviso('Corrige los datos ya registrados antes de continuar.');
      return;
    }
    // No se puede pasar de Contacto sin verificar el correo (pre-registro).
    if (_step == 1 && !_estaVerificado) {
      _aviso('Verifica tu correo para continuar.');
      return;
    }

    if (_step < 4) {
      setState(() => _step++);
    } else {
      _enviar();
    }
  }

  void _enviar() {
    final colonia = _cpManual ? _coloniaManual.text.trim() : (_colonia ?? '');
    final registro = RegistroCliente(
      nombre: _nombre.text.trim(),
      segundoNombre: _segNombre.text.trim(),
      apellidoPaterno: _apPaterno.text.trim(),
      apellidoMaterno: _apMaterno.text.trim(),
      fechaNacimiento: _fmt(_fechaNac!),
      curp: _curp.text.trim(),
      rfc: _rfc.text.trim(),
      sexo: _sexo!,
      nacionalidad: _nacionalidad ?? 'Mexicano',
      estadoCivil: _estadoCivil!,
      correo: '${_correo.text.trim()}@gmail.com',
      telefonoMovil: _telMovil.text.trim(),
      telefonoAlterno: _telAlt.text.trim(),
      ocupacion: _ocupacion,
      empresa: _empresa.text.trim(),
      ingresoMensual: _ingresos[_rangoIngreso],
      password: _password.text,
      calle: _calle.text.trim(),
      numeroExterior: _numExt.text.trim(),
      numeroInterior: _numInt.text.trim(),
      colonia: colonia,
      municipio: _municipio.text.trim(),
      estado: _estado.text.trim(),
      codigoPostal: _cp.text.trim(),
      pais: _paisIso ?? 'MX',
    );
    ref.read(registroControllerProvider.notifier).registrar(registro);
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(registroControllerProvider);
    final colonias = estado.cpInfo?.colonias ?? const <String>[];

    ref.listen<RegistroState>(registroControllerProvider, (prev, next) {
      if (next.cpInfo != null && next.cpInfo != prev?.cpInfo) {
        _estado.text = next.cpInfo!.estado ?? '';
        _municipio.text = next.cpInfo!.municipio ?? '';
        final cols = next.cpInfo!.colonias;
        setState(() {
          _cpManual = false;
          // Si el CP solo tiene una colonia, la autoseleccionamos.
          _colonia = cols.length == 1 ? cols.first : null;
        });
      }
      if (next.cpError != null && next.cpError != prev?.cpError) {
        setState(() => _cpManual = true);
        _aviso('No pudimos autocompletar el CP. Llenalo manualmente.');
      }
      if (next.error != null) _aviso(next.error!);
      if (next.exito) {
        final esAdmin = ref.read(authControllerProvider).sesion?.esAdmin ?? false;
        context.go(esAdmin ? '/admin/clientes' : '/login');
      }
    });


    final pasos = [
      _pasoPersonales(),
      _pasoContacto(),
      _pasoLaboral(),
      _pasoDomicilio(colonias),
      _pasoAcceso(),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Crear cuenta')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Paso ${_step + 1} de 5 · ${_pasos[_step]}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text('${(((_step + 1) / 5) * 100).round()}%',
                            style: const TextStyle(color: AppTheme.gris)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(value: (_step + 1) / 5, minHeight: 6),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  children: [pasos[_step]],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      if (_step > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _step--),
                            child: const Text('Atras'),
                          ),
                        ),
                      if (_step > 0) const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: (estado.enviando || _verificando) ? null : _avanzar,
                          child: (estado.enviando || _verificando)
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : Text(_step == 4 ? 'Crear cuenta' : 'Siguiente'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Pasos ----------
  Widget _form(int i, List<Widget> hijos) => Form(
        key: _keys[i],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: hijos),
      );

  Widget _pasoPersonales() => _form(0, [
        _campo(_nombre, 'Nombre', req: true, max: 40, contador: true, nombre: true),
        _campo(_segNombre, 'Segundo nombre (opcional)', max: 40, contador: true, nombre: true),
        _campo(_apPaterno, 'Apellido paterno', req: true, max: 40, contador: true, nombre: true),
        _campo(_apMaterno, 'Apellido materno', req: true, max: 40, contador: true, nombre: true),
        _fecha(),
        _dropdown('Sexo', _sexos, _sexo, (v) => setState(() => _sexo = v), buscable: false),
        _dropdown('Estado civil', _estadosCiviles, _estadoCivil, (v) => setState(() => _estadoCivil = v), buscable: false),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownBuscable<String>(
            label: 'Nacionalidad',
            valor: _nacionalidad,
            opciones: (ref.watch(nacionalidadesProvider).valueOrNull ?? kNacionalidades)
                .map((n) => OpcionDropdown<String>(n, n))
                .toList(),
            onChanged: (v) => setState(() => _nacionalidad = v),
            validator: (v) => v == null ? 'Selecciona tu nacionalidad' : null,
          ),
        ),
        _campo(_curp, 'CURP', req: true, upper: true, max: 18, contador: true, curp: true, dupKey: 'curp'),
        _campo(_rfc, 'RFC', req: true, upper: true, max: 13, contador: true, rfc: true, dupKey: 'rfc'),
      ]);

  Widget _pasoContacto() => _form(1, [
        _campo(_correo, 'Correo', req: true, gmail: true, dupKey: 'correo', max: 64, contador: true),
        _bloqueVerificacion(),
        const SizedBox(height: 4),
        _campo(_telMovil, 'Telefono movil', req: true, digits: true, max: 10, contador: true),
        _campo(_telAlt, 'Telefono alterno (opcional)', digits: true, max: 10, contador: true),
      ]);

  Widget _bloqueVerificacion() {
    if (_estaVerificado) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.exito.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: const [
            Icon(Icons.verified, color: AppTheme.exito, size: 20),
            SizedBox(width: 8),
            Text('Correo verificado', style: TextStyle(color: AppTheme.exito, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton.icon(
        onPressed: (!_correoOk || _verificandoCorreo) ? null : _abrirVerificacion,
        icon: _verificandoCorreo
            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.mark_email_read_outlined, size: 18),
        label: Text(_verificandoCorreo ? 'Enviando...' : 'Verificar correo'),
      ),
    );
  }

  Future<void> _abrirVerificacion() async {
    setState(() => _verificandoCorreo = true);
    // 1) Duplicidad (si el chequeo falla por red, no bloqueamos: se revalida al registrar).
    try {
      final dup = await ref.read(registroControllerProvider.notifier)
          .checarDisponibilidad(correo: _correoCompleto);
      if (dup != null) {
        if (mounted) setState(() {
          _errDup['correo'] = dup;
          _verificandoCorreo = false;
        });
        _aviso(dup);
        return;
      }
    } catch (_) {
      // ignorar: la unicidad se vuelve a validar en el registro final
    }
    // 2) Enviar codigo (repo directo: lanza ApiException solo si realmente falla).
    bool enviado = false;
    try {
      await ref.read(onboardingRepositoryProvider).reenviarRegistro(_correoCompleto);
      enviado = true;
    } catch (e) {
      _aviso(e is ApiException ? e.mensaje : 'No se pudo enviar el codigo.');
    }
    if (mounted) setState(() => _verificandoCorreo = false);
    if (!enviado || !mounted) return;
    final ok = await _dialogoCodigo();
    if (ok == true && mounted) {
      setState(() {
        _correoVerificado = true;
        _correoVerif = _correoCompleto;
      });
    }
  }

  Future<bool?> _dialogoCodigo() {
    final codigo = TextEditingController();
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool cargando = false;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: const Text('Verifica tu correo'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Te enviamos un codigo de 6 digitos a $_correoCompleto',
                    style: const TextStyle(fontSize: 13, color: AppTheme.gris)),
                const SizedBox(height: 14),
                TextField(
                  controller: codigo,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 8),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(counterText: '', hintText: '000000', errorText: error),
                  onChanged: (_) => setD(() => error = null),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: cargando
                    ? null
                    : () async {
                        await ref.read(verificacionRegistroControllerProvider.notifier).reenviar(_correoCompleto);
                        _aviso('Te reenviamos el codigo.');
                      },
                child: const Text('Reenviar'),
              ),
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              FilledButton(
                onPressed: (codigo.text.length != 6 || cargando)
                    ? null
                    : () async {
                        setD(() => cargando = true);
                        try {
                          await ref.read(onboardingRepositoryProvider)
                              .verificarRegistro(_correoCompleto, codigo.text);
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } catch (e) {
                          setD(() {
                            cargando = false;
                            error = e is ApiException ? e.mensaje : 'Codigo incorrecto';
                          });
                        }
                      },
                child: cargando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Verificar'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pasoLaboral() => _form(2, [
        _dropdownLista('Ocupacion', _ocupaciones, _ocupacion, (v) => setState(() => _ocupacion = v), req: true),
        _campo(_empresa, 'Empresa (opcional)', max: 60, contador: true),
        _dropdownLista('Ingreso mensual', [..._ingresos.keys, 'No aplica'], _rangoIngreso,
            (v) => setState(() => _rangoIngreso = v), req: true, buscable: false),
      ]);

  Widget _pasoDomicilio(List<String> colonias) => _form(3, [
        _cpField(ref.watch(registroControllerProvider).cpCargando),
        if (_cpManual)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text('Captura manual activada', style: TextStyle(color: AppTheme.advertencia, fontSize: 12)),
          ),
        _campo(_estado, 'Estado', req: true, readOnly: !_cpManual, max: 40, contador: _cpManual),
        _campo(_municipio, 'Municipio', req: true, readOnly: !_cpManual, max: 60, contador: _cpManual),
        if (_cpManual)
          _campo(_coloniaManual, 'Colonia', req: true, max: 60, contador: true)
        else
          _coloniaDropdown(colonias),
        _campo(_calle, 'Calle', req: true, max: 60, contador: true),
        _campo(_numExt, 'Numero exterior', req: true, max: 10, contador: true),
        _campo(_numInt, 'Numero interior (opcional)', max: 10, contador: true),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: DropdownBuscable<String>(
            label: 'Pais',
            valor: _paisIso,
            opciones: (ref.watch(paisesProvider).valueOrNull ?? kPaises)
                .map((p) => OpcionDropdown<String>(p.iso, p.etiqueta))
                .toList(),
            onChanged: (v) => setState(() => _paisIso = v),
            validator: (v) => v == null ? 'Selecciona el pais' : null,
          ),
        ),
        if (!_cpManual)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
              onPressed: () => setState(() => _cpManual = true),
              label: const Text('Ingresar direccion manualmente'),
            ),
          ),
      ]);

  Widget _pasoAcceso() => _form(4, [
        _campo(_password, 'Contrasena', req: true, password: true, max: 64,
            visible: _verPass, onToggleVisible: () => setState(() => _verPass = !_verPass)),
        _campo(_passwordConf, 'Confirmar contrasena', req: true, confirmar: _password, max: 64,
            visible: _verPassConf, onToggleVisible: () => setState(() => _verPassConf = !_verPassConf)),
      ]);

  // ---------- Helpers ----------
  Widget _campo(TextEditingController c, String label,
      {bool req = false, bool email = false, bool digits = false, bool upper = false,
      bool obscure = false, bool readOnly = false, bool password = false, bool curp = false,
      bool rfc = false, bool contador = false, bool nombre = false, bool gmail = false,
      bool visible = false, VoidCallback? onToggleVisible,
      String? dupKey, int? max, TextEditingController? confirmar}) {
    final esPass = password && onToggleVisible != null;
    final field = TextFormField(
      controller: c,
      obscureText: esPass ? !visible : obscure,
      readOnly: readOnly,
      maxLength: contador ? max : null,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      textCapitalization: nombre ? TextCapitalization.words : TextCapitalization.none,
      keyboardType: digits ? TextInputType.phone : (email || gmail ? TextInputType.emailAddress : TextInputType.text),
      inputFormatters: [
        if (digits) FilteringTextInputFormatter.digitsOnly,
        if (nombre) FilteringTextInputFormatter.allow(RegExp(r'[A-Za-zÁÉÍÓÚáéíóúÑñ ]')),
        if (nombre)
          TextInputFormatter.withFunction((o, n) => n.text.isEmpty
              ? n
              : n.copyWith(text: n.text[0].toUpperCase() + n.text.substring(1))),
        if (gmail) FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._%+-]')),
        if (!contador && max != null) LengthLimitingTextInputFormatter(max),
        if (upper) TextInputFormatter.withFunction((o, n) => n.copyWith(text: n.text.toUpperCase())),
      ],
      decoration: InputDecoration(
        labelText: label,
        counterText: contador ? null : '',
        prefixText: gmail ? null : null,
        suffixText: gmail ? '@gmail.com' : null,
        hintText: gmail ? 'tucorreo' : null,
        suffixIcon: esPass
            ? IconButton(
                icon: Icon(visible ? Icons.visibility_off : Icons.visibility),
                onPressed: onToggleVisible,
              )
            : null,
      ),
      onChanged: dupKey != null
          ? (_) {
              setState(() {
                if (_errDup[dupKey] != null) _errDup[dupKey] = null;
              });
            }
          : null,
      validator: (v) {
        final val = (v ?? '').trim();
        if (req && val.isEmpty) return 'Campo obligatorio';
        if (val.isEmpty) return null;
        if (nombre) {
          if (val.contains(' ')) return 'No uses espacios';
          if (!RegExp(r'^[A-Za-zÁÉÍÓÚáéíóúÑñ]{3,}$').hasMatch(val)) {
            return 'Solo letras, minimo 3';
          }
        }
        if (gmail && !RegExp(r'^[a-zA-Z0-9._%+-]{3,}$').hasMatch(val)) return 'Correo invalido (solo la parte antes de @)';
        if (email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val)) return 'Correo invalido';
        if (digits && max != null && val.length != max) return 'Deben ser $max digitos';
        if (curp && !_reCurp.hasMatch(val)) return 'CURP invalida (18 caracteres)';
        if (rfc && !_reRfc.hasMatch(val)) return 'RFC invalido (12-13 caracteres)';
        if (password && !_rePass.hasMatch(val)) return 'Min 8: mayuscula, minuscula, numero y simbolo';
        if (confirmar != null && val != confirmar.text) return 'No coincide';
        if (dupKey != null && _errDup[dupKey] != null) return _errDup[dupKey];
        return null;
      },
    );

    final hijo = dupKey != null
        ? Focus(
            onFocusChange: (tiene) {
              // Al salir del campo consultamos la BD (solo este campo).
              if (!tiene && c.text.trim().isNotEmpty) {
                _checarDup(dupKey, c.text);
              }
            },
            child: field,
          )
        : field;

    return Padding(padding: const EdgeInsets.only(bottom: 12), child: hijo);
  }

  Widget _fecha() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: _pickFecha,
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Fecha de nacimiento'),
            child: Text(_fechaNac == null ? 'Selecciona una fecha' : _fmt(_fechaNac!)),
          ),
        ),
      );

  Widget _dropdown(String label, Map<String, String> ops, String? val, ValueChanged<String?> onCh,
          {bool buscable = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownBuscable<String>(
          label: label,
          valor: val,
          buscable: buscable,
          opciones: ops.entries.map((e) => OpcionDropdown<String>(e.key, e.value)).toList(),
          onChanged: onCh,
          validator: (v) => v == null ? 'Selecciona una opcion' : null,
        ),
      );

  Widget _dropdownLista(String label, List<String> ops, String? val, ValueChanged<String?> onCh,
          {bool req = false, bool buscable = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownBuscable<String>(
          label: label,
          valor: val,
          buscable: buscable,
          opciones: ops.map((e) => OpcionDropdown<String>(e, e)).toList(),
          onChanged: onCh,
          validator: (v) => (req && v == null) ? 'Selecciona una opcion' : null,
        ),
      );

  Widget _coloniaDropdown(List<String> colonias) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownBuscable<String>(
          label: 'Colonia',
          valor: _colonia,
          opciones: colonias.map((c) => OpcionDropdown<String>(c, c)).toList(),
          onChanged: (v) => setState(() => _colonia = v),
          validator: (v) => v == null ? 'Selecciona la colonia' : null,
        ),
      );

  Widget _cpField(bool cargando) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: _cp,
          keyboardType: TextInputType.number,
          maxLength: 5,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(
            labelText: 'Codigo postal',
            counterText: '',
            suffixIcon: cargando
                ? const Padding(padding: EdgeInsets.all(12),
                    child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                : IconButton(icon: const Icon(Icons.search),
                    onPressed: () => ref.read(registroControllerProvider.notifier).consultarCp(_cp.text)),
          ),
          onChanged: (v) {
            if (v.length == 5) ref.read(registroControllerProvider.notifier).consultarCp(v);
          },
          validator: (v) => (v == null || v.length != 5) ? 'CP de 5 digitos' : null,
        ),
      );
}
