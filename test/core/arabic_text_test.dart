import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() {
  test('normalizeArabicForSearch folds spelling differences', () {
    for (final (text, folded) in [
      ('أإآٱ', 'اااا'),
      ('رحمة', 'رحمه'),
      ('موسى', 'موسي'),
      ('الـله', 'الله'),
      ('ٱلرَّحۡمَٰنِ', 'الرحمن'),
      ('Kahf 18', 'Kahf 18'),
    ]) {
      expect(normalizeArabicForSearch(text), folded);
    }
  });

  test('arabicSearchContains and arabicSearchStartsWith use it', () {
    expect(arabicSearchContains('سُورَةُ البَقَرَةِ', 'البقره'), isTrue);
    expect(arabicSearchStartsWith('سُورَةُ البَقَرَةِ', 'البقره'), isFalse);
    expect(arabicSearchStartsWith('إبراهيم', 'ابر'), isTrue);
  });

  test('arabicOrdinal names 1 to 60', () {
    for (final (number, name) in [
      (1, 'الأول'),
      (2, 'الثاني'),
      (10, 'العاشر'),
      (11, 'الحادي عشر'),
      (12, 'الثاني عشر'),
      (20, 'العشرون'),
      (21, 'الحادي والعشرون'),
      (30, 'الثلاثون'),
      (39, 'التاسع والثلاثون'),
      (60, 'الستون'),
    ]) {
      expect(arabicOrdinal(number), name);
    }
    expect({for (var n = 1; n <= 60; n++) arabicOrdinal(n)}, hasLength(60));
    expect(() => arabicOrdinal(0), throwsRangeError);
    expect(() => arabicOrdinal(61), throwsRangeError);
  });

  test('toHinduArabic', () {
    expect(1234567890.toHinduArabic(), '١٢٣٤٥٦٧٨٩٠');
  });

  test('MushafFonts.forPage', () {
    expect(MushafFonts.forPage(1), 'QCF4_001');
    expect(MushafFonts.forPage(604), 'QCF4_604');
    expect(() => MushafFonts.forPage(605), throwsArgumentError);
  });
}
