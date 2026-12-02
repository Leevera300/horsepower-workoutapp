import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:horsepower/app/router.dart';
import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class HorsePowerApp extends ConsumerWidget {
  const HorsePowerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'HorsePower',
      theme: appTheme,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
