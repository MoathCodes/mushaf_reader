import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:mushaf_reader/src/data/models/surah_block.dart';

part 'quran_page.freezed.dart';

/// Represents a complete Quran page with all its content and layout
/// information.
///
/// This model contains everything needed to render a Mushaf page, including:
/// - The concatenated glyph text for all Ayahs on the page
/// - Surah blocks with their headers and Ayah fragments
/// - Metadata like page number and Juz number
///
/// The glyph text uses QCF4 encoding which requires the corresponding
/// page-specific font (e.g., QCF4_001 for page 1) to render correctly.
///
/// ## Layout Structure
///
/// A page consists of surah blocks: groups of ayahs from the same surah, which
/// may include a header and basmalah if the surah starts on this page.
///
/// ## Example
///
/// ```dart
/// final page = await MushafReaderController().getPage(1);
///
/// print('Page ${page.pageNumber} has ${page.surahs.length} surah(s)');
/// print('Juz: ${page.juzNumber}');
///
/// for (final surah in page.surahs) {
///   print('Surah ${surah.surahNumber}: ${surah.ayahs.length} ayahs');
/// }
/// ```
///
/// See also:
/// - [SurahBlock], for Surah-level organization
/// - [MushafPage], the widget that renders this model
@freezed
abstract class QuranPage with _$QuranPage {
  /// Creates a [QuranPage] with all page content and layout data.
  factory QuranPage({
    /// The page number in the Mushaf (1-604).
    ///
    /// Based on the Madinah Mushaf standard which has 604 pages total.
    required int pageNumber,

    /// The complete QCF4-encoded glyph text for all content on this page.
    ///
    /// This is a concatenation of all Ayah texts on the page, in order. A `\n`
    /// marks the end of a printed line.
    /// Use this with [surahs] to extract specific portions.
    ///
    /// Render this text in [fontFamily], or without one in the font returned by
    /// `MushafFonts.forPage(pageNumber)`.
    required String glyphText,

    /// Surah blocks present on this page.
    ///
    /// A page may contain one or more Surahs. Each [SurahBlock] contains:
    /// - Surah identification and header glyph
    /// - Whether to show the Basmalah
    /// - All Ayah fragments for that Surah on this page
    ///
    /// Surahs are ordered by their appearance on the page.
    required List<SurahBlock> surahs,

    /// The Juz (part) number for this page (1-30).
    ///
    /// Determined by the first Ayah on the page. Note that Juz boundaries
    /// may occur mid-page, but this represents the primary Juz.
    required int juzNumber,

    /// The font of [glyphText], when it is not the package's own font for this
    /// page. The app registers it, with a `FontLoader` for example.
    String? fontFamily,

    /// The basmalah in [fontFamily], for a font that has its own.
    String? basmalahGlyph,
  }) = _QuranPage;
}
