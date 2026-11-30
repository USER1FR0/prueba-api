import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/providers/auth_providers.dart';
import '../data/perfil_repository_impl.dart';
import '../domain/entities/perfil_cliente.dart';
import '../domain/repositories/perfil_repository.dart';

final perfilRepositoryProvider = Provider<PerfilRepository>(
    (ref) => PerfilRepositoryImpl(ref.read(dioClientProvider)));

final miPerfilProvider =
    FutureProvider.autoDispose<PerfilCliente>((ref) => ref.read(perfilRepositoryProvider).miPerfil());
