import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final repository = BundledQuranRepository.shared;

  Future<List<String>> search(String input) async => [
    for (final result in await searchQuran(repository, input))
      result.kind == QuranSearchKind.ayah
          ? '${result.ayah!.position}'
          : '${result.kind.name} ${result.number}',
  ];

  test('finds a verse by its numbers or its name', () async {
    for (final input in [
      '2:255',
      '2 255',
      '2/255',
      '٢:٢٥٥',
      '۲:۲۵۵',
      'البقرة ٢٥٥',
      'سورة البقرة 255',
      'Al-Baqarah 255',
      'al baqara 255',
      'surah baqarah 255',
    ]) {
      expect(await search(input), ['2:255'], reason: input);
    }
  });

  test('finds a verse of every surah by each of its names', () async {
    for (final surah in await repository.getAllSurahs()) {
      final arabic = surah.nameArabic!;
      for (final name in [
        arabic,
        arabic.split(' ').skip(1).join(' '),
        surah.nameEnglish!,
      ]) {
        expect(await search('$name 1'), ['${surah.number}:1'], reason: name);
        expect(
          (await search(name)).first,
          'surah ${surah.number}',
          reason: name,
        );
      }
    }
    for (final (input, verse) in [
      ('الحج 5', '22:5'),
      ('حج 5', '22:5'),
      ('ص ٥', '38:5'),
      ('ق 5', '50:5'),
      ('hajj 5', '22:5'),
      ('asr 1', '103:1'),
    ]) {
      expect(await search(input), [verse], reason: input);
    }
  });

  test('finds nothing where the Quran has no such verse', () async {
    for (final input in ['1:8', '115:1', 'الفاتحة 8', '2:0']) {
      expect(await search(input), isEmpty, reason: input);
    }
  });

  test('finds a division by its number', () async {
    for (final (input, found) in [
      ('juz 5', 'juz 5'),
      ('juz5', 'juz 5'),
      ('الجزء ٥', 'juz 5'),
      ('جزء 30', 'juz 30'),
      ('hizb 12', 'hizb 12'),
      ('الحزب ٦٠', 'hizb 60'),
      ('page 50', 'page 50'),
      ('صفحة ٥٠', 'page 50'),
    ]) {
      expect(await search(input), [found], reason: input);
    }
    for (final input in ['juz 31', 'hizb 61', 'page 605', 'juz 0']) {
      expect(await search(input), isEmpty, reason: input);
    }
  });

  test('a bare number offers every place with that number', () async {
    expect(await search('5'), ['surah 5', 'juz 5', 'hizb 5', 'page 5']);
    expect(await search('45'), ['surah 45', 'hizb 45', 'page 45']);
    expect(await search('300'), ['page 300']);
    expect(await search('700'), isEmpty);
  });

  test('a division carries the verse it opens with', () async {
    final result = (await searchQuran(repository, 'juz 21')).single;
    expect('${result.ayah!.position}', '29:46');
    expect(result.surah!.number, 29);
  });

  test('finds a surah by name or meaning', () async {
    for (final (input, surah) in [
      ('kahf', 18),
      ('Al-Kahf', 18),
      ('سورة الكهف', 18),
      ('surah yaseen', 36),
      ('the cow', 2),
    ]) {
      expect((await search(input)).first, 'surah $surah', reason: input);
    }
  });

  test('words that look like a place still search the text', () async {
    expect(await search('حزب الله'), containsAll(['5:56', '58:22']));
    expect(await search('سورة أنزلناها'), ['24:1']);
  });

  test('finds words with any marks, and leaves the text alone', () async {
    final results = await searchQuran(
      repository,
      'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ الحي',
    );
    expect(results.map((result) => '${result.ayah!.position}'), [
      '2:255',
      '3:2',
    ]);
    expect(results.first.ayah, await repository.getAyahBySurah(2, 255, false));
  });

  test('a riwayah can say which verse a typed number is', () async {
    AyahReference? warsh(AyahReference typed) => switch (typed) {
      // Warsh counts 2:1 and 2:2 of Hafs as one verse, so its 2:5 is 2:6.
      AyahReference(surah: 2, ayah: > 285) => null,
      AyahReference(surah: 2, :final ayah) => AyahReference(
        surah: 2,
        ayah: ayah + 1,
      ),
      _ => typed,
    };
    final results = await searchQuran(repository, '2:5', ayahOf: warsh);
    expect(results.single.number, 5);
    expect(results.single.ayah!.position.ayah, 6);
    expect(await searchQuran(repository, '2:286', ayahOf: warsh), isEmpty);
  });

  test('blank input finds nothing', () async {
    expect(await search('   '), isEmpty);
    expect(await search('zzzz'), isEmpty);
  });

  test('searchJuzs and searchHizbs find names and numbers', () async {
    final juzs = await repository.getJuzs();
    final hizbs = await repository.getHizbs();
    final surahs = await repository.getAllSurahs();
    expect(searchJuzs(juzs, '').length, 30);
    expect(searchJuzs(juzs, '30').single.number, 30);
    expect(searchJuzs(juzs, 'الثلاثون').map((juz) => juz.number), contains(30));
    expect(searchHizbs(hizbs, '').length, 60);
    expect(searchHizbs(hizbs, '7').first.number, 7);
    final byName = searchHizbs(hizbs, 'البقرة', surahs: surahs);
    expect(byName, isNotEmpty);
    expect(byName.every((hizb) => hizb.startSurahNumber == 2), isTrue);
  });
}
