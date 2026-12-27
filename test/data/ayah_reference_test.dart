import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ids and references agree with the data for every verse', () async {
    for (var id = 1; id <= MushafConstants.ayahCount; id++) {
      final ayah = await BundledQuranRepository.shared.getAyah(id);
      final reference = AyahReference.fromId(id);
      expect(reference, ayah.position);
      expect(
        (reference.surah, reference.ayah),
        (ayah.surahNumber, ayah.numberInSurah),
      );
      expect(reference.id, id);
    }
  });

  test('ayahsInSurah agrees with the data', () async {
    var total = 0;
    for (final surah in await BundledQuranRepository.shared.getAllSurahs()) {
      expect(MushafConstants.ayahsInSurah(surah.number), surah.ayahCount);
      total += surah.ayahCount!;
    }
    expect(total, MushafConstants.ayahCount);
  });

  test('a verse that does not exist has no id', () {
    for (final (surah, ayah) in [(1, 8), (0, 1), (115, 1), (2, 0)]) {
      final reference = AyahReference(surah: surah, ayah: ayah);
      expect(reference.isValid, isFalse);
      expect(reference.id, isNull);
    }
  });

  test('order and edges', () {
    const last = AyahReference(surah: 1, ayah: 7);
    const next = AyahReference(surah: 2, ayah: 1);
    expect(last.isBefore(next), isTrue);
    expect(next.isBefore(last), isFalse);
    expect(last.isBefore(last), isFalse);
    expect(last.isBeforeOrEqual(last), isTrue);
    expect(last.isSurahEnd, isTrue);
    expect(next.isSurahStart, isTrue);
    expect('$next', '2:1');
  });
}
