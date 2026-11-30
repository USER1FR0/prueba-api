import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Opcion de un [DropdownBuscable].
class OpcionDropdown<T> {
  final T? valor;
  final String etiqueta;
  const OpcionDropdown(this.valor, this.etiqueta);
}

/// Dropdown buscable que abre una hoja inferior (bottom sheet) con buscador y
/// lista desplazable. No se recorta nunca (a diferencia de un overlay anclado).
class DropdownBuscable<T> extends StatelessWidget {
  final String label;
  final T? valor;
  final List<OpcionDropdown<T>> opciones;
  final ValueChanged<T?> onChanged;
  final bool buscable;
  final String? Function(T?)? validator;

  const DropdownBuscable({
    super.key,
    required this.label,
    required this.valor,
    required this.opciones,
    required this.onChanged,
    this.buscable = true,
    this.validator,
  });

  String get _texto {
    final sel = opciones.where((o) => o.valor == valor);
    return sel.isNotEmpty ? sel.first.etiqueta : '';
  }

  Future<void> _abrir(BuildContext context, FormFieldState<T> field) async {
    final sel = await showModalBottomSheet<OpcionDropdown<T>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _HojaBusqueda<T>(label: label, opciones: opciones, valor: valor, buscable: buscable),
    );
    if (sel != null) {
      onChanged(sel.valor);
      field.didChange(sel.valor);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormField<T>(
      initialValue: valor,
      validator: (_) => validator?.call(valor),
      builder: (field) {
        return InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: () => _abrir(context, field),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.keyboard_arrow_down),
            ),
            child: Text(
              _texto.isEmpty ? 'Selecciona' : _texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: _texto.isEmpty ? AppTheme.gris : null),
            ),
          ),
        );
      },
    );
  }
}

class _HojaBusqueda<T> extends StatefulWidget {
  final String label;
  final List<OpcionDropdown<T>> opciones;
  final T? valor;
  final bool buscable;
  const _HojaBusqueda({required this.label, required this.opciones, required this.valor, required this.buscable});

  @override
  State<_HojaBusqueda<T>> createState() => _HojaBusquedaState<T>();
}

class _HojaBusquedaState<T> extends State<_HojaBusqueda<T>> {
  final _buscar = TextEditingController();

  @override
  void dispose() {
    _buscar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _buscar.text.toLowerCase();
    final filtradas = widget.opciones
        .where((o) => q.isEmpty || o.etiqueta.toLowerCase().contains(q))
        .toList();
    final alto = MediaQuery.of(context).size.height * 0.75;
    final tecladoInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: tecladoInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: alto),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              height: 4,
              width: 40,
              decoration: BoxDecoration(
                color: AppTheme.gris.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.label,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
            ),
            if (widget.buscable)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  controller: _buscar,
                  autofocus: true,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar...',
                    isDense: true,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            Flexible(
              child: filtradas.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Sin resultados', style: TextStyle(color: AppTheme.gris)))
                  : ListView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: filtradas.length,
                      itemBuilder: (_, i) {
                        final o = filtradas[i];
                        final sel = o.valor == widget.valor;
                        return ListTile(
                          title: Text(o.etiqueta),
                          trailing: sel ? const Icon(Icons.check, color: AppTheme.azul) : null,
                          selected: sel,
                          onTap: () => Navigator.pop(context, o),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
