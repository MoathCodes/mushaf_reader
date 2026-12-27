import 'package:flutter/widgets.dart';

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

  /// The ink around [context], or the one that suits the app.
  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MushafInk>()?.color ??
      on(appPaper(context));

  /// How light the paper is: [background], or what is [under] it when that is
  /// missing or mostly see-through. The app is under everything.
  static Brightness paper(
    BuildContext context,
    Color? background, {
    Brightness? under,
  }) => background == null || background.a < 0.5
      ? under ?? appPaper(context)
      : _isLight(background)
      ? Brightness.light
      : Brightness.dark;

  /// Dark when the text around [context] is light.
  ///
  /// The text colour is what every design system sets, so this needs none of
  /// them.
  static Brightness appPaper(BuildContext context) {
    final text = DefaultTextStyle.of(context).style.color;
    return text != null && _isLight(text) ? Brightness.dark : Brightness.light;
  }

  /// The contrast with black and with white is equal at 0.179.
  static bool _isLight(Color color) => color.computeLuminance() > 0.179;

  @override
  bool updateShouldNotify(MushafInk oldWidget) => color != oldWidget.color;
}
