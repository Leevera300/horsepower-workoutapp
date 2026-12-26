import 'package:horsepower/app/theme.dart';
import 'package:horsepower/shared/neon_frame.dart';
import 'package:material_ui/material_ui.dart';

/// Glowing outlined panel with an optional icon + title header.
class PanelCard extends StatelessWidget {
  const PanelCard({
    required this.child,
    this.icon,
    this.title,
    this.accent,
    this.titleSuffix,
    this.trailing,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.expand = false,
    super.key,
  });

  final Widget child;
  final IconData? icon;
  final String? title;
  final Color? accent;

  /// Small muted text after the title, in the same line.
  final String? titleSuffix;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  /// Fill the remaining height; only valid with bounded height, e.g. in an
  /// IntrinsicHeight row.
  final bool expand;

  Widget _fit(Widget w) => titleSuffix == null
      ? FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: w,
        )
      : w;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return NeonFrame(
      accent: accent,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: accent ?? AppColors.primary, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Expanded(
                    child: _fit(
                      Text.rich(
                        TextSpan(
                          text: title,
                          children: [
                            if (titleSuffix != null)
                              TextSpan(
                                text: '  $titleSuffix',
                                style: t.labelSmall?.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                          ],
                        ),
                        style: t.titleMedium?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: titleSuffix == null ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (expand) Expanded(child: child) else child,
          ],
        ),
      ),
    );
  }
}
