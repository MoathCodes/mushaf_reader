import 'package:freezed_annotation/freezed_annotation.dart';

part 'ayah_fragment.freezed.dart';

/// Represents a fragment of an Ayah within a page's glyph text.
///
/// Since an Ayah may span multiple lines or a line may contain
/// multiple Ayahs, this model maps portions of the page's concatenated
/// glyph text back to their source Ayahs.
///
/// The [start] and [end] indices are character positions within
/// the [QuranPage.glyphText] string, allowing extraction of
/// the specific text segment for this Ayah fragment.
///
/// ## Usage
///
/// ```dart
/// final page = await controller.getPage(1);
/// for (final surah in page.surahs) {
///   for (final fragment in surah.ayahs) {
///     final text = page.glyphText.substring(fragment.start, fragment.end);
///     print('Ayah ${fragment.ayahId}: $text');
///   }
/// }
/// ```
///
/// See also:
/// - [QuranPage], which contains the full glyph text
/// - [SurahBlock], which groups fragments by Surah
@freezed
abstract class AyahFragment with _$AyahFragment {
  /// Creates an [AyahFragment] with the Ayah ID and text boundaries.
  const factory AyahFragment({
    /// The global unique identifier of the Ayah this fragment belongs to.
    ///
    /// Range: 1-6236 (Al-Fatiha:1 to An-Nas:6)
    required int ayahId,

    /// The start index (inclusive) in the page's glyph text.
    ///
    /// Use with [end] to extract this fragment: `glyphText.substring(start, end)`
    required int start,

    /// The end index (exclusive) in the page's glyph text.
    ///
    /// Use with [start] to extract this fragment: `glyphText.substring(start, end)`
    required int end,

    /// The verse number inside its surah, when the repository supplies it.
    ///
    /// It is 0 for a basmalah that the riwayah does not count as a verse.
    int? numberInSurah,

    /// The first and last of the verses 1-6236 this one holds, when it is not
    /// [ayahId] alone.
    ///
    /// A riwayah may count two verses of Hafs as one. Its fragment then stands
    /// for both, and is highlighted when either is selected.
    int? firstAyahId,
    int? lastAyahId,

    /// The verse in readable Arabic, for screen readers.
    ///
    /// [QuranPage.glyphText] holds page-font codes that no screen reader can
    /// speak. When this is `null`, only the verse number is announced.
    String? spokenText,
  }) = _AyahFragment;

  const AyahFragment._();

  /// Whether the verse numbered [id] of the 6236 is part of this one.
  bool covers(int id) =>
      id >= (firstAyahId ?? ayahId) && id <= (lastAyahId ?? ayahId);
}
