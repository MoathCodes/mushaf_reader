import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// SHA-256 of every fact a repository serves: all 6236 ayahs, 604 pages,
/// 114 surahs, 30 juzs, 60 hizbs and the basmalah.
///
/// One changed letter, number or line break anywhere changes the result.
Future<Map<String, String>> quranFingerprint(IQuranRepository repo) async {
  String hash(Iterable<List<Object?>> rows) =>
      sha256.convert(utf8.encode(jsonEncode(rows.toList()))).toString();

  final ayahs = <List<Object?>>[];
  for (var id = 1; id <= MushafConstants.ayahCount; id++) {
    final a = await repo.getAyah(id, false);
    ayahs.add([
      a.ayahId, a.juz, a.page, a.surahNumber, a.numberInSurah, a.text, //
      a.textPlain, a.uthmaniText, a.manzil, a.ruku, a.hizbQuarter, a.sajda,
      a.pageInSurah,
    ]);
  }
  final pages = <List<Object?>>[];
  for (var number = 1; number <= MushafConstants.pageCount; number++) {
    final p = await repo.getPage(number);
    pages.add([
      p.pageNumber, p.juzNumber, p.glyphText, //
      for (final b in p.surahs) ...[
        [b.surahNumber, b.glyph, b.start, b.end, b.hasBasmalah],
        for (final f in b.ayahs) [f.ayahId, f.start, f.end],
      ],
    ]);
  }
  return {
    'ayahs': hash(ayahs),
    'pages': hash(pages),
    'surahs': hash([
      for (final s in await repo.getAllSurahs())
        [
          s.number, s.glyph, s.hasBasmalah, s.nameArabic, s.nameEnglish, //
          s.startPage, s.revelationType?.name, s.englishNameTranslation,
          s.ayahCount,
        ],
    ]),
    'juzs': hash([
      for (final j in await repo.getJuzs())
        [
          j.number, j.glyph, j.startPage, j.startAyahId, j.endAyahId, //
          j.startSurahNumber, j.startAyahInSurah,
        ],
    ]),
    'hizbs': hash([
      for (final h in await repo.getHizbs())
        [
          h.number, h.startAyahId, h.endAyahId, h.startPage, //
          h.startSurahNumber, h.startAyahInSurah, h.startHizbQuarter,
          h.startAyahUthmaniText,
        ],
    ]),
    'basmalah': hash([
      [await repo.getBasmalah()],
    ]),
  };
}
