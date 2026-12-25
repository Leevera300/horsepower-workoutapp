import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Named slots for raster artwork that is not drawn in code. Drop a PNG at
/// [path] and it replaces the placeholder; no code change needed.
enum AssetSlotName {
  logo(40, 40), // horse mark, 120x120 px @3x
  character(112, 170), // pixel-art character, 336x510 px @3x
  heroBackground(140, 210), // gym scene behind the character, 420x630 px @3x
  dumbbell(52, 52), // recent workout thumbnail, 156x156 px @3x
  focusIllustration(110, 72), // glowing dumbbell + body figure, 330x216 px @3x
  muscleFront(150, 300), // body figure from the front, 450x900 px @3x
  muscleBack(150, 300); // body figure from behind, 450x900 px @3x

  AssetSlotName(this.width, this.height);

  /// Intended logical size; the pixel size at @3x is three times this.
  final double width;
  final double height;

  String get path => switch (this) {
    logo => 'assets/images/logo.png',
    character => 'assets/images/character.png',
    heroBackground => 'assets/images/hero_background.png',
    dumbbell => 'assets/images/dumbbell.png',
    focusIllustration => 'assets/images/focus_illustration.png',
    muscleFront => 'assets/images/muscle_front.png',
    muscleBack => 'assets/images/muscle_back.png',
  };

  /// The gym scene fills its slot (cropped); the others keep their shape.
  BoxFit get fit => this == heroBackground ? BoxFit.cover : BoxFit.contain;

  IconData get icon => switch (this) {
    logo => Icons.pets,
    character => Icons.person_outline,
    heroBackground => Icons.landscape_outlined,
    dumbbell => Icons.fitness_center,
    focusIllustration => Icons.accessibility_new,
    muscleFront => Icons.accessibility,
    muscleBack => Icons.man,
  };
}

/// Shows the slot's image, or a neutral outlined placeholder of the same size
/// when the file is missing. Never draws fake artwork.
class AssetSlot extends StatelessWidget {
  const AssetSlot(this.slot, {this.width, this.height, super.key});

  final AssetSlotName slot;

  /// Override the slot's default size. A lone width keeps the slot's aspect.
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final w = width ?? slot.width;
    final h =
        height ?? (width == null ? slot.height : w * slot.height / slot.width);
    return ExcludeSemantics(
      child: SizedBox(
        width: w,
        height: h,
        child: Image.asset(
          slot.path,
          width: w,
          height: h,
          fit: slot.fit,
          errorBuilder: (_, _, _) => DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.outline),
            ),
            child: Center(
              child: Icon(
                slot.icon,
                color: AppColors.outline,
                size: (w < h ? w : h) * 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
