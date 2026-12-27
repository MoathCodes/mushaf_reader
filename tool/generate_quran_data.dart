// ignore_for_file: avoid_print
/// Builds the two data files the package ships, from the JSON sources.
///
/// Run with `dart run tool/generate_quran_data.dart` from the package root.
///
/// - `assets/quran/index.json`: surahs, juzs, hizbs and the basmalah glyph.
/// - `assets/quran/ayahs.tsv`: one line per ayah, line 1 is ayah id 1.
///   The columns are listed in `quran_data.dart`, which reads them.
///
/// Nothing is written unless every check passes. After running it,
/// `flutter test test/data/quran_data_test.dart` compares the result with the
/// recorded fingerprint, so an accidental change to the text cannot pass.
library;

import 'dart:convert';
import 'dart:io';

import 'data/surah_metadata.dart';

void main() {
  Map<String, dynamic> readData(String name) =>
      (jsonDecode(File('assets/jsons/$name').readAsStringSync())
              as Map<String, dynamic>)['data']
          as Map<String, dynamic>;

  final quran = readData('quran.json');
  final surahs = (quran['surahs'] as List).cast<Map<String, dynamic>>();
  final glyphs = _glyphsByAyah(readData('quran_full.json'));

  final lines = <String>[];
  final juzStarts = <int, int>{};
  final juzEnds = <int, int>{};
  final hizbStarts = <int, int>{};
  final hizbEnds = <int, int>{};
  var lastPage = 1;

  for (final surah in surahs) {
    for (final ayah in (surah['ayahs'] as List).cast<Map<String, dynamic>>()) {
      final id = ayah['number'] as int;
      final page = ayah['page'] as int;
      final quarter = ayah['hizbQuarter'] as int;
      final sajda = ayah['sajda'];
      _check(id == lines.length + 1, 'ayah ids must run 1, 2, 3… (at $id)');
      _check(page == lastPage || page == lastPage + 1, 'page order at $id');
      lastPage = page;

      final columns = <Object>[
        page,
        ayah['juz'] as int,
        surah['number'] as int,
        ayah['numberInSurah'] as int,
        ayah['manzil'] as int,
        ayah['ruku'] as int,
        quarter,
        // `sajda` is false, or an object that describes the prostration.
        if (sajda is bool ? sajda : sajda != null) 1 else 0,
        ayah['pageInSurah'] as int,
        glyphs[id]!,
        ayah['text'] as String,
        ayah['aya_text_emlaey'] as String,
      ];
      for (final text in columns.whereType<String>()) {
        _check(text.isNotEmpty, 'empty text at ayah $id');
        _check(!text.contains(RegExp(r'[\t|\r]')), 'reserved char at $id');
      }
      _check(!'${columns[10]}${columns[11]}'.contains('\n'), 'line at $id');
      // A line break inside the glyph text is stored as `|`.
      lines.add(columns.join('\t').replaceAll('\n', '|'));

      final juz = ayah['juz'] as int;
      juzStarts.putIfAbsent(juz, () => id);
      juzEnds[juz] = id;
      final hizb = (quarter - 1) ~/ 4 + 1;
      hizbStarts.putIfAbsent(hizb, () => id);
      hizbEnds[hizb] = id;
    }
  }
  _check(lines.length == 6236, 'found ${lines.length} ayahs');
  _check(lastPage == 604, 'last page is $lastPage');
  _check(surahs.length == 114 && surahMetadata.length == 114, 'surahs');
  _check(juzStarts.length == 30 && hizbStarts.length == 60, 'divisions');

  final index = {
    // Stored right to left as code points in the source.
    'basmalah': (quran['basmalah'] as List).reversed
        .map((code) => _glyph(code as String))
        .join(),
    'surahs': [
      for (final (i, surah) in surahs.indexed)
        {
          'number': surah['number'],
          'glyph': _glyph(surah['code_v4'] as String),
          'hasBasmalah': surah['hasBasmallah'],
          'nameArabic': surahMetadata[i]['nameArabic'],
          'nameEnglish': surahMetadata[i]['nameEnglish'],
          'startPage': surahMetadata[i]['startPage'],
          'revelationType': (surah['revelationType'] as String).toLowerCase(),
          'englishNameTranslation': surah['englishNameTranslation'],
          'ayahCount': (surah['ayahs'] as List).length,
        },
    ],
    'juzs': [
      for (final juz in (quran['juzs'] as List).cast<Map<String, dynamic>>())
        {
          'glyph': _glyph(juz['code_v4'] as String),
          'startAyahId': juzStarts[juz['number']],
          'endAyahId': juzEnds[juz['number']],
        },
    ],
    'hizbs': [
      for (var hizb = 1; hizb <= 60; hizb++)
        {'startAyahId': hizbStarts[hizb], 'endAyahId': hizbEnds[hizb]},
    ],
  };

  final output = Directory('assets/quran')..createSync(recursive: true);
  File('${output.path}/ayahs.tsv').writeAsStringSync('${lines.join('\n')}\n');
  File('${output.path}/index.json').writeAsStringSync(jsonEncode(index));
  for (final file in output.listSync().whereType<File>()) {
    print('${file.path}: ${(file.lengthSync() / 1024).round()} KB');
  }
}

/// Page-font glyphs per ayah id, built from the source's word list.
Map<int, String> _glyphsByAyah(Map<String, dynamic> data) {
  final glyphs = <int, String>{};
  for (final page in (data['pages'] as List).cast<Map<String, dynamic>>()) {
    for (final entry in (page['ayas'] as List).cast<Map<String, dynamic>>()) {
      // Negative ids are surah names and basmalahs.
      if ((entry['id'] as int) < 1) continue;
      if (entry['isSurahName'] == true || entry['isBasmala'] == true) continue;
      glyphs[entry['id'] as int] = (entry['words'] as List)
          .join()
          .replaceAll('<br>', '\n')
          .replaceAll(RegExp('</?span[^>]*>'), '');
    }
  }
  return glyphs;
}

String _glyph(String codePoint) =>
    String.fromCharCode(int.parse(codePoint.replaceFirst('U+', ''), radix: 16));

void _check(bool ok, String message) {
  if (!ok) throw StateError(message);
}
