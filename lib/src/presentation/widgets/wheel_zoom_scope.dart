import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Hands wheel events to the reader before the page's own scroll view.
///
/// Flutter gives such an event to the innermost widget that wants it. A
/// listener around the page would lose Ctrl + scroll to a page that is tall
/// enough to scroll, so [listenInside] puts one within it.
class WheelZoomScope extends InheritedWidget {
  /// Sends the events of the pages below to [onSignal].
  const WheelZoomScope({
    required this.onSignal,
    required super.child,
    super.key,
  });

  /// Called for every wheel event over a page.
  final void Function(PointerSignalEvent event) onSignal;

  /// Wraps what a page scrolls. Changes nothing outside a reader with zoom.
  static Widget listenInside(BuildContext context, Widget child) {
    final scope = context.dependOnInheritedWidgetOfExactType<WheelZoomScope>();
    if (scope == null) return child;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerSignal: scope.onSignal,
      child: child,
    );
  }

  @override
  bool updateShouldNotify(WheelZoomScope oldWidget) =>
      onSignal != oldWidget.onSignal;
}
