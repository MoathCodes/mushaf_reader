// Audit probes: these assert the intended behavior and expose current defects.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';
import '../test/test_utils.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));
Widget passage({
  required VoidCallback tap,
  VoidCallback? longPress,
  bool enabled = true,
}) => wrap(
  Center(
    child: PageAyahWidget(
      fullText: 'VISIBLE VERSE',
      ayahs: [AyahFragment(ayahId: 1, start: 0, end: 13)],
      style: const TextStyle(fontSize: 24, color: Colors.black),
      activeStyle: null,
      enableHighlight: enabled,
      onAyahSelection: (_) => tap(),
      onAyahLongPress: longPress == null ? null : (_) => longPress(),
    ),
  ),
);

class RecordingRepo extends MockQuranRepository {
  final List<bool> newlineArguments = [];
  @override
  Future<Ayah> getAyah(int id, [bool removeNewLines = true]) {
    newlineArguments.add(removeNewLines);
    return super.getAyah(id, removeNewLines);
  }
}

void main() {
  testWidgets('short tap still works with long-press callback', (tester) async {
    var taps = 0;
    await tester.pumpWidget(passage(tap: () => taps++, longPress: () {}));
    await tester.tap(find.byType(PageAyahWidget));
    expect(taps, 1);
  });
  testWidgets('adding long-press callback updates cached spans', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(passage(tap: () {}));
    await tester.pumpWidget(passage(tap: () {}, longPress: () => presses++));
    await tester.longPress(find.byType(PageAyahWidget));
    expect(presses, 1);
  });
  testWidgets('disabling highlighting disables existing gestures', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(passage(tap: () => taps++));
    await tester.pumpWidget(passage(tap: () => taps++, enabled: false));
    await tester.tap(find.byType(PageAyahWidget));
    expect(taps, 0);
  });
  testWidgets('reader adopts replacement controller', (tester) async {
    final first = MushafReaderController(repository: MockQuranRepository());
    final second = MushafReaderController(
      repository: MockQuranRepository(),
      initialPage: 3,
    );
    await first.ensureReady();
    await second.ensureReady();
    await tester.pumpWidget(wrap(MushafReader(controller: first)));
    await tester.pumpAndSettle();
    await tester.pumpWidget(wrap(MushafReader(controller: second)));
    await tester.pumpAndSettle();
    final pager = tester.widget<PageView>(find.byType(PageView));
    final actualController = pager.controller;
    await tester.pumpWidget(const SizedBox());
    first.dispose();
    second.dispose();
    expect(actualController, same(second.pageController));
  });
  testWidgets('AyahWidget reloads when removeNewLines changes', (tester) async {
    final repo = RecordingRepo();
    await tester.pumpWidget(
      wrap(AyahWidget.fromId(ayahId: 1, repository: repo)),
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      wrap(
        AyahWidget.fromId(ayahId: 1, repository: repo, removeNewLines: false),
      ),
    );
    await tester.pumpAndSettle();
    expect(repo.newlineArguments, [true, false]);
  });
}
