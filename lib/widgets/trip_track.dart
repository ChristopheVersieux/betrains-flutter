import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/connection.dart';

/// One bar per ride, weighted by its duration, with dots for transfers
/// (Android: `ConnectionAdapter` "trip track").
class TripTrack extends StatelessWidget {
  const TripTrack({super.key, required this.connection});

  final Connection connection;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final legs = connection.legs;
    final barColor = connection.isCanceled ? scheme.error : scheme.primary;
    final children = <Widget>[];
    for (var i = 0; i < legs.length; i++) {
      if (i > 0) {
        children.add(
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
          ),
        );
      }
      children.add(
        Expanded(
          flex: math.max(legs[i].duration.inMinutes, 1),
          child: Container(
            height: 6,
            decoration: BoxDecoration(
              color: legs[i].walking ? scheme.outlineVariant : barColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
      );
    }
    return Row(children: children);
  }
}
