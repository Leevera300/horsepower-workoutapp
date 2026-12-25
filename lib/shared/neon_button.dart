import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

Widget _content(String label, IconData? icon, {String? semanticLabel}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
    Flexible(
      child: Text(
        label,
        semanticsLabel: semanticLabel,
        textAlign: TextAlign.center,
      ),
    ),
  ],
);

final _flat = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppRadius.control),
);

/// Cyan-outlined, glowing primary button (wraps [FilledButton]). Disabled:
/// no glow, dark muted fill, muted text and border.
class NeonButton extends StatelessWidget {
  const NeonButton({required this.label, this.icon, this.onPressed, super.key});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return NeonFrame(
      accent: enabled ? AppColors.primary : AppColors.outline,
      fill: enabled ? AppColors.primaryDim : AppColors.bg,
      radius: AppRadius.control,
      glowAlpha: 0.4,
      glow: enabled,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: AppColors.textMuted.withValues(alpha: 0.5),
          shape: _flat,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        child: _content(label, icon),
      ),
    );
  }
}

/// Secondary outlined button (wraps [OutlinedButton]): thin, no glow.
class NeonOutlinedButton extends StatelessWidget {
  const NeonOutlinedButton({
    required this.label,
    this.semanticLabel,
    this.icon,
    this.onPressed,
    super.key,
  });

  final String label;

  /// Read aloud instead of [label], when that alone does not say enough.
  final String? semanticLabel;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return NeonFrame(
      accent: enabled
          ? AppColors.primary.withValues(alpha: 0.55)
          : AppColors.outline,
      fill: enabled ? AppColors.panel : AppColors.bg,
      radius: AppRadius.control,
      strokeWidth: 1,
      glow: false,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 44),
          foregroundColor: AppColors.text,
          disabledForegroundColor: AppColors.textMuted.withValues(alpha: 0.5),
          side: BorderSide.none,
          shape: _flat,
        ),
        child: _content(label, icon, semanticLabel: semanticLabel),
      ),
    );
  }
}
