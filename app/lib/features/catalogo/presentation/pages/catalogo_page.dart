import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/dropdown_buscable.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../../../../core/widgets/tarjeta_producto.dart';
import '../../domain/entities/producto.dart';
import '../providers/catalogo_providers.dart';

class CatalogoPage extends ConsumerWidget {
  const CatalogoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(catalogoProvider);
    final filtroTexto = ref.watch(busquedaCatalogoProvider).toLowerCase();
    final categoria = ref.watch(categoriaCatalogoProvider);
    final tipo = ref.watch(tipoCatalogoProvider);
    final mostrados = ref.watch(mostradosCatalogoProvider);

    void resetPagina(_, __) =>
        ref.read(mostradosCatalogoProvider.notifier).state = perPageCatalogo;
    ref.listen(busquedaCatalogoProvider, resetPagina);
    ref.listen(categoriaCatalogoProvider, resetPagina);
    ref.listen(tipoCatalogoProvider, resetPagina);

    final hayFiltros = filtroTexto.isNotEmpty || categoria != null || tipo != null;
    void limpiar() {
      ref.read(busquedaCatalogoProvider.notifier).state = '';
      ref.read(categoriaCatalogoProvider.notifier).state = null;
      ref.read(tipoCatalogoProvider.notifier).state = null;
    }

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(catalogoProvider),
      child: async.when(
        loading: () => EstadoVista.cargando(),
        error: (e, _) => EstadoVista.error(e.toString(), onReintentar: () => ref.invalidate(catalogoProvider)),
        data: (productos) {
          final categorias = productos
              .map((p) => p.servicio)
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

          final lista = productos.where((p) {
            final coincideTexto = filtroTexto.isEmpty ||
                p.nombre.toLowerCase().contains(filtroTexto) ||
                p.servicio.toLowerCase().contains(filtroTexto);
            final coincideCat = categoria == null || p.servicio == categoria;
            final coincideTipo = tipo == null || p.tipoFront == tipo;
            return coincideTexto && coincideCat && coincideTipo;
          }).toList()
            ..sort((a, b) {
              final c = a.servicio.toLowerCase().compareTo(b.servicio.toLowerCase());
              return c != 0 ? c : a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase());
            });

          final visibles = lista.take(mostrados).toList();
          final restantes = lista.length - visibles.length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: _BuscadorCatalogo(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownBuscable<int>(
                        label: 'Tipo',
                        valor: tipo,
                        buscable: false,
                        opciones: const [
                          OpcionDropdown(null, 'Todos'),
                          OpcionDropdown(1, 'Recargas'),
                          OpcionDropdown(2, 'Servicios'),
                        ],
                        onChanged: (v) => ref.read(tipoCatalogoProvider.notifier).state = v,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownBuscable<String>(
                        label: 'Categoria',
                        valor: categoria,
                        opciones: [
                          const OpcionDropdown(null, 'Todas'),
                          ...categorias.map((c) => OpcionDropdown(c, c)),
                        ],
                        onChanged: (v) => ref.read(categoriaCatalogoProvider.notifier).state = v,
                      ),
                    ),
                  ],
                ),
              ),
              if (hayFiltros)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: limpiar,
                      icon: const Icon(Icons.filter_alt_off, size: 18),
                      label: const Text('Limpiar filtros'),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              Expanded(
                child: lista.isEmpty
                    ? EstadoVista.vacio('Sin resultados')
                    : Column(
                        children: [
                          Expanded(
                            child: LayoutBuilder(builder: (context, c) {
                              final cols = (c.maxWidth ~/ 220).clamp(1, 4);
                              return GridView.builder(
                                padding: const EdgeInsets.all(12),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisExtent: 214,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: visibles.length,
                                itemBuilder: (_, i) => TarjetaProducto(
                                  producto: visibles[i],
                                  onTap: () => context.push('/producto', extra: visibles[i]),
                                ),
                              );
                            }),
                          ),
                          _PiePaginado(
                            visibles: visibles.length,
                            total: lista.length,
                            restantes: restantes,
                            onVerMas: () => ref.read(mostradosCatalogoProvider.notifier).state =
                                mostrados + perPageCatalogo,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PiePaginado extends StatelessWidget {
  final int visibles;
  final int total;
  final int restantes;
  final VoidCallback onVerMas;
  const _PiePaginado(
      {required this.visibles, required this.total, required this.restantes, required this.onVerMas});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Column(
        children: [
          if (restantes > 0)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.expand_more),
                onPressed: onVerMas,
                label: Text('Ver mas ($restantes restantes)'),
              ),
            ),
          const SizedBox(height: 6),
          Text('Mostrando $visibles de $total',
              style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Buscador con controlador propio; se limpia cuando el filtro se resetea afuera.
class _BuscadorCatalogo extends ConsumerStatefulWidget {
  const _BuscadorCatalogo();
  @override
  ConsumerState<_BuscadorCatalogo> createState() => _BuscadorCatalogoState();
}

class _BuscadorCatalogoState extends ConsumerState<_BuscadorCatalogo> {
  final _ctrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ctrl.text = ref.read(busquedaCatalogoProvider);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Si el filtro se limpia afuera, reflejarlo en el campo.
    ref.listen(busquedaCatalogoProvider, (_, next) {
      if (next != _ctrl.text) {
        _ctrl.text = next;
        _ctrl.selection = TextSelection.collapsed(offset: next.length);
      }
    });
    final tiene = ref.watch(busquedaCatalogoProvider).isNotEmpty;
    return TextField(
      controller: _ctrl,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search),
        hintText: 'Buscar producto o servicio',
        isDense: true,
        suffixIcon: tiene
            ? IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => ref.read(busquedaCatalogoProvider.notifier).state = '',
              )
            : null,
      ),
      onChanged: (v) => ref.read(busquedaCatalogoProvider.notifier).state = v,
    );
  }
}
