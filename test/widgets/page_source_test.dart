import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';

/// The bundled pages under another font, as a riwayah would supply them.
class _Riwayah implements MushafPageSource {
  _Riwayah(this.family, {this.ready = true, this.basmalah});

  final String family;
  final bool ready;
  final String? basmalah;
  final loaded = <int>[];

  QuranPage _page(int page) => BundledQuranRepository.shared
      .peekCachedPage(page)!
      .copyWith(fontFamily: family, basmalahGlyph: basmalah);

  @override
  QuranPage? peekPage(int page) => ready ? _page(page) : null;

  @override
  Future<QuranPage> loadPage(int page) async {
    loaded.add(page);
    return _page(page);
  }
}

String? _family(WidgetTester tester) => tester
    .widget<PageAyahWidget>(find.byType(PageAyahWidget).first)
    .style
    .fontFamily;

void main() {
  late MushafReaderController controller;

  setUpAll(BundledQuranRepository.shared.ensureReady);
  setUp(() => controller = MushafReaderController(initialPage: 604));
  tearDown(() => controller.dispose());

  Future<void> pump(WidgetTester tester, MushafPageSource? source) =>
      tester.pumpWidget(
        MaterialApp(
          home: MushafReader(controller: controller, pageSource: source),
        ),
      );

  testWidgets('a riwayah is drawn in its own font, and Hafs in the bundled', (
    tester,
  ) async {
    await pump(tester, _Riwayah('Warsh_604'));
    expect(_family(tester), 'Warsh_604');

    await pump(tester, null);
    expect(_family(tester), 'packages/mushaf_reader/QCF4_604');
  });

  testWidgets('changing the riwayah keeps the page and the chosen ayah', (
    tester,
  ) async {
    await pump(tester, null);
    controller.selectAyah(6230);

    await pump(tester, _Riwayah('Khalaf_604'));
    expect(controller.currentPage, 604);
    final page = tester.widget<PageAyahWidget>(
      find.byType(PageAyahWidget).at(1),
    );
    expect(page.selectedAyahId, 6230);
    expect(page.activeStyle!.fontFamily, 'Khalaf_604');
  });

  testWidgets('a page that is not ready waits for its font', (tester) async {
    final source = _Riwayah('Qalun_604', ready: false);
    await pump(tester, source);
    expect(find.byType(PageAyahWidget), findsNothing);

    await tester.pump();
    expect(source.loaded, contains(604));
    expect(_family(tester), 'Qalun_604');
  });

  testWidgets('a font with its own basmalah draws it', (tester) async {
    await pump(tester, _Riwayah('Warsh_604', basmalah: 'B'));
    expect(find.text('B'), findsNWidgets(3));
    expect(find.byType(BasmalahWidget), findsNothing);
    expect(find.bySemanticsLabel(BasmalahWidget.spokenText), findsWidgets);
  });

  /// Page 604 as a riwayah that counts its first two verses as one, and its
  /// third as two.
  QuranPage recounted() {
    final page = BundledQuranRepository.shared.peekCachedPage(604)!;
    final block = page.surahs.first;
    final [first, second, third, ...rest] = block.ayahs;
    final half = (third.start + third.end) ~/ 2;
    return page.copyWith(
      fontFamily: 'Riwayah_604',
      surahs: [
        block.copyWith(
          ayahs: [
            first.copyWith(
              end: second.end,
              numberInSurah: 0,
              lastAyahId: second.ayahId,
            ),
            third.copyWith(end: half, numberInSurah: 1),
            third.copyWith(start: half, numberInSurah: 2),
            ...rest,
          ],
        ),
        ...page.surahs.skip(1),
      ],
    );
  }

  List<TextSpan> spans(WidgetTester tester) {
    final text = tester.widget<RichText>(
      find
          .descendant(
            of: find.byType(PageAyahWidget).first,
            matching: find.byType(RichText),
          )
          .first,
    );
    return (text.text as TextSpan).children!.cast<TextSpan>();
  }

  testWidgets('a verse that holds two of Hafs is highlighted for either', (
    tester,
  ) async {
    final first = recounted().surahs.first.ayahs.first;
    await pump(tester, _Recounted(recounted()));
    for (final id in [first.ayahId, first.ayahId + 1]) {
      controller.selectAyah(id);
      await tester.pump();
      final shown = spans(tester);
      expect(shown[0].style, isNot(shown[1].style), reason: '$id');
      expect(shown[1].style, shown[3].style, reason: '$id');
    }
  });

  testWidgets('both halves of a split verse are highlighted together', (
    tester,
  ) async {
    await pump(tester, _Recounted(recounted()));
    controller.selectAyah(recounted().surahs.first.ayahs[1].ayahId);
    await tester.pump();
    final shown = spans(tester);
    expect(shown[1].style, shown[2].style);
    expect(shown[1].style, isNot(shown[0].style));
  });

  testWidgets('a basmalah without a number is read as its words', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, _Recounted(recounted()));
    expect(find.bySemanticsLabel(RegExp('بسم|بِسْمِ|بِسۡمِ')), findsWidgets);
    semantics.dispose();
  });
}

class _Recounted implements MushafPageSource {
  const _Recounted(this.page);

  final QuranPage page;

  @override
  QuranPage? peekPage(int number) => number == 604
      ? page
      : BundledQuranRepository.shared.peekCachedPage(number);

  @override
  Future<QuranPage> loadPage(int number) async => peekPage(number)!;
}
