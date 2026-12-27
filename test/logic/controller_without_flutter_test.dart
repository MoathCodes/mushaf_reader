import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

import '../test_utils.dart';

// In its own file, because any other test here starts the Flutter binding.
void main() {
  test('a controller works in a plain unit test', () async {
    final controller = MushafReaderController(
      repository: MockQuranRepository(),
    );
    var changes = 0;
    controller.page.addListener(() => changes++);
    await controller.ensureReady();
    controller.jumpToPage(2);
    expect(controller.currentPage, 2);
    expect(changes, greaterThan(0));
    controller.dispose();
  });
}
