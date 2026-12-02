import 'package:horsepower/app/theme.dart';
import 'package:material_ui/material_ui.dart';

Widget _content(String label, IconData? icon) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
    Flexible(child: Text(label, textAlign: TextAlign.center)),
  ],
);

/// Cyan-outlined, glowing primary button (wraps [FilledButton]).
class NeonButton extends StatelessWidget {
  const NeonButton({required this.label, this.icon, this.onPressed, super.key});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(AppRadius.control);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: enabled ? neonGlow(AppColors.primary) : null,
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primaryDim,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.panel,
          disabledForegroundColor: AppColors.textMuted,
          side: BorderSide(
            color: enabled ? AppColors.primary : AppColors.outline,
            width: 1.5,
          ),
        ),
        child: _content(label, icon),
      ),
    );
  }
}

/// Secondary outlined button (wraps [OutlinedButton]).
class NeonOutlinedButton extends StatelessWidget {
  const NeonOutlinedButton({
    required this.label,
    this.icon,
    this.onPressed,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.text,
      disabledForegroundColor: AppColors.textMuted,
    ),
    child: _content(label, icon),
  );
}
