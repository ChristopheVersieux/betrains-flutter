import 'package:flutter/material.dart';

import '../models/composition.dart';
import '../utils/train_asset.dart';

/// Renders a [CompositionUnit]'s pixel-art sprite, mirroring it horizontally
/// when its iRail `orientation` is `LEFT`.
class TrainUnitImage extends StatelessWidget {
  const TrainUnitImage({
    super.key,
    required this.unit,
    required this.scale,
    this.errorWidget,
  });

  final CompositionUnit unit;
  final double scale;
  final Widget? errorWidget;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      trainAssetPath(unit),
      scale: scale,
      filterQuality: FilterQuality.none,
      errorBuilder: (_, _, _) => errorWidget ?? const SizedBox.shrink(),
    );
    if (!isTrainUnitFlippedLeft(unit)) return image;
    return Transform.flip(flipX: true, child: image);
  }
}
