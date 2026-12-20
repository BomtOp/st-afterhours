import 'package:flutter/widgets.dart';

import '../tokens.dart';
import '../typography.dart';
import 'button.dart';

/// Shimmering placeholder for content that is loading. Static under
/// reduced motion.
class AhSkeleton extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const AhSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = AhRadius.smAll,
  });

  /// A card-shaped stack of lines, for list loading.
  static Widget card({Key? key}) => Container(
        key: key,
        padding: const EdgeInsets.all(AhSpace.md),
        decoration: BoxDecoration(
          color: AhColors.card,
          borderRadius: AhRadius.lgAll,
          border: Border.all(color: AhColors.ink, width: AhStroke.regular),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            AhSkeleton(width: 44, height: 44, borderRadius: AhRadius.pillAll),
            SizedBox(width: AhSpace.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                AhSkeleton(width: 140, height: 14),
                SizedBox(height: AhSpace.xs),
                AhSkeleton(width: 90, height: 12),
              ]),
            ),
          ]),
          SizedBox(height: AhSpace.md),
          AhSkeleton(height: 12),
          SizedBox(height: AhSpace.xs),
          AhSkeleton(width: 200, height: 12),
        ]),
      );

  @override
  State<AhSkeleton> createState() => _AhSkeletonState();
}

class _AhSkeletonState extends State<AhSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AhMotion.reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 3 - 1; // sweep from -1 to 2
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: widget.borderRadius,
              gradient: LinearGradient(
                begin: Alignment(t - 1, 0),
                end: Alignment(t + 1, 0),
                colors: const [AhColors.surface, AhColors.limeSoft, AhColors.surface],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shared layout for empty, error and success messages.
class _MessageState extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String? message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  const _MessageState({
    required this.icon,
    required this.tint,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AhSpace.xxl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: tint,
              shape: BoxShape.circle,
              border: Border.all(color: AhColors.ink, width: AhStroke.regular),
              boxShadow: AhShadows.small,
            ),
            child: Icon(icon, color: AhColors.ink, size: 28),
          ),
          const SizedBox(height: AhSpace.lg),
          Text(title, style: AhText.heading, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: AhSpace.xs),
            Text(message!, style: AhText.secondary, textAlign: TextAlign.center),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AhSpace.xl),
            AhButton(
              label: actionLabel!,
              onPressed: onAction,
              expand: false,
              variant: AhButtonVariant.secondary,
            ),
          ],
        ]),
      ),
    );
  }
}

class AhEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  const AhEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => _MessageState(
        icon: icon,
        tint: AhColors.textSecondary,
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}

class AhErrorState extends StatelessWidget {
  final String title;
  final String? message;
  final Future<void> Function()? onRetry;
  final IconData icon;

  const AhErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message,
    this.onRetry,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => _MessageState(
        icon: icon,
        tint: AhColors.danger,
        title: title,
        message: message,
        actionLabel: onRetry == null ? null : 'Try again',
        onAction: onRetry,
      );
}

class AhSuccessState extends StatelessWidget {
  final String title;
  final String? message;
  final String? actionLabel;
  final Future<void> Function()? onAction;
  final IconData icon;

  const AhSuccessState({
    super.key,
    required this.title,
    required this.icon,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => _MessageState(
        icon: icon,
        tint: AhColors.lime,
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}

/// Loads [future] and shows the matching state: skeleton while loading,
/// error with retry, empty, or the data. Every list screen uses this so no
/// screen ships without its loading, empty and error states.
class AhAsyncView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final bool Function(T data)? isEmpty;
  final Widget empty;
  final Widget? loading;
  final IconData errorIcon;

  const AhAsyncView({
    super.key,
    required this.load,
    required this.builder,
    required this.empty,
    required this.errorIcon,
    this.isEmpty,
    this.loading,
  });

  @override
  State<AhAsyncView<T>> createState() => _AhAsyncViewState<T>();
}

class _AhAsyncViewState<T> extends State<AhAsyncView<T>> {
  late Future<T> _future = widget.load();

  Future<void> _retry() async {
    final next = widget.load();
    setState(() {
      _future = next;
    });
    await next.then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        final Widget child;
        if (snap.connectionState != ConnectionState.done) {
          child = widget.loading ??
              ListView(
                padding: const EdgeInsets.all(AhSpace.page),
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    AhSkeleton.card(),
                    const SizedBox(height: AhSpace.sm),
                  ],
                ],
              );
        } else if (snap.hasError) {
          child = AhErrorState(
            icon: widget.errorIcon,
            message: 'Check your connection and try again.',
            onRetry: _retry,
          );
        } else if (widget.isEmpty?.call(snap.data as T) ?? false) {
          child = widget.empty;
        } else {
          child = widget.builder(context, snap.data as T);
        }
        return AnimatedSwitcher(
          duration: AhMotion.of(context, AhMotion.medium),
          child: KeyedSubtree(key: ValueKey(snap.connectionState.name + snap.hasError.toString()), child: child),
        );
      },
    );
  }
}
