import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

class NeonTabBar extends StatelessWidget {
  const NeonTabBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: neonGlow(AppColors.primary, alpha: 0.12),
      ),
      // Border in the foreground so NavigationBar's fill does not cover it.
      foregroundDecoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        destinations: destinations,
      ),
    );
  }
}
