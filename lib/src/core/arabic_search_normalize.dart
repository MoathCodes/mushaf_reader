/// Folds Arabic spelling differences so a search finds what was meant.
///
/// Removes vowel marks and tatweel, and treats أ إ آ ٱ as ا, ة as ه and ى as ي.
/// Apply it to both sides of a comparison. It is for matching only: never
/// show the result as Quran text.
String normalizeArabicForSearch(String text) {
  final buffer = StringBuffer();
  for (final unit in text.codeUnits) {
    switch (unit) {
      // Vowel marks, dagger alef, Quranic marks, tatweel.
      case (>= 0x064B && <= 0x065F) ||
          0x0670 ||
          (>= 0x06D6 && <= 0x06ED) ||
          0x0640:
        break;
      case 0x0622 || 0x0623 || 0x0625 || 0x0671:
        buffer.writeCharCode(0x0627);
      case 0x0629:
        buffer.writeCharCode(0x0647);
      case 0x0649:
        buffer.writeCharCode(0x064A);
      default:
        buffer.writeCharCode(unit);
    }
  }
  return buffer.toString();
}

/// Whether [text] contains [query], ignoring Arabic spelling differences.
bool arabicSearchContains(String text, String query) =>
    normalizeArabicForSearch(text).contains(normalizeArabicForSearch(query));

/// Whether [text] starts with [query], ignoring Arabic spelling differences.
bool arabicSearchStartsWith(String text, String query) =>
    normalizeArabicForSearch(text).startsWith(normalizeArabicForSearch(query));
