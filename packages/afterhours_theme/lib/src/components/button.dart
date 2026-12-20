import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';

enum AhButtonVariant { primary, secondary, ghost, danger }

/// The one button. Springs down on press and back on release, gives haptic
/// feedback on primary actions, and stays disabled while [onPressed]'s
/// future runs so a request can't be sent twice.
class AhButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final AhButtonVariant variant;

  /// Sync or async. When it returns a Future the button shows a spinner
  /// until it completes. Null disables the button.
  final Future<void> Function()? onPressed;
  final bool expand;
  final bool compact;

  const AhButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AhButtonVariant.primary,
    this.expand = true,
    this.compact = false,
  });

  @override
  State<AhButton> createState() => _AhButtonState();
}

class _AhButtonState extends State<AhButton> with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(vsync: this, value: 1);
  bool _busy = false;

  static const _spring = SpringDescription(mass: 1, stiffness: 520, damping: 22);

  bool get _enabled => widget.onPressed != null && !_busy;

  void _animateTo(double target) {
    if (AhMotion.reduced(context)) {
      _scale.value = 1;
      return;
    }
    _scale.animateWith(SpringSimulation(_spring, _scale.value, target, _scale.velocity));
  }

  Future<void> _handleTap() async {
    if (!_enabled) return;
    if (widget.variant == AhButtonVariant.primary ||
        widget.variant == AhButtonVariant.danger) {
      HapticFeedback.lightImpact();
    }
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (widget.variant) {
      AhButtonVariant.primary => (AhColors.cyan, AhColors.ink),
      AhButtonVariant.secondary => (AhColors.card, AhColors.ink),
      AhButtonVariant.ghost => (const Color(0x00000000), AhColors.ink),
      AhButtonVariant.danger => (AhColors.danger, AhColors.ink),
    };
    final ghost = widget.variant == AhButtonVariant.ghost;
    final disabled = widget.onPressed == null;
    final height = widget.compact ? 42.0 : 56.0;
    const depth = 4.0;

    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (_busy)
          SizedBox.square(dimension: 18, child: _Spinner(color: fg))
        else if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: fg),
          const SizedBox(width: AhSpace.xs),
        ],
        if (!_busy)
          Flexible(
            child: Text(
              widget.compact ? widget.label : widget.label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (widget.compact ? AhText.bodyStrong : AhText.button).copyWith(
                color: fg,
                decoration: ghost ? TextDecoration.underline : null,
                decorationColor: AhColors.cyan,
                decorationThickness: 2.5,
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: true,
      enabled: _enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _enabled ? (_) => _animateTo(AhMotion.pressScale) : null,
        onTapUp: _enabled ? (_) => _animateTo(1) : null,
        onTapCancel: _enabled ? () => _animateTo(1) : null,
        onTap: _enabled ? _handleTap : null,
        child: Padding(
          padding: EdgeInsets.only(bottom: ghost ? 0 : depth),
          child: AnimatedBuilder(
            animation: _scale,
            builder: (context, child) {
              // 0 at rest, 1 fully pressed into the shadow.
              final press = ((1 - _scale.value) / (1 - AhMotion.pressScale)).clamp(-0.4, 1.2);
              final d = ghost || disabled ? 0.0 : depth * (1 - press);
              return Transform.translate(
                offset: Offset(0, depth - d - (ghost || disabled ? depth : 0)),
                child: Container(
                  height: height,
                  padding: EdgeInsets.symmetric(horizontal: widget.compact ? AhSpace.md : AhSpace.xl),
                  decoration: BoxDecoration(
                    color: disabled && !ghost ? AhColors.surface : bg,
                    borderRadius: AhRadius.pillAll,
                    border: ghost
                        ? null
                        : Border.all(
                            color: disabled ? AhColors.textMuted : AhColors.ink,
                            width: AhStroke.regular),
                    boxShadow: d > 0 ? [BoxShadow(color: AhColors.ink, offset: Offset(0, d))] : null,
                  ),
                  child: child,
                ),
              );
            },
            child: AnimatedOpacity(
              duration: AhMotion.fast,
              opacity: disabled ? 0.45 : 1,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small arc spinner that matches the button text colour.
class _Spinner extends StatefulWidget {
  final Color color;
  const _Spinner({required this.color});
  @override
  State<_Spinner> createState() => _SpinnerState();
}

class _SpinnerState extends State<_Spinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _c,
        child: CustomPaint(painter: _ArcPainter(widget.color)),
      );
}

class _ArcPainter extends CustomPainter {
  final Color color;
  _ArcPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Offset.zero & size, 0, 4.4, false, p);
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color;
}
