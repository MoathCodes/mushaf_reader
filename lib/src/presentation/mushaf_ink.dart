import 'package:flutter/material.dart';

/// The text colour for Mushaf text that has no colour of its own: black on
/// light, white on dark.
class MushafInk extends InheritedWidget {
  /// Uses the ink for [paper] below this widget.
  MushafInk({required Brightness paper, required super.child, super.key})
    : color = on(paper);

  /// The text colour.
  final Color color;

  /// Black for light paper, white for dark.
  static Color on(Brightness paper) => paper == Brightness.dark
      ? const Color(0xFFFFFFFF)
      : const Color(0xFF000000);

  /// The ink around [context], or the one that suits the app's theme.
  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MushafInk>()?.color ??
      on(Theme.of(context).brightness);

  /// How light the paper is: [background], or the app's theme when that is
  /// missing or mostly see-through.
  static Brightness paper(BuildContext context, Color? background) =>
      background == null || background.a < 0.5
      ? Theme.of(context).brightness
      : ThemeData.estimateBrightnessForColor(background);

  @override
  bool updateShouldNotify(MushafInk oldWidget) => color != oldWidget.color;
}
