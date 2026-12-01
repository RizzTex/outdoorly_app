import 'package:flutter/material.dart';

import '../../app/config/app_colors.dart';
import 'neumorphic_card.dart';

/// Primary CTA — emerald gradient with soft drop shadow.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.width,
    this.height = 48,
    this.radius = 16,
    this.disabled = false,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double? width;
  final double height;
  final double radius;
  final bool disabled;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bool effectiveDisabled = disabled || onPressed == null || isLoading;

    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: effectiveDisabled
              ? LinearGradient(
                  colors: <Color>[
                    AppColors.primaryTeal.withValues(alpha: 0.45),
                    AppColors.tealLight.withValues(alpha: 0.45),
                  ],
                )
              : AppColors.emeraldGradient,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: effectiveDisabled
              ? null
              : <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primaryTeal.withValues(alpha: 0.5),
                    offset: const Offset(0, 10),
                    blurRadius: 18,
                    spreadRadius: -6,
                  ),
                ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: effectiveDisabled ? null : onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        if (icon != null) ...<Widget>[
                          Icon(icon, size: 18, color: Colors.white),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact primary button for catalog grid cards.
class PrimaryButtonSmall extends StatelessWidget {
  const PrimaryButtonSmall({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.disabled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = disabled || onPressed == null;

    return SizedBox(
      height: 34,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isDisabled
              ? LinearGradient(
                  colors: <Color>[
                    AppColors.primaryTeal.withValues(alpha: 0.4),
                    AppColors.tealLight.withValues(alpha: 0.4),
                  ],
                )
              : AppColors.emeraldGradient,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: isDisabled ? null : onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 13, color: Colors.white),
                    const SizedBox(width: 5),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Secondary (flat neumorphic) button — used for "Batal".
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 48,
    this.radius = 16,
    this.disabled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double radius;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = disabled || onPressed == null;

    return SizedBox(
      height: height,
      child: NeumorphicSmall(
        radius: radius,
        padding: EdgeInsets.zero,
        onTap: isDisabled ? null : onPressed,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 18, color: AppColors.mute),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDisabled ? AppColors.mute : AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Circular icon button (header actions, stepper +/-).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 40,
    this.iconSize = 18,
    this.color = Colors.transparent,
    this.iconColor = AppColors.ink,
    this.disabled = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color color;
  final Color iconColor;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = disabled || onPressed == null;

    return SizedBox(
      width: size,
      height: size,
      child: NeumorphicSmall(
        radius: size / 2,
        padding: EdgeInsets.zero,
        color: color,
        onTap: isDisabled ? null : onPressed,
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: isDisabled ? AppColors.mute : iconColor,
          ),
        ),
      ),
    );
  }
}