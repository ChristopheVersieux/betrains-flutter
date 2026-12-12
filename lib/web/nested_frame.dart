import 'package:flutter/material.dart';

/// Hosts a screen in its own [Navigator], so the existing screens' own
/// `Navigator.push` calls (station → train → station…) stay inside this
/// frame instead of covering the whole browser window.
class NestedFrame extends StatefulWidget {
  const NestedFrame({super.key, required this.child, this.maxWidth});

  final Widget child;

  /// Centres the frame in a column of this width (null: full width).
  final double? maxWidth;

  @override
  State<NestedFrame> createState() => _NestedFrameState();
}

class _NestedFrameState extends State<NestedFrame> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    Widget nav = NavigatorPopHandler(
      onPopWithResult: (_) => _navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: _navigatorKey,
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => widget.child),
      ),
    );
    if (widget.maxWidth != null) {
      nav = Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: widget.maxWidth!),
          child: nav,
        ),
      );
    }
    return nav;
  }
}

/// Opens [screen] in a sheet sliding in from the right edge. The sheet has
/// its own navigation stack: links inside it open in the same sheet.
Future<void> showSidePanel(BuildContext context, Widget screen) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, _, _) => Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: 560,
        height: double.infinity,
        child: Material(elevation: 12, child: _PanelNavigator(screen: screen)),
      ),
    ),
    transitionBuilder: (context, animation, _, child) {
      final reduce = MediaQuery.of(context).disableAnimations;
      if (reduce) return child;
      return SlideTransition(
        position: Tween(begin: const Offset(1, 0), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      );
    },
  );
}

class _PanelNavigator extends StatefulWidget {
  const _PanelNavigator({required this.screen});
  final Widget screen;

  @override
  State<_PanelNavigator> createState() => _PanelNavigatorState();
}

class _PanelNavigatorState extends State<_PanelNavigator> {
  final _key = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final rootNavigator = Navigator.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          color: scheme.surface,
          alignment: Alignment.centerLeft,
          child: IconButton(
            key: const Key('closePanel'),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(Icons.close),
            onPressed: rootNavigator.pop,
          ),
        ),
        Expanded(
          child: Navigator(
            key: _key,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => widget.screen),
          ),
        ),
      ],
    );
  }
}
