import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/inactividad_wrapper.dart';

void main() {
  runApp(const ProviderScope(child: GestoPagoApp()));
}

class GestoPagoApp extends ConsumerWidget {
  const GestoPagoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'GestoPago',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: router,
      builder: (context, child) =>
          InactividadWrapper(child: child ?? const SizedBox.shrink()),
    );
  }
}
