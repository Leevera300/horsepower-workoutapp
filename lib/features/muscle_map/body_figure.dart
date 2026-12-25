import 'package:horsepower/app/theme.dart';
import 'package:horsepower/domain/enums.dart';
import 'package:horsepower/domain/muscle_sets.dart';
import 'package:horsepower/shared/asset_slot.dart';
import 'package:material_ui/material_ui.dart';

enum BodySide {
  front(AssetSlotName.muscleFront, [
    MuscleGroup.chest,
    MuscleGroup.shoulders,
    MuscleGroup.biceps,
    MuscleGroup.core,
    MuscleGroup.quads,
    MuscleGroup.calves,
  ]),
  back(AssetSlotName.muscleBack, [
    MuscleGroup.back,
    MuscleGroup.shoulders,
    MuscleGroup.triceps,
    MuscleGroup.core,
    MuscleGroup.glutes,
    MuscleGroup.hamstrings,
    MuscleGroup.calves,
  ]);

  BodySide(this.slot, this.muscles);

  final AssetSlotName slot;

  /// Groups seen from this side. [MuscleGroup.cardio] has no place on a body.
  final List<MuscleGroup> muscles;

  /// Greyscale layer of one muscle, the same pixel size as the figure.
  String maskPath(MuscleGroup m) =>
      'assets/images/muscles/${name}_${m.name}.png';
}

/// The legend colour of a group: main sets first, then assisted ones.
Color muscleColor(SetCount? count) => switch (count) {
  (primary: > 0, assisted: _) => AppColors.musclePrimary,
  (primary: _, assisted: > 0) => AppColors.muscleSecondary,
  _ => AppColors.muscleUntrained,
};

/// The body from one side, with every trained group in its legend colour.
/// Untrained groups keep the figure's own slate colour.
class BodyFigure extends StatelessWidget {
  const BodyFigure({required this.side, required this.counts, super.key});

  final BodySide side;
  final Map<MuscleGroup, SetCount> counts;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Stack(
        children: [
          AssetSlot(side.slot),
          for (final m in side.muscles)
            if (muscleColor(counts[m]) case final color
                when color != AppColors.muscleUntrained)
              Positioned.fill(
                child: Image.asset(
                  side.maskPath(m),
                  key: ValueKey((side, m)),
                  fit: side.slot.fit,
                  color: color,
                  colorBlendMode: BlendMode.modulate,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
        ],
      ),
    );
  }
}
