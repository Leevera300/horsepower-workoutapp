import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class HorsePowerApp extends StatelessWidget {
  const HorsePowerApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Placeholder shell; #3 replaces it with go_router.
    return MaterialApp(
      title: 'HorsePower',
      theme: appTheme,
      home: const Scaffold(body: Center(child: Text('HorsePower'))),
    );
  }
}
