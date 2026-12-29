import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() {
  final testSurah = Surah(
    number: 2,
    nameArabic: 'البقرة',
    nameEnglish: 'Al-Baqarah',
    glyph: 'S2',
    hasBasmalah: true,
  );

  Widget wrap(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? ThemeData.light(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  group('SurahHeaderWidget banner selection', () {
    testWidgets('uses light package asset when isDark is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SurahHeaderWidget(surahData: testSurah, isDark: false, width: 200),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(
          const ValueKey(
            'surah-header-${MushafConstants.surahHeaderLightAsset}',
          ),
        ),
        findsOneWidget,
      );
      expect(find.byType(SvgPicture), findsOneWidget);
    });

    testWidgets('uses dark package asset when isDark is true', (tester) async {
      await tester.pumpWidget(
        wrap(SurahHeaderWidget(surahData: testSurah, isDark: true, width: 200)),
      );
      await tester.pump();

      expect(
        find.byKey(
          const ValueKey(
            'surah-header-${MushafConstants.surahHeaderDarkAsset}',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('auto-selects dark asset from Theme brightness', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          SurahHeaderWidget(surahData: testSurah, width: 200),
          theme: ThemeData.dark(),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(
          const ValueKey(
            'surah-header-${MushafConstants.surahHeaderDarkAsset}',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('respects custom light and dark overrides', (tester) async {
      await tester.pumpWidget(
        wrap(
          SurahHeaderWidget(
            surahData: testSurah,
            isDark: true,
            width: 200,
            customHeaderImageLight: 'assets/custom_light.svg',
            customHeaderImageDark: 'assets/custom_dark.svg',
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('surah-header-assets/custom_dark.svg')),
        findsOneWidget,
      );
    });
  });

  group('SurahHeaderWidget.builder', () {
    const own = ValueKey('own-header');
    Widget draw(BuildContext context, double width, Widget name) => ColoredBox(
      key: own,
      color: Theme.of(context).colorScheme.primary,
      child: SizedBox(
        width: width,
        height: 40,
        child: Center(child: name),
      ),
    );

    testWidgets('replaces the picture and keeps the taps and the heading', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final tapped = <int>[];
      final held = <int>[];
      await tester.pumpWidget(
        wrap(
          SurahHeaderWidget(
            surahData: testSurah,
            width: 200,
            onTap: tapped.add,
            onLongPress: held.add,
            builder: draw,
          ),
        ),
      );
      expect(find.byType(SvgPicture), findsNothing);
      expect(tester.getSize(find.byKey(own)), const Size(200, 40));
      expect(
        find.descendant(
          of: find.byKey(own),
          matching: find.byType(SurahNameWidget),
        ),
        findsOneWidget,
      );
      await tester.tapAt(
        tester.getTopLeft(find.byKey(own)) + const Offset(4, 4),
      );
      await tester.longPress(find.byKey(own));
      expect(tapped, [2]);
      expect(held, [2]);
      expect(
        tester.getSemantics(find.byType(SurahHeaderWidget)),
        isSemantics(isHeader: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('takes taps and long presses where nothing is painted', (
      tester,
    ) async {
      final tapped = <int>[];
      final held = <int>[];
      await tester.pumpWidget(
        wrap(
          SurahHeaderWidget(
            surahData: testSurah,
            width: 300,
            onTap: tapped.add,
            onLongPress: held.add,
            builder: (context, width, name) => SizedBox(
              key: own,
              width: width,
              height: 40,
              child: Center(child: name),
            ),
          ),
        ),
      );
      final corner = tester.getTopLeft(find.byKey(own)) + const Offset(4, 4);
      await tester.tapAt(corner);
      await tester.longPressAt(corner);
      expect(tapped, [2]);
      expect(held, [2]);
    });

    testWidgets('draws every header of a page and of a range', (tester) async {
      await MushafReaderLibrary.ensureInitialized();
      final style = MushafStyle.modify(surahHeaderBuilder: draw);
      for (final (reader, headers) in [
        (MushafPage(page: 604, style: style), 3),
        (
          MushafPageRange.onPage(
            page: 604,
            startAyahId: 6226,
            endAyahId: 6230,
            style: style,
          ),
          1,
        ),
      ]) {
        await tester.pumpWidget(wrap(reader));
        await tester.pumpAndSettle();
        expect(find.byKey(own), findsNWidgets(headers));
        expect(find.byType(SvgPicture), findsNothing);
      }
    });

    test('is kept by every way to change a style', () {
      final style = MushafStyle.modify(surahHeaderBuilder: draw);
      expect(style.copyWith().surahHeaderBuilder, draw);
      expect(style.modify(ayah: (s) => s).surahHeaderBuilder, draw);
      expect(
        const MushafStyle().modify(surahHeaderBuilder: draw).surahHeaderBuilder,
        draw,
      );
    });
  });
}
