import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/data/hive/hive_box_manager.dart';
import 'package:mushaf_reader/src/data/repository/hive_quran_repo.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mushaf_audit_');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
  });
  tearDown(() async {
    await TestWidgetsFlutterBinding.instance.runAsync(() async {
      await Hive.close();
      HiveQuranRepository.instance.closeAll();
      HiveBoxManager.instance.closeAll();
      // Audit tests are outside test/ to keep default regression runs unchanged.
      // ignore: invalid_use_of_visible_for_testing_member
      Hive.resetAdapters();
      await dir.delete(recursive: true);
    });
  });
  test('concurrent data access awaits repository initialization', () async {
    final gate = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async {
            await gate.future;
            return dir.path;
          },
        );
    final repo = HiveQuranRepository.acquire();
    final ready = repo.ensureReady();
    final read = repo.getAllSurahs();
    var finished = false;
    unawaited(read.then((_) => finished = true));
    await Future<void>.delayed(Duration.zero);
    final prematurelyFinished = finished;
    gate.complete();
    await ready;
    await read;
    expect(prematurelyFinished, isFalse);
  });
  test(
    'sync basmalah lookup does not bypass metadata initialization',
    () async {
      await HiveBoxManager.instance.init();
      final repo = HiveQuranRepository.acquire();
      expect(repo.getBasmalahSync(), isNotEmpty);
      await repo.ensureReady();
      expect(await repo.getAllSurahs(), hasLength(114));
    },
  );
  testWidgets('internally owned reader synchronizes page mode', (tester) async {
    await tester.runAsync(() async {
      await MushafReaderLibrary.ensureInitialized();
      await HiveQuranRepository.instance.ensureReady();
      for (var page = 1; page <= 10; page++) {
        await HiveQuranRepository.instance.getPage(page);
      }
    });
    await tester.pumpWidget(
      const MaterialApp(home: MushafReader(initialPage: 3)),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      const MaterialApp(
        home: MushafReader(initialPage: 3, pagesPerViewport: 2),
      ),
    );
    await tester.pumpAndSettle();
    final page = tester.widget<MushafPage>(find.byType(MushafPage).first);
    final mode = page.controller!.pagesPerViewport;
    await tester.pumpWidget(const SizedBox());
    expect(mode, 2);
  });
}
