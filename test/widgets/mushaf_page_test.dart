import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';

import '../support/fonts.dart';
import '../test_utils.dart';

/// Fails for the first [failures] requests.
class FailingRepository extends MockQuranRepository {
  FailingRepository(this.failures);

  int failures;

  void _fail() {
    if (failures-- > 0) throw PlatformException(code: 'broken');
  }

  @override
  Future<QuranPage> getPage(int page) async {
    _fail();
    return super.getPage(page);
  }

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) async {
    _fail();
    return super.getAyah(ayahId, removeNewLines);
  }
}

Widget app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await MushafReaderLibrary.ensureInitialized();
    await loadMushafFonts([1, 2, 3, 507, 604]);
  });

  int? highlighted(WidgetTester tester) => tester
      .widget<PageAyahWidget>(find.byType(PageAyahWidget).first)
      .selectedAyahId;

  testWidgets('shows a whole page', (tester) async {
    await tester.pumpWidget(app(const MushafPage(page: 1)));
    expect(find.byType(PageAyahWidget), findsOneWidget);
    expect(find.byType(PageNumberWidget), findsOneWidget);
    expect(find.byType(JuzWidget), findsOneWidget);
    expect(find.byType(SurahHeaderWidget), findsOneWidget);
  });

  testWidgets('a tap highlights a verse, and a second one clears it', (
    tester,
  ) async {
    final controller = MushafReaderController();
    addTearDown(controller.dispose);
    for (final page in [
      const MushafPage(page: 604),
      MushafPage(key: UniqueKey(), page: 604, controller: controller),
    ]) {
      await tester.pumpWidget(app(page));
      final verse = tester.getCenter(find.byType(PageAyahWidget).first);
      await tester.tapAt(verse);
      await tester.pump();
      expect(highlighted(tester), 6225);
      await tester.tapAt(verse);
      await tester.pump();
      expect(highlighted(tester), isNull);
    }
  });

  testWidgets('a host that takes the tap decides about the highlight', (
    tester,
  ) async {
    final taps = <int>[];
    final presses = <int>[];
    await tester.pumpWidget(
      app(
        MushafPage(
          page: 604,
          onAyahIdTap: taps.add,
          onAyahIdLongPress: presses.add,
        ),
      ),
    );
    final verse = tester.getCenter(find.byType(PageAyahWidget).first);
    await tester.tapAt(verse);
    await tester.longPressAt(verse);
    await tester.pump();
    expect(
      [taps, presses],
      [
        [6225],
        [6225],
      ],
    );
    expect(highlighted(tester), isNull);
  });

  testWidgets('switching the highlight off hides it', (tester) async {
    final controller = MushafReaderController()..selectAyah(1);
    addTearDown(controller.dispose);
    await tester.pumpWidget(app(MushafPage(page: 1, controller: controller)));
    expect(highlighted(tester), 1);
    await tester.pumpWidget(
      app(
        MushafPage(page: 1, controller: controller, enableAyahHighlight: false),
      ),
    );
    expect(highlighted(tester), isNull);
  });

  testWidgets('header controls report what was pressed', (tester) async {
    final calls = <String>[];
    await tester.pumpWidget(
      app(
        MushafPage(
          page: 2,
          onTapSurahName: (n) => calls.add('name $n'),
          onLongPressSurahName: (n) => calls.add('name long $n'),
          onTapJuz: (n) => calls.add('juz $n'),
          onLongPressJuz: (n) => calls.add('juz long $n'),
          onTapSurahHeader: (n) => calls.add('banner $n'),
          onLongPressSurahHeader: (n) => calls.add('banner long $n'),
        ),
      ),
    );
    for (final finder in [
      find.byType(SurahNameWidget).first,
      find.byType(JuzWidget),
      find.byType(SurahHeaderWidget),
    ]) {
      await tester.tap(finder);
      await tester.longPress(finder);
    }
    expect(calls, [
      'name 2', 'name long 2', 'juz 1', 'juz long 1', //
      'banner 2', 'banner long 2',
    ]);
  });

  group('text without a colour', () {
    (Color?, Color?) inks(WidgetTester tester) {
      final verses = tester.widget<PageAyahWidget>(
        find.byType(PageAyahWidget).first,
      );
      return (verses.style.color, verses.activeStyle!.color);
    }

    for (final (name, brightness, background, ink, highlighted) in [
      ('light app', Brightness.light, null, Colors.black, Colors.black),
      ('dark app', Brightness.dark, null, Colors.white, Colors.black),
      (
        'cream page in a dark app',
        Brightness.dark,
        const Color(0xFFFFFBF0),
        Colors.black,
        Colors.black,
      ),
      (
        'see-through page in a light app',
        Brightness.light,
        Colors.transparent,
        Colors.black,
        Colors.black,
      ),
    ]) {
      testWidgets('can be read: $name', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: MushafPage(
                page: 2,
                style: MushafStyle(
                  backgroundColor: background,
                  // A style without a colour or a height keeps the defaults.
                  ayahStyle: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
            ),
          ),
        );
        expect(inks(tester), (ink, highlighted));
        final verses = tester.widget<PageAyahWidget>(
          find.byType(PageAyahWidget).first,
        );
        expect(verses.style.height, 1.6);
        expect(verses.style.fontWeight, FontWeight.w500);
        for (final type in [JuzWidget, PageNumberWidget, BasmalahWidget]) {
          final text = tester.widget<Text>(
            find.descendant(of: find.byType(type), matching: find.byType(Text)),
          );
          expect(text.style!.color, ink, reason: '$type');
        }
        final banner = tester.widget<Text>(
          find.descendant(
            of: find.byType(SurahHeaderWidget),
            matching: find.byType(Text),
          ),
        );
        // The banner follows the app, not the page.
        expect(
          banner.style!.color,
          brightness == Brightness.dark ? Colors.white : Colors.black,
        );
      });
    }

    for (final (name, brightness, background, ink) in [
      ('dark page, light app', Brightness.light, Colors.black, Colors.white),
      ('light page, dark app', Brightness.dark, Colors.white, Colors.black),
    ]) {
      testWidgets('can be read under a see-through highlight: $name', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: MushafPage(
                page: 2,
                style: MushafStyle(
                  backgroundColor: background,
                  highlightColor: Colors.amber.withValues(alpha: 0.3),
                ),
              ),
            ),
          ),
        );
        expect(inks(tester), (ink, ink));
      });
    }
  });

  testWidgets('works without a design system', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: MushafReader(
            onAyahTap: (_) {},
            errorBuilder: (_, _, _) => const SizedBox(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(PageAyahWidget), findsWidgets);
  });

  group('when loading fails', () {
    testWidgets('it says so, and the button tries again', (tester) async {
      final controller = MushafReaderController(
        repository: FailingRepository(2),
      );
      addTearDown(controller.dispose);
      await tester.runAsync(() => controller.ensureReady().catchError((_) {}));
      await tester.pumpWidget(app(MushafPage(page: 1, controller: controller)));
      await tester.pump();
      expect(tester.takeException(), isA<PlatformException>());
      expect(find.text('The page could not be loaded.'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byType(MushafErrorView), findsNothing);
      expect(find.byType(PageAyahWidget), findsOneWidget);
    });

    testWidgets('a builder of your own gets the error', (tester) async {
      await tester.pumpWidget(
        app(
          MushafPageRange.onPage(
            page: 1,
            repository: FailingRepository(1),
            errorBuilder: (context, error, retry) => TextButton(
              onPressed: retry,
              child: Text('${(error as PlatformException).code}!'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('broken!'));
      await tester.pumpAndSettle();
      expect(find.byType(PageAyahWidget), findsOneWidget);
    });

    testWidgets('a single verse can be tried again too', (tester) async {
      await tester.pumpWidget(
        app(AyahWidget.fromId(ayahId: 1, repository: FailingRepository(1))),
      );
      await tester.pump();
      expect(tester.takeException(), isA<PlatformException>());
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Ayah 1 text'), findsOneWidget);
    });
  });

  group('a screen reader', () {
    testWidgets('hears the page, its surah, juz and verses', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(const MushafPage(page: 1)));
      final spoken = tester.semantics
          .simulatedAccessibilityTraversal()
          .map((node) => node.label)
          .where((label) => label.isNotEmpty)
          .toList();
      expect(spoken.first, 'Page 1');
      expect(spoken, hasLength(11));
      expect(spoken.where((label) => label == 'Surah Al-Faatiha').length, 2);
      expect(spoken, contains('Juz 1'));
      expect(spoken[4], startsWith('بِسۡمِ'));
      expect(spoken[4], endsWith(' ١'));
      expect(spoken.last, endsWith(' ٧'));
      handle.dispose();
    });

    testWidgets('hears Arabic in an Arabic app, or your own words', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('ar'),
          delegates: const [
            DefaultWidgetsLocalizations.delegate,
            DefaultMaterialLocalizations.delegate,
          ],
          child: const Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQueryData(),
              child: MushafPage(page: 604),
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('الصفحة ٦٠٤'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('^سُورَةُ')), findsWidgets);

      await tester.pumpWidget(
        app(
          const MushafLabelsScope(
            labels: _TurkishLabels(),
            child: MushafPage(page: 604),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Sayfa 604'), findsOneWidget);
      handle.dispose();
    });
  });

  group('the page fits', () {
    void useView(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    double scrollExtent(WidgetTester tester) => tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position
        .maxScrollExtent;

    testWidgets('into a pane of any shape', (tester) async {
      for (final size in [
        const Size(1000, 180),
        const Size(1000, 650),
        const Size(100, 700),
        const Size(390, 844),
      ]) {
        useView(tester, size);
        for (final page in [1, 3, 507, 604]) {
          await tester.pumpWidget(app(MushafPage(page: page)));
          expect(scrollExtent(tester), closeTo(0, .5), reason: '$page $size');
          final view = (Offset.zero & size).inflate(.5);
          for (final type in [PageAyahWidget, PageNumberWidget, JuzWidget]) {
            for (final element in find.byType(type).evaluate()) {
              final rect = tester.getRect(find.byWidget(element.widget));
              expect(
                view.contains(rect.topLeft) && view.contains(rect.bottomRight),
                isTrue,
                reason: '$type of page $page in $size is at $rect',
              );
            }
          }
        }
      }
    });

    testWidgets('and zoom scrolls it up and down, to its end', (tester) async {
      useView(tester, const Size(1000, 650));
      await tester.pumpWidget(
        app(
          const MushafPage(
            page: 507,
            style: MushafStyle(scale: MushafScale(readingBoost: 1.15)),
          ),
        ),
      );
      expect(scrollExtent(tester), greaterThan(0));
      await tester.drag(find.byType(MushafPage), const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(PageNumberWidget)).bottom,
        lessThanOrEqualTo(650.5),
      );
    });

    testWidgets('and font sizes in pixels stay as given', (tester) async {
      useView(tester, const Size(1000, 180));
      await tester.pumpWidget(
        app(
          const MushafPage(
            page: 507,
            style: MushafStyle(
              scale: MushafScale(ayahFontSize: 32, pageNumberFontSize: 24),
            ),
          ),
        ),
      );
      expect(
        tester
            .widget<PageAyahWidget>(find.byType(PageAyahWidget))
            .style
            .fontSize,
        32,
      );
      expect(scrollExtent(tester), greaterThan(0));
    });

    testWidgets('whatever text size and weight the system asks for', (
      tester,
    ) async {
      Future<List<Rect>> layout(MediaQueryData data) async {
        await tester.pumpWidget(
          MediaQuery(
            data: data,
            child: const MaterialApp(
              home: Scaffold(body: MushafPage(page: 507)),
            ),
          ),
        );
        return [
          for (final type in [SurahNameWidget, JuzWidget, PageNumberWidget])
            tester.getRect(find.byType(type).first),
        ];
      }

      final normal = await layout(const MediaQueryData(size: Size(800, 600)));
      final large = await layout(
        const MediaQueryData(
          size: Size(800, 600),
          textScaler: TextScaler.linear(3),
          boldText: true,
        ),
      );
      expect(large, normal);
    });
  });
}

class _TurkishLabels extends MushafLabels {
  const _TurkishLabels();
  @override
  String page(int number) => 'Sayfa $number';
}
