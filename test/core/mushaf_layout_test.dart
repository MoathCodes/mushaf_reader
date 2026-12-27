import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/src/core/mushaf_layout.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';

void main() {
  double contain(double width, double height) => resolveContainScale(
    scale: const MushafScale(),
    availableWidth: width,
    availableHeight: height,
  );
  double page(MushafScale scale, double width, double height) =>
      resolvePageScale(
        scaleConfig: scale,
        availableWidth: width,
        availableHeight: height,
      );

  test('the page fits the tighter side', () {
    expect(contain(500, mushafReferencePageHeight), 1);
    expect(contain(1000, mushafReferencePageHeight / 2), 0.5);
    expect(contain(250, 2000), 0.5);
  });

  test('a page is never wider than a narrow pane', () {
    for (final width in [40.0, 100.0, 149.0, 400.0]) {
      expect(500 * contain(width, 2000), lessThanOrEqualTo(width));
      expect(
        500 * page(const MushafScale(factor: 3), width, 2000),
        lessThanOrEqualTo(width),
      );
    }
  });

  group('zoom', () {
    test('1 shows the whole page', () {
      expect(page(const MushafScale(), 500, 600), contain(500, 600));
    });

    test('its maximum fills the width', () {
      expect(page(const MushafScale(readingBoost: 1.15), 500, 600), 1);
    });

    test('below 1 shrinks the page', () {
      expect(
        page(
          const MushafScale(readingBoost: 0.9),
          500,
          mushafReferencePageHeight,
        ),
        closeTo(0.9, 1e-9),
      );
    });

    test('stays within its limits', () {
      expect(
        page(const MushafScale(readingBoost: 9), 500, 600),
        page(const MushafScale(readingBoost: 1.15), 500, 600),
      );
    });
  });
}
