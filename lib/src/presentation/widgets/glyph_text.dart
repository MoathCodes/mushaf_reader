import 'package:flutter/widgets.dart';

/// Text in a page font, with [label] spoken in its place.
///
/// The characters of these fonts are codes, not letters, so a screen reader
/// can make nothing of them.
class GlyphText extends StatelessWidget {
  /// Creates the text.
  const GlyphText(
    this.glyphs, {
    required this.style,
    required this.label,
    this.onTap,
    this.onLongPress,
    this.textAlign,
    super.key,
  });

  /// The characters to draw.
  final String glyphs;

  /// Must name the font they belong to.
  final TextStyle style;

  /// The words they stand for.
  final String label;

  /// Called on a tap.
  final VoidCallback? onTap;

  /// Called on a long press.
  final VoidCallback? onLongPress;

  /// How the text is aligned.
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      glyphs,
      semanticsLabel: label,
      textAlign: textAlign,
      textDirection: TextDirection.rtl,
      // Letter spacing or a line height from the app would pull the page apart.
      style: style.copyWith(inherit: false),
    );
    if (onTap == null && onLongPress == null) return text;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          onLongPress: onLongPress,
          child: text,
        ),
      ),
    );
  }
}
