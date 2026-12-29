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
}
