import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

import '../support/fonts.dart';

void main() {
  setUpAll(() async {
    await MushafReaderLibrary.ensureInitialized();
    await loadMushafFonts([1, 2]);
  });

  testWidgets('the surah headers of the opening pages face each other', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          children: [
            Expanded(child: MushafPage(page: 1)),
            Expanded(child: MushafPage(page: 2)),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final headers = find.byType(SurahHeaderWidget);
    final numbers = find.byType(PageNumberWidget);
    expect(
      tester.getTopLeft(headers.first).dy,
      moreOrLessEquals(tester.getTopLeft(headers.last).dy, epsilon: .5),
    );
    expect(
      tester.getTopLeft(numbers.first).dy,
      moreOrLessEquals(tester.getTopLeft(numbers.last).dy, epsilon: .5),
    );
  });
}
