import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import 'paises.dart';

/// Catalogo de paises desde el backend (restcountries, cacheado).
/// Si falla, usa el catalogo estatico de respaldo [kPaises].
final paisesProvider = FutureProvider<List<Pais>>((ref) async {
  try {
    final datos = await ref.read(dioClientProvider).get('/paises');
    final lista = (datos as List)
        .map((e) => Pais((e['iso'] as String), (e['nombre'] as String)))
        .toList();
    return lista.isEmpty ? kPaises : lista;
  } catch (_) {
    return kPaises;
  }
});

const List<String> kNacionalidades = [
  'Mexicano', 'Argentino', 'Colombiano', 'Chileno', 'Peruano',
  'Estadounidense', 'Espanol', 'Brasileno', 'Canadiense', 'Venezolano'
];

/// Catalogo de nacionalidades (restcountries). Respaldo: lista estatica.
final nacionalidadesProvider = FutureProvider<List<String>>((ref) async {
  try {
    final datos = await ref.read(dioClientProvider).get('/nacionalidades');
    final lista = (datos as List).map((e) => e.toString()).toList();
    return lista.isEmpty ? kNacionalidades : lista;
  } catch (_) {
    return kNacionalidades;
  }
});
