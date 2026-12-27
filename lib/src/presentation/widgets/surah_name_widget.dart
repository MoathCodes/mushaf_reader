import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/fonts.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart'
    show StyleModifier;
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/presentation/mushaf_ink.dart';
import 'package:mushaf_reader/src/presentation/mushaf_labels.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/widgets/glyph_text.dart';

/// A widget that displays a Surah name using the QCF4 Basmalah font.
///
/// This widget renders the Surah name glyph from QCF4_BSML font, which
/// contains special glyphs for Surah names, Bismillah, and header text.
///
/// ## Font Usage
///
/// Unlike page content which uses page-specific fonts (QCF4_001-604),
/// Surah names use the shared QCF4_BSML font that contains common
/// decorative glyphs.
///
/// ## Customization
///
/// When a custom [textStyle] is provided, the font family is always
/// overridden to [MushafFonts.basmalahFamily] to ensure correct rendering.
///
/// ## Usage
///
/// ```dart
/// // Default styling
/// SurahNameWidget.fromSurahNumber(1)
///
/// // Custom styling (font family is preserved)
/// SurahNameWidget(
///   surahData: surah,
///   textStyle: TextStyle(fontSize: 24, color: Colors.green),
/// )
/// ```
///
/// See also:
/// - [SurahHeaderWidget], which uses this with an SVG banner
/// - [MushafFonts.basmalahFamily], the font used for rendering
class SurahNameWidget extends StatelessWidget {
  /// The Surah data to display.
  ///
  /// If provided, the widget renders directly.
  /// If null, [_surahNumber] must be set to load data asynchronously.
  final Surah? _surahData;

  /// The Surah number to load asynchronously.
  ///
  /// Used when created via [SurahNameWidget.fromSurahNumber].
  final int? _surahNumber;

  /// The font size for the Surah name.
  ///
  /// If not provided, uses the base Basmalah font size (18).
  final double? fontSize;

  /// Optional custom text style.
  ///
  /// The [fontFamily] property will be overridden with
  /// [MushafFonts.basmalahFamily] regardless of the provided value.
  final TextStyle? textStyle;

  /// A function to modify the resolved text style.
  ///
  /// Use this for easy customization:
  /// ```dart
  /// SurahNameWidget(
  ///   surahData: surah,
  ///   styleModifier: (style) => style.copyWith(color: Colors.green),
  /// )
  /// ```
  final StyleModifier? styleModifier;

  /// Callback triggered when the surah name widget is tapped.
  final void Function(int surahNumber)? onTap;

  /// Callback triggered when the surah name widget is long pressed.
  final void Function(int surahNumber)? onLongPress;

  /// Optional repository for testing.
  final IQuranRepository? repository;

  /// Creates a SurahNameWidget with surah data.
  const SurahNameWidget({
    super.key,
    required Surah this._surahData,
    this.fontSize,
    this.textStyle,
    this.styleModifier,
    this.onTap,
    this.onLongPress,
    this.repository,
  }) : _surahNumber = null;

  /// Creates a SurahNameWidget that loads surah data asynchronously.
  ///
  /// The widget will show a [SizedBox.shrink] while loading.
  const SurahNameWidget.fromSurahNumber(
    int surahNumber, {
    super.key,
    this.fontSize,
    this.textStyle,
    this.styleModifier,
    this.onTap,
    this.onLongPress,
    this.repository,
  }) : _surahData = null,
       _surahNumber = surahNumber;

  @override
  Widget build(BuildContext context) {
    if (_surahData != null) return _text(context, _surahData);
    return QuranDataBuilder<Surah>(
      request: _surahNumber!,
      repository: repository,
      peek: (repository) => repository.getSurahSync(_surahNumber),
      load: (repository) => repository.getSurah(_surahNumber),
      builder: _text,
    );
  }

  Widget _text(BuildContext context, Surah surah) => GlyphText(
    surah.glyph,
    label: MushafLabels.of(context).surah(surah),
    onTap: onTap == null ? null : () => onTap!(surah.number),
    onLongPress: onLongPress == null ? null : () => onLongPress!(surah.number),
    style: MushafTextStyleMerger.mergeBasmalahStyle(
      userStyle: textStyle,
      modifier: styleModifier,
      color: MushafInk.of(context),
      baseSize: fontSize ?? textStyle?.fontSize ?? MushafBaseFontSizes.basmalah,
    ),
  );
}
