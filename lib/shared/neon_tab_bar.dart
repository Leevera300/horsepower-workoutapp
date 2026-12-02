import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom bar: rounded neon top edge and a glowing bar above the selected tab.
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
    return ClipRect(
      clipper: const _TopOverflowClipper(),
      child: Stack(
        children: [
          // Taller than the bar: bottom corners and stroke fall off-screen.
          const Positioned.fill(
            bottom: -30,
            child: NeonFrame(
              radius: 22,
              glowAlpha: 0.2,
              child: SizedBox.expand(),
            ),
          ),
          NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            destinations: destinations,
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, box) {
                final cell = box.maxWidth / destinations.length;
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 200),
                      top: 0,
                      left: cell * selectedIndex + cell * 0.2,
                      width: cell * 0.6,
                      height: 3,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                            boxShadow: neonGlow(AppColors.primary, alpha: 0.7),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TopOverflowClipper extends CustomClipper<Rect> {
  const _TopOverflowClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-60, -60, size.width + 60, size.height);

  @override
  bool shouldReclip(_TopOverflowClipper old) => false;
}
