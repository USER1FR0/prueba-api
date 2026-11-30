import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/dropdown_buscable.dart';
import '../../../../core/widgets/estado_vista.dart';
import '../../../../core/widgets/tarjeta_producto.dart';
import '../../../catalogo/presentation/providers/catalogo_providers.dart';
import '../providers/admin_providers.dart';

/// Catalogo para el ejecutivo: SOLO lectura (sincroniza, filtra y ve imagenes).
class AdminCatalogoPage extends ConsumerStatefulWidget {
  const AdminCatalogoPage({super.key});
  @override
  ConsumerState<AdminCatalogoPage> createState() => _AdminCatalogoPageState();
}

class _AdminCatalogoPageState extends ConsumerState<AdminCatalogoPage> {
  bool _sincronizando = false;

  Future<void> _sincronizar() async {
    setState(() => _sincronizando = true);
    try {
      final total = await ref.read(adminRepositoryProvider).sincronizarCatalogo();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Catalogo sincronizado: $total productos')));
        ref.invalidate(catalogoProvider);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalogo'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar',
            onPressed: _sincronizando ? null : _sincronizar,
            icon: _sincronizando
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.cloud_download),
          ),
        ],
      ),
      body: async.when(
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
            final t = filtroTexto.isEmpty ||
                p.nombre.toLowerCase().contains(filtroTexto) ||
                p.servicio.toLowerCase().contains(filtroTexto);
            final cat = categoria == null || p.servicio == categoria;
            final tip = tipo == null || p.tipoFront == tipo;
            return t && cat && tip;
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
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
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
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        ref.read(busquedaCatalogoProvider.notifier).state = '';
                        ref.read(categoriaCatalogoProvider.notifier).state = null;
                        ref.read(tipoCatalogoProvider.notifier).state = null;
                      },
                      icon: const Icon(Icons.filter_alt_off, size: 18),
                      label: const Text('Limpiar filtros'),
                    ),
                  ),
                ),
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
                                itemBuilder: (_, i) => TarjetaProducto(producto: visibles[i]),
                              );
                            }),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                            child: Column(
                              children: [
                                if (restantes > 0)
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      icon: const Icon(Icons.expand_more),
                                      onPressed: () => ref
                                          .read(mostradosCatalogoProvider.notifier)
                                          .state = mostrados + perPageCatalogo,
                                      label: Text('Ver mas ($restantes restantes)'),
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text('Mostrando ${visibles.length} de ${lista.length}',
                                    style: const TextStyle(color: AppTheme.gris, fontSize: 12)),
                              ],
                            ),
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
