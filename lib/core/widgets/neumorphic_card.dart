import 'package:flutter/material.dart';

import '../../app/config/app_colors.dart';
import '../../app/config/app_theme.dart';

/// Neumorphic card with dual outer shadows (`Offset(6,6)` + `Offset(-6,-6)`).
class NeumorphicCard extends StatelessWidget {
  const NeumorphicCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = AppTheme.cardRadius,
    this.color = AppColors.surface,
    this.onTap,
    this.border,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final VoidCallback? onTap;
  final Border? border;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      padding: padding,
      decoration: AppTheme.neumorphicDecoration(radius: radius, color: color).copyWith(
        border: border,
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Small neumorphic surface (buttons, chips, badges).
class NeumorphicSmall extends StatelessWidget {
  const NeumorphicSmall({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.radius = AppTheme.controlRadius,
    this.color = AppColors.surface,
    this.shadows = AppTheme.smallShadow,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;
  final List<BoxShadow> shadows;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: shadows,
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}

/// Pressed/inset surface (simulated inset shadow via gradient + highlight border).
class NeumorphicInset extends StatelessWidget {
  const NeumorphicInset({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.radius = AppTheme.controlRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: AppTheme.insetDecoration(radius: radius),
      child: child,
    );
  }
}

/// Round icon badge (38×38) with inset shadow, used in metric tiles.
class NeumorphicIconBadge extends StatelessWidget {
  const NeumorphicIconBadge({
    super.key,
    required this.icon,
    this.size = 38,
    this.iconSize = 20,
    this.color = AppColors.background,
    this.iconColor = AppColors.primaryTeal,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final Color color;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.neumorphShadow.withValues(alpha: 0.35),
            offset: const Offset(3, 3),
            blurRadius: 7,
          ),
          BoxShadow(
            color: AppColors.neumorphHighlight.withValues(alpha: 0.95),
            offset: const Offset(-3, -3),
            blurRadius: 7,
          ),
        ],
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

/// Soft progress bar (height 10, radius 9) with inner shadow track.
class NeumorphicProgressBar extends StatelessWidget {
  const NeumorphicProgressBar({
    super.key,
    required this.progress, // 0.0 - 1.0
    this.height = 10,
    this.radius = 9,
    this.trackColor = AppColors.background,
    this.progressColor = AppColors.accentAmber,
  });

  final double progress;
  final double height;
  final double radius;
  final Color trackColor;
  final Color progressColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.neumorphShadow.withValues(alpha: 0.35),
            offset: const Offset(2, 2),
            blurRadius: 4,
          ),
          BoxShadow(
            color: AppColors.neumorphHighlight.withValues(alpha: 0.95),
            offset: const Offset(-2, -2),
            blurRadius: 4,
          ),
        ],
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: progress.clamp(0.0, 1.0),
        child: Container(
          decoration: BoxDecoration(
            color: progressColor,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}

/// Rounded status badge (chip).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.bgColor,
    required this.textColor,
    this.fontSize = 11.5,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final Color bgColor;
  final Color textColor;
  final double fontSize;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: textColor,
        ),
      ),
    );
  }
}

/// Neumorphic ON/OFF switch (blueprint `.sw`), value-driven.
class NeuSwitch extends StatelessWidget {
  const NeuSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = AppColors.primaryTeal,
    this.disabled = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 46,
        height: 26,
        decoration: BoxDecoration(
          color: value ? activeColor : AppColors.background,
          borderRadius: BorderRadius.circular(99),
          boxShadow: value
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: AppColors.neumorphShadow.withValues(alpha: 0.25),
                    offset: const Offset(2, 2),
                    blurRadius: 4,
                  ),
                ],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: value
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          offset: const Offset(0, 2),
                          blurRadius: 3,
                        ),
                      ]
                    : AppTheme.smallShadow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}