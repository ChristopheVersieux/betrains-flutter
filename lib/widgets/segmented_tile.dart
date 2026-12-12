import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Position of an item inside a segmented group.
enum SegmentPosition {
  single,
  first,
  middle,
  last;

  static SegmentPosition of(int index, int count) {
    if (count <= 1) return single;
    if (index == 0) return first;
    if (index == count - 1) return last;
    return middle;
  }
}

/// One item of an M3 Expressive segmented list (Android: `bg_seg_single|
/// top|middle|bottom`): 24dp outer corners, 6dp inner corners, 2dp gaps.
class SegmentedTile extends StatelessWidget {
  const SegmentedTile({
    super.key,
    required this.position,
    required this.child,
    this.onTap,
    this.color,
    this.detached = false,
  });

  final SegmentPosition position;
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;

  /// An expanded item "detaches" from its group: all corners are large.
  final bool detached;

  BorderRadius get radius {
    const big = Radius.circular(AppTheme.groupRadius);
    const small = Radius.circular(AppTheme.innerRadius);
    if (detached) return const BorderRadius.all(big);
    return switch (position) {
      SegmentPosition.single => const BorderRadius.all(big),
      SegmentPosition.first => const BorderRadius.vertical(
        top: big,
        bottom: small,
      ),
      SegmentPosition.middle => const BorderRadius.all(small),
      SegmentPosition.last => const BorderRadius.vertical(
        top: small,
        bottom: big,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomGap =
        position == SegmentPosition.last || position == SegmentPosition.single
        ? 0.0
        : AppTheme.segmentGap;
    return Padding(
      padding: EdgeInsets.only(
        bottom: detached ? 8 : bottomGap,
        top: detached ? 6 : 0,
      ),
      child: Material(
        color: color ?? scheme.surfaceContainer,
        elevation: detached ? 1 : 0,
        shadowColor: scheme.shadow.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: detached
              ? BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                  width: 1,
                )
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: child),
      ),
    );
  }
}
