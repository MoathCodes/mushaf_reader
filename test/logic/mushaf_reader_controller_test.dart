import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

import '../test_utils.dart';

/// Fails until [works] is set.
class BrokenRepository extends MockQuranRepository {
  bool works = false;

  @override
  Future<void> ensureReady() async {
    if (!works) throw PlatformException(code: 'broken');
  }

  @override
  String? getBasmalahSync() => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MushafReaderController create({
    int initialPage = 1,
    int pagesPerViewport = 1,
    IQuranRepository? repository,
  }) {
    final controller = MushafReaderController(
      initialPage: initialPage,
      pagesPerViewport: pagesPerViewport,
      repository: repository,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  setUpAll(MushafReaderLibrary.ensureInitialized);

  group('loading', () {
    test('is over at once when the data is there', () {
      final controller = create(initialPage: 50);
      expect(controller.isInitialized, isTrue);
      expect(controller.currentPageInfo!.pageNumber, 50);
      expect(controller.getSurahSync(2)!.nameEnglish, isNotNull);
      expect(controller.getJuzSync(30), isNotNull);
      expect(controller.getSurahSync(115), isNull);
      expect(controller.getJuzSync(31), isNull);
    });

    test('waits for a repository that is not ready', () async {
      final controller = create(repository: MockQuranRepository());
      expect(controller.isInitialized, isFalse);
      await controller.ensureReady();
      expect(controller.isInitialized, isTrue);
      expect(controller.currentPageInfo!.pageNumber, 1);
    });

    test('reports a failure, and the next call tries again', () async {
      final repository = BrokenRepository();
      final controller = create(repository: repository);
      await expectLater(controller.ensureReady(), throwsA(anything));
      expect(controller.isInitialized, isFalse);
      repository.works = true;
      await controller.ensureReady();
      expect(controller.isInitialized, isTrue);
    });
  });

  group('page', () {
    test('turns one page, and stops at both ends', () {
      final controller = create();
      controller.previousPage();
      expect(controller.currentPage, 1);
      controller.nextPage();
      expect(controller.currentPage, 2);
      controller.jumpToPage(604);
      controller.nextPage();
      expect(controller.currentPage, 604);
      controller
        ..jumpToPage(0)
        ..jumpToPage(605);
      expect(controller.currentPage, 604);
    });

    test('turns two pages in a spread', () {
      final controller = create(initialPage: 4, pagesPerViewport: 2);
      expect(controller.currentPages, (3, 4));
      controller.nextPage();
      expect(controller.currentPages, (5, 6));
      controller.jumpToPage(604);
      expect(controller.currentPages, (603, 604));
    });

    test('details describe the pages on screen', () {
      final controller = create(initialPage: 4, pagesPerViewport: 2);
      final (first, second) = controller.currentPagesInfo;
      expect(controller.currentPageInfo, first);
      expect((first!.pageNumber, second!.pageNumber), (3, 4));
      controller.pagesPerViewport = 1;
      expect(controller.currentPages, (3, null));
      expect(controller.currentPagesInfo.$2, isNull);
    });

    test('goes to a verse, surah, juz and hizb', () async {
      final controller = create();
      await controller.jumpToAyah(262, select: true);
      expect((controller.currentPage, controller.selectedAyahId), (42, 262));
      await controller.jumpToSurah(18);
      expect(controller.currentPage, 293);
      await controller.jumpToJuz(30);
      expect(controller.currentPage, 582);
      await controller.jumpToHizb(1);
      expect(controller.currentPage, 1);
    });

    test('tells page listeners about pages only', () {
      final controller = create();
      var pages = 0;
      var selections = 0;
      var all = 0;
      controller.page.addListener(() => pages++);
      controller.selection.addListener(() => selections++);
      controller.addListener(() => all++);
      controller.jumpToPage(9);
      controller.selectAyah(5);
      controller.selectAyah(5);
      expect((pages, selections, all), (1, 1, 2));
    });
  });

  group('verse by verse', () {
    test('starts on the page, then follows the text', () async {
      final controller = create(initialPage: 2);
      expect((await controller.selectNextAyah())!.position.toString(), '2:1');
      expect((await controller.selectNextAyah())!.position.toString(), '2:2');
      expect(
        (await controller.selectPreviousAyah())!.position.toString(),
        '2:1',
      );
      expect(
        (await controller.selectPreviousAyah())!.position.toString(),
        '1:7',
      );
      expect(controller.currentPage, 1);
    });

    test('stops at both ends of the Quran', () async {
      final controller = create()..selectAyah(1);
      expect(await controller.selectPreviousAyah(), isNull);
      controller.selectAyah(6236);
      expect(await controller.selectNextAyah(), isNull);
      expect(controller.selectedAyahId, 6236);
    });

    test('gives way to a newer choice', () async {
      final controller = create()..selectAyah(10);
      final step = controller.selectNextAyah();
      controller.selectAyah(500);
      expect(await step, isNull);
      expect(controller.selectedAyahId, 500);
    });

    test('refuses a verse that does not exist', () {
      expect(() => create().selectAyah(6237), throwsRangeError);
    });
  });

  test('looks up the division of a verse', () async {
    final controller = create();
    for (final id in [1, 148, 149, 1200, 6236]) {
      final ayah = await controller.getAyah(id);
      expect(controller.juzNumberForAyah(id), ayah.juz);
      expect(controller.hizbNumberForAyah(id), ayah.hizb);
    }
    expect((await controller.getPageInfo(604)).hizbNumber, 60);
  });

  test('getAyahOrNull accepts numbers from elsewhere', () async {
    final controller = create();
    expect(
      (await controller.getAyahOrNull(
        const AyahReference(surah: 2, ayah: 255),
      ))!.ayahId,
      262,
    );
    expect(
      await controller.getAyahOrNull(const AyahReference(surah: 1, ayah: 8)),
      isNull,
    );
  });

  test('answers that arrive after dispose are dropped', () async {
    final controller = MushafReaderController(
      repository: MockQuranRepository(),
    );
    final jump = controller.jumpToAyah(1, select: true);
    controller.dispose();
    await jump;
    await controller.ensureReady();
  });
}
