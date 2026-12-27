import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

import '../support/quran_fingerprint.dart';

/// Fails a chosen number of times before it hands out the real files.
class FlakyBundle extends CachingAssetBundle {
  FlakyBundle(this.failures);

  int failures;
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    loads++;
    if (failures > 0) {
      failures--;
      throw FlutterError('no $key');
    }
    return rootBundle.load(key);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = BundledQuranRepository.shared;

  // Taken from the data of version 0.3.2. If this fails, the Quran data
  // changed. Find out why before you touch these values.
  test('the Quran data is unchanged', () async {
    expect(await quranFingerprint(repository), {
      'ayahs':
          '1ebb0b9f03d6ec1302f22558b96df2dbf8893f9ac540da4815857b6159ebd66f',
      'pages':
          '9de4805ebc6716ff93032c836eb035571a5d45ca893107cb6d6f78ef5f0f326c',
      'surahs':
          '5675c79386127e1bd4ca605c79ce81fc265bd80205e12df68788618e5128dc53',
      'juzs':
          'e8ef6f1fdeb78e70c9ece0c2fd3a45b19cae894d7afc770cd6c8b43d57e41c23',
      'hizbs':
          '10bbc22b6f94d3483409afe4b0efe8d0fd9c68efca151d5e88114ae2818a49cc',
      'basmalah':
          'e25c6d6d9e1214d0603e06130293c63054db24026b575db280310eee3edc3f1c',
    });
  });

  test('the glyphs are those of the source file', () async {
    final source =
        jsonDecode(File('assets/jsons/quran_full.json').readAsStringSync())
            as Map<String, dynamic>;
    var checked = 0;
    for (final page in (source['data'] as Map)['pages'] as List) {
      for (final aya in (page as Map)['ayas'] as List) {
        final id = (aya as Map)['id'] as int;
        if (id < 1 || aya['isSurahName'] == true || aya['isBasmala'] == true) {
          continue;
        }
        final glyphs = (aya['words'] as List)
            .join()
            .replaceAll('<br>', '\n')
            .replaceAll(RegExp('<[^>]*>'), '');
        final ayah = await repository.getAyah(id, false);
        expect(ayah.text, glyphs, reason: 'ayah $id');
        expect(ayah.page, page['index'], reason: 'ayah $id');
        checked++;
      }
    }
    expect(checked, MushafConstants.ayahCount);
  });

  test('every page holds its verses, whole and in order', () async {
    var next = 1;
    for (var number = 1; number <= MushafConstants.pageCount; number++) {
      final page = await repository.getPage(number);
      for (final block in page.surahs) {
        for (final fragment in block.ayahs) {
          final ayah = await repository.getAyah(fragment.ayahId, false);
          expect(fragment.ayahId, next++);
          expect(
            page.glyphText.substring(fragment.start, fragment.end),
            ayah.text,
          );
          expect(fragment.numberInSurah, ayah.numberInSurah);
          expect(fragment.spokenText, ayah.readableText);
          expect(ayah.surahNumber, block.surahNumber);
        }
      }
    }
    expect(next, MushafConstants.ayahCount + 1);
  });

  test('juz and hizb bounds follow each other and match the verses', () async {
    for (final (count, boundsOf, numberOf) in [
      (30, repository.juzAyahBounds, (Ayah ayah) => ayah.juz),
      (60, repository.hizbAyahBounds, (Ayah ayah) => ayah.hizb),
    ]) {
      expect(boundsOf(0), isNull);
      expect(boundsOf(count + 1), isNull);
      var next = 1;
      for (var number = 1; number <= count; number++) {
        final bounds = boundsOf(number)!;
        expect(bounds.startAyahId, next);
        next = bounds.endAyahId + 1;
        for (final id in [bounds.startAyahId, bounds.endAyahId]) {
          expect(numberOf(await repository.getAyah(id)), number);
        }
      }
      expect(next, MushafConstants.ayahCount + 1);
    }
  });

  test('juz 10 runs from 8:41 to 9:92', () async {
    final bounds = repository.juzAyahBounds(10)!;
    expect(
      (await repository.getAyah(bounds.startAyahId)).position.toString(),
      '8:41',
    );
    expect(
      (await repository.getAyah(bounds.endAyahId)).position.toString(),
      '9:92',
    );
  });

  test('numbers outside the Quran are refused', () async {
    for (final id in [0, 6237]) {
      await expectLater(repository.getAyah(id), throwsRangeError);
    }
    for (final page in [0, 605]) {
      await expectLater(repository.getPage(page), throwsRangeError);
      expect(repository.peekCachedPage(page), isNull);
    }
    await expectLater(repository.getAyahBySurah(1, 8), throwsArgumentError);
  });

  group('searchAyahs', () {
    test('finds as many verses as version 0.3.2', () async {
      for (final (query, count) in [
        ('الرحمن', 48),
        ('الله', 1746),
        ('موسى', 131),
        ('رحمة', 81),
      ]) {
        final found = await repository.searchAyahs(query, maxResults: 6236);
        expect(found, hasLength(count), reason: query);
      }
    });

    test('ignores vowel marks, and finds nothing for blanks', () async {
      expect(
        await repository.searchAyahs('ٱلرَّحْمَٰنِ'),
        await repository.searchAyahs('الرحمن'),
      );
      expect(await repository.searchAyahs('   '), isEmpty);
      expect(await repository.searchAyahs('zzzzzz'), isEmpty);
    });

    test('keeps to the limit and to the surah', () async {
      expect(await repository.searchAyahs('الله', maxResults: 2), hasLength(2));
      final inSurah = await repository.searchAyahs('الرحمن', surahNumber: 55);
      expect(inSurah, isNotEmpty);
      expect(inSurah.every((ayah) => ayah.surahNumber == 55), isTrue);
    });
  });

  group('loading', () {
    test('a failure is reported, and the next call tries again', () async {
      final repository = BundledQuranRepository(bundle: FlakyBundle(1));
      await expectLater(repository.ensureReady(), throwsFlutterError);
      expect(repository.isReady, isFalse);
      expect(repository.getBasmalahSync(), isNull);
      expect(await repository.getAllSurahs(), hasLength(114));
      expect(repository.isReady, isTrue);
    });

    test('readers that start together share one load', () async {
      final bundle = FlakyBundle(0);
      final repository = BundledQuranRepository(bundle: bundle);
      final ready = repository.ensureReady();
      final (surahs, page, basmalah) = await (
        repository.getAllSurahs(),
        repository.getPage(1),
        repository.getBasmalah(),
      ).wait;
      await ready;
      expect(surahs, hasLength(114));
      expect(page.surahs.single.ayahs, hasLength(7));
      expect(basmalah, isNotEmpty);
      expect(bundle.loads, 2);
    });
  });
}
