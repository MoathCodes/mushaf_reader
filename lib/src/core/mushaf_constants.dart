/// Fixed numbers of the Madinah Mushaf (Hafs).
abstract final class MushafConstants {
  /// Pages, numbered 1–604.
  static const int pageCount = 604;

  /// Verses, with global ids 1–6236.
  static const int ayahCount = 6236;

  /// Surahs, numbered 1–114.
  static const int surahCount = 114;

  /// Juzs, numbered 1–30.
  static const int juzCount = 30;

  /// Hizbs, numbered 1–60. Each juz holds two.
  static const int hizbCount = 60;

  /// Two-page spreads.
  static const int twoPageSpreadCount = pageCount ~/ 2;

  /// Banner behind a surah name on a light theme.
  static const String surahHeaderLightAsset =
      'assets/images/surah-header.svg.vec';

  /// Banner behind a surah name on a dark theme.
  static const String surahHeaderDarkAsset =
      'assets/images/surah-header-dark.svg.vec';

  /// Number of verses in [surah]. Answers at once, before any data is loaded.
  ///
  /// Throws a [RangeError] outside 1–114.
  static int ayahsInSurah(int surah) {
    RangeError.checkValueInInterval(surah, 1, surahCount, 'surah');
    return _ayahsPerSurah[surah - 1];
  }

  static const List<int> _ayahsPerSurah = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, //
    128, 111, 110, 98, 135, 112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34,
    30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53, 89, 59, 37, 35, 38, 29, 18,
    45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12, 12, 30,
    52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22,
    17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5,
    4, 7, 3, 6, 3, 5, 4, 5, 6,
  ];
}
