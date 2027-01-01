import 'package:mushaf_reader/src/data/models/quran_page.dart';

/// Supplies the words of the pages in place of the package's own, to show the
/// Mushaf in another riwayah.
///
/// The pages must hold the same verses as the package's: page 5 ends where
/// page 5 of the Madinah Mushaf ends, and [AyahFragment.ayahId] keeps the
/// numbers 1–6236 of Hafs. Navigation, selection and search then go on working
/// without knowing about the riwayah.
///
/// Where the riwayah counts otherwise, [AyahFragment.numberInSurah] is its own
/// number. A verse that holds several of Hafs is one fragment, with
/// [AyahFragment.firstAyahId] and [AyahFragment.lastAyahId]. A verse of Hafs
/// that the riwayah counts as two is two fragments with the same
/// [AyahFragment.ayahId].
///
/// Set [QuranPage.fontFamily], and load that font before returning the page.
///
/// ```dart
/// MushafReader(controller: controller, pageSource: warsh)
/// ```
abstract interface class MushafPageSource {
  /// The page if it can be drawn right now, or null.
  QuranPage? peekPage(int page);

  /// Prepares the page and the font it needs.
  Future<QuranPage> loadPage(int page);
}
