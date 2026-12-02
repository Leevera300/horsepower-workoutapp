import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({
    required this.title,
    this.links = const [],
    this.onDone,
    super.key,
  });

  final String title;
  final List<(String label, String location)> links;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final (label, location) in links)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton(
                onPressed: () => context.push(location),
                child: Text(label),
              ),
            ),
          if (onDone != null)
            FilledButton(onPressed: onDone, child: const Text('Finish')),
        ],
      ),
    );
  }
}
