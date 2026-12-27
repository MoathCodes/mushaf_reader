import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';

import '../test_utils.dart';

class BrokenRepository extends MockQuranRepository {
  bool works = false;

  @override
  Future<void> ensureReady() async {
    if (!works) throw PlatformException(code: 'broken');
  }

  @override
  String? getBasmalahSync() => null;
}

Widget app(Widget child, {Size? size}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(width: size?.width, height: size?.height, child: child),
    ),
  ),
);

/// Pages in the middle of the view.
List<int> visiblePages(WidgetTester tester) {
  final view = tester.getRect(find.byType(PageView)).deflate(1);
  return [
    for (final page in tester.widgetList<MushafPage>(find.byType(MushafPage)))
      if (tester.getRect(find.byWidget(page)).overlaps(view)) page.page,
  ]..sort();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(MushafReaderLibrary.ensureInitialized);

  MushafReaderController create({
    int initialPage = 1,
    int pagesPerViewport = 1,
  }) {
    final controller = MushafReaderController(
      initialPage: initialPage,
      pagesPerViewport: pagesPerViewport,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  /// Everything the reader tells its host.
  ({MushafReader widget, List<String> log}) logging({
    MushafReaderController? controller,
    int pagesPerViewport = 1,
  }) {
    final log = <String>[];
    return (
      log: log,
      widget: MushafReader(
        controller: controller,
        pagesPerViewport: pagesPerViewport,
        onPageNumberChanged: (page) => log.add('page $page'),
        onPageChanged: (info) => log.add('info ${info.pageNumber}'),
        onSpreadPageNumbersChanged: (pages) => log.add('spread $pages'),
        onSpreadChanged: (info) =>
            log.add('infos ${info.$1.pageNumber} ${info.$2?.pageNumber}'),
        onPageSettled: (page) => log.add('settled $page'),
      ),
    );
  }

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.fling(find.byType(PageView), Offset(dx, 0), 1500);
    await tester.pumpAndSettle();
  }

  group('a reader that is shown again', () {
    // The page the controller began with, far beyond the 302 spreads, and the
    // page the user reads now.
    const first = 445;
    const reading = 51;

    testWidgets('starts on the page the user reads', (tester) async {
      final controller = create(initialPage: first);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      controller.jumpToPage(reading);
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(const SizedBox()));

      final (:widget, :log) = logging(controller: controller);
      await tester.pumpWidget(app(widget));
      expect(visiblePages(tester), [reading], reason: 'the very first frame');
      await tester.pumpAndSettle();
      expect(visiblePages(tester), [reading]);
      expect(log, isEmpty);
    });

    for (final (name, keyed) in [('kept', false), ('new', true)]) {
      testWidgets('keeps the page with two pages, in a $name reader', (
        tester,
      ) async {
        final controller = create(initialPage: first);
        final log = <String>[];
        Widget reader(int pages) => app(
          MushafReader(
            key: keyed ? ValueKey(pages) : null,
            controller: controller,
            pagesPerViewport: pages,
            onPageSettled: (page) => log.add('settled $page'),
          ),
        );
        await tester.pumpWidget(reader(1));
        controller.jumpToPage(reading);
        await tester.pumpAndSettle();
        log.clear();

        await tester.pumpWidget(reader(2));
        expect(visiblePages(tester), [reading, reading + 1]);
        await tester.pumpAndSettle();
        expect(visiblePages(tester), [reading, reading + 1]);
        expect(controller.currentPages, (reading, reading + 1));

        await tester.pumpWidget(reader(1));
        await tester.pumpAndSettle();
        expect(visiblePages(tester), [reading]);
        expect(controller.currentPage, reading);
        expect(log, isEmpty);
      });
    }
  });

  group('turning pages', () {
    testWidgets('a swipe goes to the next page and reports it once', (
      tester,
    ) async {
      final controller = create(initialPage: 50);
      final (:widget, :log) = logging(controller: controller);
      await tester.pumpWidget(app(widget));
      expect(visiblePages(tester), [50]);
      await swipe(tester, 400);
      expect(visiblePages(tester), [51]);
      expect(controller.currentPage, 51);
      expect(log, ['page 51', 'info 51', 'settled 51']);
      await swipe(tester, -400);
      expect(visiblePages(tester), [50]);
    });

    testWidgets('so does the controller, with and without a slide', (
      tester,
    ) async {
      final controller = create(initialPage: 50);
      final (:widget, :log) = logging(controller: controller);
      await tester.pumpWidget(app(widget));
      controller.jumpToPage(300);
      await tester.pumpAndSettle();
      expect(visiblePages(tester), [300]);
      unawaited(controller.nextPage(animate: true));
      await tester.pumpAndSettle();
      expect(visiblePages(tester), [301]);
      unawaited(controller.animateToPage(310));
      await tester.pumpAndSettle();
      expect(visiblePages(tester), [310]);
      expect(log.where((entry) => entry.startsWith('page')), [
        'page 300',
        'page 301',
        'page 310',
      ]);
      expect(log.where((entry) => entry.startsWith('settled')), [
        'settled 300',
        'settled 301',
        'settled 310',
      ]);
    });

    testWidgets('fast steps add up', (tester) async {
      final controller = create(initialPage: 10);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      for (var i = 0; i < 4; i++) {
        unawaited(controller.nextPage(animate: true));
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      expect(controller.currentPage, 14);
      expect(visiblePages(tester), [14]);
    });

    testWidgets('a screen reader can turn pages', (tester) async {
      final handle = tester.ensureSemantics();
      final controller = create(initialPage: 50);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      final scrollable = find.semantics.scrollable(axis: Axis.horizontal);
      tester.semantics.performAction(scrollable, SemanticsAction.scrollRight);
      await tester.pumpAndSettle();
      expect(controller.currentPage, 51);
      expect(visiblePages(tester), [51]);
      handle.dispose();
    });

    testWidgets('a host may move the page view itself', (tester) async {
      final view = PageController(initialPage: 49);
      addTearDown(view.dispose);
      final controller = MushafReaderController(
        initialPage: 50,
        pageController: view,
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      unawaited(
        view.animateToPage(
          52,
          duration: const Duration(milliseconds: 200),
          curve: Curves.linear,
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.currentPage, 53);
      expect(visiblePages(tester), [53]);
    });

    testWidgets('only neighbours stay in memory', (tester) async {
      final controller = create(initialPage: 100);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      for (var i = 0; i < 12; i++) {
        await swipe(tester, 400);
      }
      expect(controller.currentPage, 112);
      final built = tester
          .widgetList<MushafPage>(find.byType(MushafPage, skipOffstage: false))
          .map((page) => page.page);
      expect(built, everyElement(inInclusiveRange(111, 113)));
    });
  });

  group('the page on screen survives', () {
    for (final pagesPerViewport in [1, 2]) {
      testWidgets('a new size, with $pagesPerViewport page(s)', (tester) async {
        final controller = create(
          initialPage: 51,
          pagesPerViewport: pagesPerViewport,
        );
        final (:widget, :log) = logging(
          controller: controller,
          pagesPerViewport: pagesPerViewport,
        );
        for (final width in [800.0, 420.0, 0.0, 300.0, 790.0]) {
          await tester.pumpWidget(app(widget, size: Size(width, 500)));
          await tester.pumpAndSettle();
          if (width > 0) expect(visiblePages(tester), contains(51));
        }
        expect(controller.currentPage, 51);
        expect(log, isEmpty);
      });
    }

    testWidgets('a jump while the reader is not on screen', (tester) async {
      final controller = create(initialPage: 50);
      final reader = app(MushafReader(controller: controller));
      await tester.pumpWidget(reader);
      await tester.pumpWidget(app(const SizedBox()));
      controller.jumpToPage(400);
      await tester.pumpWidget(reader);
      await tester.pumpAndSettle();
      expect(controller.currentPage, 400);
      expect(visiblePages(tester), [400]);
    });

    testWidgets('a rebuilt reader', (tester) async {
      final controller = create(initialPage: 50);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      await swipe(tester, 400);
      await tester.pumpWidget(
        app(MushafReader(key: UniqueKey(), controller: controller)),
      );
      await tester.pumpAndSettle();
      expect(visiblePages(tester), [51]);
    });

    for (final own in [true, false]) {
      testWidgets(
        'a change between one and two pages, ${own ? 'own' : 'given'} '
        'controller',
        (tester) async {
          final controller = own ? null : create(initialPage: 500);
          Widget reader(int count) => app(
            MushafReader(
              controller: controller,
              initialPage: 500,
              pagesPerViewport: count,
            ),
          );
          await tester.pumpWidget(reader(1));
          await tester.pumpAndSettle();
          expect(visiblePages(tester), [500]);
          await tester.pumpWidget(reader(2));
          await tester.pumpAndSettle();
          expect(visiblePages(tester), [499, 500]);
          await swipe(tester, 400);
          expect(visiblePages(tester), [501, 502]);
          await tester.pumpWidget(reader(1));
          await tester.pumpAndSettle();
          expect(visiblePages(tester), [501]);
        },
      );
    }
  });

  testWidgets('a spread reports both pages', (tester) async {
    final (:widget, :log) = logging(pagesPerViewport: 2);
    await tester.pumpWidget(app(widget));
    await tester.pumpAndSettle();
    await swipe(tester, 400);
    expect(log, ['spread (3, 4)', 'infos 3 4', 'settled 3']);
  });

  testWidgets('a new controller takes over', (tester) async {
    final first = create(initialPage: 10);
    final second = create(initialPage: 30);
    final (:widget, log: _) = logging(controller: first);
    await tester.pumpWidget(app(widget));
    final (widget: replacement, :log) = logging(controller: second);
    await tester.pumpWidget(app(replacement));
    await tester.pumpAndSettle();
    expect(visiblePages(tester), [30]);
    first.jumpToPage(200);
    await tester.pumpAndSettle();
    expect((visiblePages(tester).single, log.length), (30, 0));
    unawaited(second.nextPage());
    await tester.pumpAndSettle();
    expect(visiblePages(tester), [31]);

    // Back to the reader's own controller, on the same page.
    await tester.pumpWidget(app(const MushafReader()));
    await tester.pumpAndSettle();
    expect(visiblePages(tester), [31]);
  });

  testWidgets('a tap and a long press give the whole verse', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      app(
        MushafReader(
          onAyahTap: (ayah) => calls.add('tap ${ayah.position}'),
          onAyahLongPress: (ayah) => calls.add('press ${ayah.position}'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final verse = tester.getCenter(find.byType(PageAyahWidget).first);
    await tester.tapAt(verse);
    await tester.longPressAt(verse);
    await tester.pump();
    expect(calls, hasLength(2));
    expect(calls[0], startsWith('tap 1:'));
    expect(calls[1], startsWith('press 1:'));
  });

  testWidgets('a failed start says so, and the button tries again', (
    tester,
  ) async {
    final repository = BrokenRepository();
    final controller = MushafReaderController(repository: repository);
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(MushafReader(controller: controller)));
    await tester.pump();
    expect(tester.takeException(), isA<PlatformException>());
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isA<PlatformException>());
    expect(find.byType(MushafErrorView), findsOneWidget);
    repository.works = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(MushafErrorView), findsNothing);
    expect(visiblePages(tester), [1]);
  });

  group('a touch that stops a slide', () {
    for (final (from, to) in [(50, 51), (50, 60), (60, 50)]) {
      testWidgets('from $from to $to leaves the right page number', (
        tester,
      ) async {
        final controller = create(initialPage: from);
        final (:widget, :log) = logging(controller: controller);
        await tester.pumpWidget(app(widget));
        unawaited(controller.animateToPage(to));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 90));
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PageView)),
        );
        await tester.pump();
        expect(log.where((entry) => entry.startsWith('settled')), isEmpty);
        await finger.up();
        await tester.pumpAndSettle();
        expect(visiblePages(tester), [controller.currentPage]);
        expect(controller.currentPage, isNot(to));
        final settled = log.where((entry) => entry.startsWith('settled'));
        expect(settled, [
          if (controller.currentPage != from)
            'settled ${controller.currentPage}',
        ]);
        await controller.nextPage();
        await tester.pumpAndSettle();
        expect(visiblePages(tester), [controller.currentPage]);
      });
    }

    testWidgets('unless a second slide to the same page took over', (
      tester,
    ) async {
      final controller = create(initialPage: 50);
      await tester.pumpWidget(app(MushafReader(controller: controller)));
      unawaited(controller.animateToPage(51));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      unawaited(controller.animateToPage(51));
      await tester.pumpAndSettle();
      expect(controller.currentPage, 51);
      expect(visiblePages(tester), [51]);
    });
  });

  group('zoom', () {
    Future<MushafReaderController> open(WidgetTester tester) async {
      final controller = create(initialPage: 50);
      await tester.pumpWidget(
        app(MushafReader(controller: controller), size: const Size(700, 500)),
      );
      Focus.of(tester.element(find.byType(PageView))).requestFocus();
      await tester.pump();
      return controller;
    }

    testWidgets('by keyboard moves in steps, stops, and resets', (
      tester,
    ) async {
      final controller = await open(tester);
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(key);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pump();
      }

      final page = find.byType(PageNumberWidget);
      final normal = tester.getSize(page);
      final before = tester.getRect(find.byType(PageAyahWidget)).width;
      await press(LogicalKeyboardKey.equal);
      expect(
        controller.sessionReadingBoost.value,
        1 + MushafScale.readingBoostStep,
      );
      expect(
        tester.getRect(find.byType(PageAyahWidget)).width,
        greaterThan(before),
      );
      for (var i = 0; i < 9; i++) {
        await press(LogicalKeyboardKey.equal);
      }
      expect(
        controller.sessionReadingBoost.value,
        MushafScale.defaultMaxReadingBoost,
      );
      await press(LogicalKeyboardKey.digit0);
      expect(controller.sessionReadingBoost.value, isNull);
      expect(tester.getSize(page), normal);
      for (var i = 0; i < 9; i++) {
        await press(LogicalKeyboardKey.minus);
      }
      expect(
        controller.sessionReadingBoost.value,
        MushafScale.defaultMinReadingBoost,
      );
    });

    testWidgets('by pinch follows the fingers in a browser', (tester) async {
      final controller = await open(tester);
      final pointer = TestPointer(1, PointerDeviceKind.trackpad)
        ..hover(tester.getCenter(find.byType(PageView)));
      for (final scale in [1.0, 1.05, 1.1]) {
        await tester.sendEventToBinding(pointer.scale(scale));
      }
      expect(controller.sessionReadingBoost.value, closeTo(1.1, 1e-9));
    });

    testWidgets('by Ctrl and wheel works both ways, and a wheel scrolls', (
      tester,
    ) async {
      final controller = await open(tester);
      final pointer = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(tester.getCenter(find.byType(PageView)));
      Future<void> wheel(double dy) async {
        await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
        await tester.pump();
      }

      double top() => tester.getRect(find.byType(PageAyahWidget)).top;

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      for (var i = 0; i < 9; i++) {
        await wheel(-80);
      }
      expect(
        controller.sessionReadingBoost.value,
        MushafScale.defaultMaxReadingBoost,
      );
      final enlarged = top();
      await wheel(80);
      expect(
        controller.sessionReadingBoost.value,
        lessThan(MushafScale.defaultMaxReadingBoost),
      );
      await wheel(-80);
      expect(top(), enlarged);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await wheel(80);
      expect(
        controller.sessionReadingBoost.value,
        MushafScale.defaultMaxReadingBoost,
      );
      expect(top(), lessThan(enlarged));
    });

    testWidgets('by pinch works on a desktop trackpad', (tester) async {
      final controller = await open(tester);
      final center = tester.getCenter(find.byType(PageView));
      final fingers = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      await fingers.panZoomStart(center);
      await fingers.panZoomUpdate(center, pan: const Offset(0, 5));
      expect(controller.sessionReadingBoost.value, isNull);
      await fingers.panZoomUpdate(center, scale: 1.1);
      expect(controller.sessionReadingBoost.value, closeTo(1.1, 1e-9));
      await fingers.panZoomUpdate(center, scale: 0.9);
      expect(controller.sessionReadingBoost.value, closeTo(0.9, 1e-9));
      await fingers.panZoomEnd();
      await tester.pumpAndSettle();
      expect(controller.currentPage, 50);
    });

    testWidgets('gives way to a new zoom from the host', (tester) async {
      final controller = await open(tester);
      controller.sessionReadingBoost.value = 1.1;
      await tester.pumpWidget(
        app(
          MushafReader(
            controller: controller,
            style: const MushafStyle(scale: MushafScale(readingBoost: 0.9)),
          ),
          size: const Size(700, 500),
        ),
      );
      await tester.pump();
      expect(controller.sessionReadingBoost.value, isNull);
      expect(
        tester
            .widget<MushafPage>(find.byType(MushafPage))
            .style!
            .scale
            .readingBoost,
        0.9,
      );
    });
  });
}
