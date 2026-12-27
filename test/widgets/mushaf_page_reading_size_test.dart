import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';

import '../support/fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final pages = [for (var page = 1; page <= 604; page++) page];

  setUpAll(() async {
    await MushafReaderLibrary.ensureInitialized();
    await loadMushafFonts(pages);
  });

  // Banners and basmalahs take room from the verses. This keeps them small
  // enough that verses are about as large on every page.
  for (final (size, smallest) in [
    (const Size(1640, 920), 1.13),
    (const Size(420, 640), 0.77),
  ]) {
    testWidgets('verses keep their size on every page at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final scales = <int, double>{};
      for (final page in pages) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MushafPage(key: ValueKey(page), page: page),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: 'page $page');
        expect(
          tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .maxScrollExtent,
          lessThanOrEqualTo(0.5),
          reason: 'page $page must show its last verse',
        );
        final verses = find.byType(PageAyahWidget).first;
        expect(tester.widget<PageAyahWidget>(verses).style.fontSize, 28);
        // The page is drawn at size 28 and then scaled as a whole.
        scales[page] = tester
            .renderObject(verses)
            .getTransformTo(null)
            .entry(0, 0);
      }
      final byScale = scales.keys.toList()
        ..removeWhere((page) => page <= 2) // Half pages, drawn larger.
        ..sort((a, b) => scales[a]!.compareTo(scales[b]!));
      String describe(int page) => 'page $page is at ${scales[page]}';
      expect(
        scales[byScale.first],
        greaterThanOrEqualTo(smallest),
        reason: describe(byScale.first),
      );
      expect(
        scales[byScale.last]! / scales[byScale.first]!,
        lessThan(1.13),
        reason: '${describe(byScale.first)}, ${describe(byScale.last)}',
      );
    });
  }
}
