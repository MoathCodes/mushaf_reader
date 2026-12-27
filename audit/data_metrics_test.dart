// Host-side integrity checks and diagnostic timings, not mobile benchmarks.
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mushaf_reader/src/data/repository/hive_quran_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all bundled pages and ayahs are readable', () async {
    final dir = Directory.systemTemp.createTempSync('mushaf_metrics_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    final repo = HiveQuranRepository.acquire();
    final init = Stopwatch()..start();
    await repo.ensureReady();
    init.stop();
    final pageTimes = <int>[];
    final seen = <int>{};
    for (var number = 1; number <= 604; number++) {
      final watch = Stopwatch()..start();
      final page = await repo.getPage(number);
      watch.stop();
      pageTimes.add(watch.elapsedMicroseconds);
      expect(page.glyphText, isNotEmpty, reason: 'page $number');
      expect(page.surahs, isNotEmpty, reason: 'page $number');
      for (final block in page.surahs) {
        for (final fragment in block.ayahs) {
          expect(fragment.start, greaterThanOrEqualTo(0));
          expect(fragment.end, lessThanOrEqualTo(page.glyphText.length));
          expect(fragment.end, greaterThan(fragment.start));
          seen.add(fragment.ayahId);
        }
      }
    }
    expect(seen, hasLength(6236));
    for (var id = 1; id <= 6236; id++) {
      final ayah = await repo.getAyah(id);
      expect(ayah.uthmaniText, isNotEmpty, reason: 'uthmani text $id');
      expect(ayah.textPlain, isNotEmpty, reason: 'plain text $id');
    }
    pageTimes.sort();
    // ignore: avoid_print
    print(
      'HOST METRICS init=${init.elapsedMilliseconds}ms page build p50=${pageTimes[302]}us p95=${pageTimes[573]}us max=${pageTimes.last}us',
    );
    for (final query in ['الله', 'الرحمن', 'xyz-no-match']) {
      final watch = Stopwatch()..start();
      final matches = await repo.searchAyahs(query);
      watch.stop();
      // ignore: avoid_print
      print(
        'HOST SEARCH $query: ${watch.elapsedMicroseconds}us, ${matches.length} results',
      );
    }
    await Hive.close();
    repo.closeAll();
    await dir.delete(recursive: true);
  });
}
