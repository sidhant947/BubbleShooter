import 'package:material_ui/material_ui.dart';
import 'package:bubbleshooter/ui/core/services/haptic_service.dart';

class TangibleButton extends StatefulWidget {
  const TangibleButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.isSecondary = false,
    this.height = 48,
    this.primaryColor,
    this.secondaryColor,
    this.borderColor,
    this.textColor,
  });

  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isSecondary;
  final double height;
  final Color? primaryColor;
  final Color? secondaryColor;
  final Color? borderColor;
  final Color? textColor;

  @override
  State<TangibleButton> createState() => _TangibleButtonState();
}

class _TangibleButtonState extends State<TangibleButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isInteractive = widget.onPressed != null;
    final isPressedNow = _isPressed && isInteractive;

    final Color bg = widget.isSecondary
        ? (widget.secondaryColor ?? scheme.secondaryContainer)
        : (widget.primaryColor ?? scheme.primary);
    final Color fg = widget.textColor ??
        (widget.isSecondary ? scheme.onSecondaryContainer : scheme.onPrimary);
    final Color stroke = widget.borderColor ??
        (widget.isSecondary ? scheme.outlineVariant : Colors.transparent);

    final double radius = isPressedNow ? 18 : widget.height / 2;

    return GestureDetector(
      onTapDown: (_) {
        if (isInteractive) {
          setState(() => _isPressed = true);
          HapticService.lightImpact();
        }
      },
      onTapUp: (_) {
        if (isInteractive) {
          setState(() => _isPressed = false);
          widget.onPressed?.call();
        }
      },
      onTapCancel: () {
        if (isInteractive) setState(() => _isPressed = false);
      },
      child: AnimatedScale(
        scale: isPressedNow ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: isInteractive ? 1.0 : 0.45,
          duration: const Duration(milliseconds: 150),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            height: widget.height,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: stroke,
                width: widget.isSecondary ? 1.2 : 0,
              ),
              boxShadow: widget.isSecondary
                  ? null
                  : [
                      BoxShadow(
                        color: bg.withValues(alpha: isPressedNow ? 0.2 : 0.35),
                        blurRadius: isPressedNow ? 8 : 18,
                        offset: Offset(0, isPressedNow ? 2 : 6),
                      ),
                    ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 18, color: fg),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    widget.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ExpressiveIconButton extends StatefulWidget {
  const ExpressiveIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.iconSize = 18,
    this.size = 42,
    this.enabled = true,
    this.backgroundColor,
    this.iconColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double iconSize;
  final double size;
  final bool enabled;
  final Color? backgroundColor;
  final Color? iconColor;
  final String? tooltip;

  @override
  State<ExpressiveIconButton> createState() => _ExpressiveIconButtonState();
}

class _ExpressiveIconButtonState extends State<ExpressiveIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPressedNow = _isPressed && widget.enabled;

    final button = GestureDetector(
      onTapDown: (_) {
        if (widget.enabled) {
          setState(() => _isPressed = true);
          HapticService.lightImpact();
        }
      },
      onTapUp: (_) {
        if (widget.enabled) {
          setState(() => _isPressed = false);
          widget.onTap();
        }
      },
      onTapCancel: () {
        if (widget.enabled) setState(() => _isPressed = false);
      },
      child: AnimatedScale(
        scale: isPressedNow ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 130),
        curve: Curves.easeOutBack,
        child: AnimatedOpacity(
          opacity: widget.enabled ? 1.0 : 0.4,
          duration: const Duration(milliseconds: 150),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.backgroundColor ?? scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(isPressedNow ? 14 : 18),
              border: Border.all(
                color: scheme.outlineVariant,
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: widget.iconColor ?? scheme.onSurface,
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
