import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';

/// Comic panel: white, ink outline, hard offset shadow. Tappable panels
/// press into their shadow.
class AhCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Pop-colour shadow and tint for the selected or recommended item.
  final bool highlighted;
  final bool raised;

  /// Fill override, e.g. a yellow hero panel.
  final Color? color;

  const AhCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AhSpace.md),
    this.onTap,
    this.highlighted = false,
    this.raised = false,
    this.color,
  });

  @override
  State<AhCard> createState() => _AhCardState();
}

class _AhCardState extends State<AhCard> {
  bool _pressed = false;

  void _set(bool v) {
    if (widget.onTap != null && _pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final depth = widget.raised || widget.highlighted ? 5.0 : 4.0;
    final d = _pressed ? 1.0 : depth;
    final card = AnimatedContainer(
      duration: AhMotion.of(context, AhMotion.fast),
      curve: AhMotion.standard,
      padding: widget.padding,
      transform: Matrix4.translationValues(depth - d, depth - d, 0),
      decoration: BoxDecoration(
        color: widget.color ?? (widget.highlighted ? AhColors.cyanSoft : AhColors.card),
        borderRadius: AhRadius.lgAll,
        border: Border.all(color: AhColors.ink, width: AhStroke.regular),
        boxShadow: [
          BoxShadow(
            color: widget.highlighted ? AhColors.cyan : AhColors.ink,
            offset: Offset(d, d),
          ),
        ],
      ),
      child: widget.child,
    );
    final framed = Padding(padding: EdgeInsets.only(right: depth, bottom: depth), child: card);
    if (widget.onTap == null) return framed;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: framed,
      ),
    );
  }
}

/// Panel that floats over a map or scene: a speech-bubble style box.
/// No blur, so it costs nothing on mid-range phones.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color color;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AhSpace.md),
    this.borderRadius = AhRadius.lgAll,
    this.color = AhColors.card,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      margin: const EdgeInsets.only(right: 4, bottom: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: borderRadius,
        border: Border.all(color: AhColors.ink, width: AhStroke.regular),
        boxShadow: AhShadows.card,
      ),
      child: child,
    );
  }
}

enum PillTone { neutral, cyan, lime, warning, danger }

/// Small status sticker: "Recurring", "Simulated", "Verified".
class AhPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final PillTone tone;

  const AhPill(this.label, {super.key, this.icon, this.tone = PillTone.neutral});

  @override
  Widget build(BuildContext context) {
    final bg = switch (tone) {
      PillTone.neutral => AhColors.card,
      PillTone.cyan => AhColors.cyanSoft,
      PillTone.lime => AhColors.lime,
      PillTone.warning => AhColors.warningSoft,
      PillTone.danger => AhColors.dangerSoft,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AhRadius.pillAll,
        border: Border.all(color: AhColors.ink, width: AhStroke.thin),
        boxShadow: AhShadows.small,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: AhColors.ink),
          const SizedBox(width: AhSpace.xxs),
        ],
        Flexible(
          child: Text(label,
              style: AhText.caption.copyWith(color: AhColors.ink), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}

/// Label on the left, tabular value on the right. Used in every breakdown.
class MetricRow extends StatelessWidget {
  final String label;
  final String value;
  final String? detail;
  final Color? valueColor;
  final bool emphasize;

  const MetricRow({
    super.key,
    required this.label,
    required this.value,
    this.detail,
    this.valueColor,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AhSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: emphasize ? AhText.bodyStrong : AhText.body),
              if (detail != null) ...[
                const SizedBox(height: 2),
                Text(detail!, style: AhText.caption),
              ],
            ]),
          ),
          const SizedBox(width: AhSpace.md),
          Text(
            value,
            style: (emphasize ? AhText.numberM : AhText.numberS.copyWith(fontSize: 15))
                .copyWith(color: valueColor ?? AhColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Comic caption box above a group, with an optional action on the right.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AhSpace.xl, bottom: AhSpace.sm),
      child: Row(children: [
        Flexible(
          child: Transform.rotate(
          angle: -0.02,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 3, 8, 2),
            decoration: BoxDecoration(
              color: AhColors.lime,
              border: Border.all(color: AhColors.ink, width: AhStroke.thin),
              boxShadow: AhShadows.small,
            ),
            child: Text(title.toUpperCase(), style: AhText.overline, overflow: TextOverflow.ellipsis),
          ),
        ),
        ),
        const SizedBox(width: AhSpace.xs),
        if (actionLabel != null && onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.all(AhSpace.xxs),
              child: Text(actionLabel!,
                  style: AhText.caption.copyWith(
                      color: AhColors.ink,
                      decoration: TextDecoration.underline,
                      decorationColor: AhColors.cyan,
                      decorationThickness: 2.5)),
            ),
          ),
      ]),
    );
  }
}
