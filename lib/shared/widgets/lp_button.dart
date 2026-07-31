// lib/shared/widgets/lp_button.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

enum LPButtonStyle { primary, secondary, outlined, ghost, danger }
enum LPButtonSize { small, medium, large }

class LPButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final LPButtonStyle style;
  final LPButtonSize size;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final Widget? child;
  final bool isLoading;
  final bool fullWidth;
  final Gradient? gradient;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? borderRadius;

  const LPButton({
    super.key,
    required this.label,
    this.onPressed,
    this.style = LPButtonStyle.primary,
    this.size = LPButtonSize.medium,
    this.prefixIcon,
    this.suffixIcon,
    this.child,
    this.isLoading = false,
    this.fullWidth = true,
    this.gradient,
    this.backgroundColor,
    this.foregroundColor,
    this.borderRadius,
  });

  const LPButton.small({
    super.key,
    required this.label,
    this.onPressed,
    this.style = LPButtonStyle.primary,
    this.prefixIcon,
    this.suffixIcon,
    this.child,
    this.isLoading = false,
    this.fullWidth = false,
    this.gradient,
    this.backgroundColor,
    this.foregroundColor,
    this.borderRadius,
  }) : size = LPButtonSize.small;

  @override
  State<LPButton> createState() => _LPButtonState();
}

class _LPButtonState extends State<LPButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final height = switch (widget.size) {
      LPButtonSize.small => 36.0,
      LPButtonSize.medium => 52.0,
      LPButtonSize.large => 60.0,
    };

    final fontSize = switch (widget.size) {
      LPButtonSize.small => 13.0,
      LPButtonSize.medium => 15.0,
      LPButtonSize.large => 17.0,
    };

    final hPadding = switch (widget.size) {
      LPButtonSize.small => 16.0,
      LPButtonSize.medium => 24.0,
      LPButtonSize.large => 32.0,
    };

    final radius = widget.borderRadius ?? 12.0;

    Widget buttonChild = Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.isLoading)
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: _getForegroundColor(isDark),
            ),
          )
        else ...[
          if (widget.prefixIcon != null) ...[
            Icon(widget.prefixIcon, size: fontSize + 4, color: _getForegroundColor(isDark)),
            const SizedBox(width: 8),
          ],
          widget.child ??
              Flexible(
                child: Text(
                  widget.label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.buttonText.copyWith(
                    fontSize: fontSize,
                    color: _getForegroundColor(isDark),
                  ),
                ),
              ),
          if (widget.suffixIcon != null) ...[
            const SizedBox(width: 8),
            Icon(widget.suffixIcon, size: fontSize + 4, color: _getForegroundColor(isDark)),
          ],
        ],
      ],
    );

    if (widget.gradient != null || widget.style == LPButtonStyle.primary) {
      return GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.isLoading ? null : widget.onPressed,
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 100),
          child: Container(
            height: height,
            width: widget.fullWidth ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: hPadding),
            decoration: BoxDecoration(
              gradient: widget.gradient ??
                  (widget.style == LPButtonStyle.danger
                      ? null
                      : AppColors.primaryGradient),
              color: widget.style == LPButtonStyle.danger
                  ? AppColors.error
                  : widget.backgroundColor,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: buttonChild,
          ),
        ),
      ).animate().fadeIn(duration: 200.ms);
    }

    // Outlined / Ghost
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedScale(
        scale: _isPressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: height,
          width: widget.fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: hPadding),
          decoration: BoxDecoration(
            color: _isPressed
                ? _getBackgroundColor(isDark).withValues(alpha: 0.08)
                : _getBackgroundColor(isDark),
            borderRadius: BorderRadius.circular(radius),
            border: widget.style == LPButtonStyle.outlined
                ? Border.all(
                    color: widget.style == LPButtonStyle.outlined
                        ? AppColors.primary
                        : Colors.transparent,
                    width: 1.5,
                  )
                : null,
          ),
          child: buttonChild,
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }

  Color _getForegroundColor(bool isDark) {
    if (widget.foregroundColor != null) return widget.foregroundColor!;
    switch (widget.style) {
      case LPButtonStyle.primary:
        return Colors.white;
      case LPButtonStyle.secondary:
        return Colors.white;
      case LPButtonStyle.outlined:
        return AppColors.primary;
      case LPButtonStyle.ghost:
        return isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;
      case LPButtonStyle.danger:
        return Colors.white;
    }
  }

  Color _getBackgroundColor(bool isDark) {
    if (widget.backgroundColor != null) return widget.backgroundColor!;
    switch (widget.style) {
      case LPButtonStyle.primary:
        return AppColors.primary;
      case LPButtonStyle.secondary:
        return AppColors.secondary;
      case LPButtonStyle.outlined:
        return Colors.transparent;
      case LPButtonStyle.ghost:
        return Colors.transparent;
      case LPButtonStyle.danger:
        return AppColors.error;
    }
  }
}
