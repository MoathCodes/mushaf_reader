import 'package:flutter/material.dart';
import 'package:mushaf_reader/src/core/fonts.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart'
    show StyleModifier;
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/presentation/mushaf_error_view.dart';
import 'package:mushaf_reader/src/presentation/mushaf_ink.dart';
import 'package:mushaf_reader/src/presentation/mushaf_labels.dart';
import 'package:mushaf_reader/src/presentation/mushaf_loading.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/widgets/glyph_text.dart';

/// A widget that displays a single Ayah (verse) with the correct QCF4 font.
///
/// This widget fetches Ayah data asynchronously and renders it using
/// the appropriate page-specific font for accurate glyph display.
///
/// ## Usage
///
/// There are two ways to create an AyahWidget:
///
/// ### By Global Ayah ID
///
/// Use when you have the unique Ayah identifier (1-6236):
///
/// ```dart
/// AyahWidget.fromId(
///   ayahId: 1, // Al-Fatiha verse 1
///   fontSize: 24,
/// )
/// ```
///
/// ### By Surah and Ayah Number
///
/// Use when you have the Surah number and verse number:
///
/// ```dart
/// AyahWidget.fromSurahAyah(
///   surah: 2, // Al-Baqarah
///   ayah: 255, // Ayat Al-Kursi
///   fontSize: 24,
/// )
/// ```
///
/// ## Loading and Error States
///
/// Custom loading and error widgets can be provided:
///
/// ```dart
/// AyahWidget.fromId(
///   ayahId: 1,
///   loadingWidget: Text('Loading...'),
///   errorWidget: Text('Could not load ayah'),
/// )
/// ```
///
/// ## Font Handling
///
/// The widget automatically uses the correct QCF4 font based on the
/// Ayah's page number. Any [TextStyle.fontFamily] in [style] will be
/// overridden with the appropriate page font.
///
/// See also:
/// - [MushafReaderController], for fetching Ayah data
/// - [MushafPage], for displaying complete pages
/// - [MushafFonts], for font utilities
class AyahWidget extends StatelessWidget {
  /// The Surah number (used with [_ayah] for lookup).
  final int? _surah;

  /// The Ayah number within the Surah (used with [_surah] for lookup).
  final int? _ayah;

  /// The global Ayah ID for direct lookup.
  final int? _ayahId;

  /// The font size for the Ayah text.
  ///
  /// If not provided, uses the base Ayah font size (28).
  final double? fontSize;

  /// Custom text style for the Ayah.
  ///
  /// The [TextStyle.fontFamily] will be overridden with the appropriate
  /// page-specific QCF4 font. Other properties like [fontSize] and [color]
  /// are preserved.
  final TextStyle? style;

  /// A function to modify the resolved text style.
  ///
  /// Use this for easy customization:
  /// ```dart
  /// AyahWidget.fromId(
  ///   ayahId: 1,
  ///   styleModifier: (style) => style.copyWith(color: Colors.brown),
  /// )
  /// ```
  final StyleModifier? styleModifier;

  /// Widget to display while loading the Ayah data.
  ///
  /// Defaults to [MushafLoading.none].
  final Widget? loadingWidget;

  /// Widget to display if an error occurs.
  ///
  /// Defaults to a line of text and a button that tries again.
  final Widget? errorWidget;

  /// Whether to remove newline characters from the glyph text.
  ///
  /// Set to `true` (default) for inline display.
  /// Set to `false` to preserve original line breaks.
  final bool removeNewLines;

  /// Optional repository for testing.
  final IQuranRepository? repository;

  /// Creates an AyahWidget that fetches by unique Ayah ID (1-6236).
  ///
  /// This is the preferred constructor when you have the global Ayah
  /// identifier, as it requires only one database lookup.
  ///
  /// ## Example
  ///
  /// ```dart
  /// AyahWidget.fromId(
  ///   ayahId: 7, // Al-Fatiha verse 7
  ///   fontSize: 28,
  /// )
  /// ```
  const AyahWidget.fromId({
    super.key,
    required int this._ayahId,
    this.fontSize,
    this.style,
    this.styleModifier,
    this.loadingWidget,
    this.errorWidget,
    this.removeNewLines = true,
    this.repository,
  }) : _surah = null,
       _ayah = null;

  /// Creates an AyahWidget that fetches by Surah and Ayah number.
  ///
  /// Use when you know the Surah number (1-114) and the verse number within
  /// that Surah. Prefer [AyahWidget.fromId] when you already have the global
  /// ayah id (1-6236) to skip surah-to-id resolution.
  ///
  /// ## Example
  ///
  /// ```dart
  /// AyahWidget.fromSurahAyah(
  ///   surah: 112, // Al-Ikhlas
  ///   ayah: 1,    // First verse
  ///   fontSize: 28,
  /// )
  /// ```
  const AyahWidget.fromSurahAyah({
    super.key,
    required int this._surah,
    required int this._ayah,
    this.fontSize,
    this.style,
    this.styleModifier,
    this.loadingWidget,
    this.errorWidget,
    this.removeNewLines = true,
    this.repository,
  }) : _ayahId = null;

  @override
  Widget build(BuildContext context) => QuranDataBuilder<Ayah>(
    request: (_ayahId, _surah, _ayah, removeNewLines),
    repository: repository,
    load: (repository) => _ayahId != null
        ? repository.getAyah(_ayahId, removeNewLines)
        : repository.getAyahBySurah(_surah!, _ayah!, removeNewLines),
    loading: loadingWidget ?? MushafLoading.none,
    errorBuilder: errorWidget == null
        ? MushafErrorView.builder
        : (_, _, _) => errorWidget!,
    builder: (context, ayah) => GlyphText(
      ayah.codeV4,
      label: MushafLabels.of(
        context,
      ).ayah(ayah.numberInSurah, ayah.readableText),
      textAlign: TextAlign.right,
      style: MushafTextStyleMerger.mergeAyahStyle(
        userStyle: style,
        modifier: styleModifier,
        color: MushafInk.of(context),
        pageNumber: ayah.page,
        baseSize: fontSize ?? style?.fontSize ?? MushafBaseFontSizes.ayah,
      ),
    ),
  );
}
