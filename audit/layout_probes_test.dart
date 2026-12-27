import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/core/mushaf_layout.dart';
import '../test/test_utils.dart';

void main() {
  test('width-fit respects narrow panes', () {
    const scale = MushafScale();
    final fitted = resolveWidthFitScale(scale: scale, availableWidth: 100);
    expect(scale.referenceWidth * fitted, lessThanOrEqualTo(100));
  });
  test('page metadata agrees with currentPage in spread mode', () async {
    final controller = MushafReaderController(
      repository: MockQuranRepository(),
      initialPage: 3,
      pagesPerViewport: 2,
    );
    await controller.ensureReady();
    final pageNumber = controller.currentPageInfo!.pageNumber;
    final current = controller.currentPage;
    controller.dispose();
    expect(pageNumber, current);
  });
}
