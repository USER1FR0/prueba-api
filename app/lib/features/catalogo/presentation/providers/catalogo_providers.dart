import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/catalogo_repository_impl.dart';
import '../../domain/entities/producto.dart';
import '../../domain/repositories/catalogo_repository.dart';
import '../../domain/usecases/listar_catalogo_usecase.dart';

final catalogoRepositoryProvider = Provider<CatalogoRepository>(
    (ref) => CatalogoRepositoryImpl(ref.read(dioClientProvider)));

final _listarCatalogoProvider =
    Provider((ref) => ListarCatalogoUseCase(ref.read(catalogoRepositoryProvider)));

/// Catalogo cacheado por Riverpod: no repite la llamada si ya lo trajo.
final catalogoProvider =
    FutureProvider<List<Producto>>((ref) => ref.read(_listarCatalogoProvider)());

/// Texto de busqueda local sobre el catalogo ya cargado.
final busquedaCatalogoProvider = StateProvider<String>((_) => '');

/// Filtro por categoria (campo 'servicio'); null = todas.
final categoriaCatalogoProvider = StateProvider<String?>((_) => null);

/// Filtro por tipo: null = todos, 1 = recargas, 2 = servicios.
final tipoCatalogoProvider = StateProvider<int?>((_) => null);

/// Paginacion de visualizacion del catalogo (sobre la lista ya filtrada).
const int perPageCatalogo = 12;

/// Cuantos productos se muestran actualmente (se incrementa con "Ver mas").
final mostradosCatalogoProvider = StateProvider<int>((_) => perPageCatalogo);
