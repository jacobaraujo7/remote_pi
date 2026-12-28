import 'package:flutter/widgets.dart';

/// During the last frame on the old surface, renderers with a single-view
/// attachment may release it without disposing their session or panel state.
class PaneTransfer extends InheritedWidget {
  const PaneTransfer({super.key, required this.moving, required super.child});

  final bool moving;

  static bool inProgress(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PaneTransfer>()?.moving ??
      false;

  @override
  bool updateShouldNotify(PaneTransfer oldWidget) => moving != oldWidget.moving;
}
