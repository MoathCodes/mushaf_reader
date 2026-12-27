import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';

const text = 'first verse\nsecond verse\nthird verse';
final ayahs = [
  AyahFragment(ayahId: 11, start: 0, end: 12, numberInSurah: 4),
  AyahFragment(ayahId: 12, start: 12, end: 25, spokenText: 'نص'),
  AyahFragment(ayahId: 13, start: 25, end: 36),
];

Widget passage({
  List<AyahFragment>? shown,
  void Function(int id)? onTap,
  void Function(int id)? onLongPress,
  bool enabled = true,
  int? selected,
  bool removeNewLines = false,
}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: PageAyahWidget(
        fullText: text,
        ayahs: shown ?? ayahs,
        style: const TextStyle(fontSize: 24, color: Colors.black),
        activeStyle: const TextStyle(fontSize: 24, color: Colors.red),
        enableHighlight: enabled,
        selectedAyahId: selected,
        removeNewLines: removeNewLines,
        onAyahSelection: onTap,
        onAyahLongPress: onLongPress,
      ),
    ),
  ),
);

/// The middle of line [line] of three.
Offset lineCenter(WidgetTester tester, int line) {
  final rect = tester.getRect(find.byType(PageAyahWidget));
  return Offset(rect.center.dx, rect.top + rect.height * (line + 0.5) / 3);
}

List<TextSpan> spans(WidgetTester tester) =>
    (tester
                .widget<RichText>(
                  find.descendant(
                    of: find.byType(PageAyahWidget),
                    matching: find.byType(RichText),
                  ),
                )
                .text
            as TextSpan)
        .children!
        .cast();

void main() {
  testWidgets('each verse takes its own taps and long presses', (tester) async {
    final taps = <int>[];
    final presses = <int>[];
    await tester.pumpWidget(passage(onTap: taps.add, onLongPress: presses.add));
    for (var line = 0; line < 3; line++) {
      await tester.tapAt(lineCenter(tester, line));
    }
    expect(
      [taps, presses],
      [
        [11, 12, 13],
        isEmpty,
      ],
    );
    await tester.longPressAt(lineCenter(tester, 1));
    expect(
      [taps, presses],
      [
        [11, 12, 13],
        [12],
      ],
    );
  });

  testWidgets('a callback added or replaced later is used', (tester) async {
    final presses = <int>[];
    final taps = <int>[];
    await tester.pumpWidget(passage(onTap: (_) => fail('old callback')));
    await tester.pumpWidget(passage(onTap: taps.add, onLongPress: presses.add));
    await tester.tapAt(lineCenter(tester, 0));
    await tester.longPressAt(lineCenter(tester, 0));
    expect(
      [taps, presses],
      [
        [11],
        [11],
      ],
    );
  });

  testWidgets('a verse that joins or leaves keeps the rest working', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(passage(onTap: taps.add));
    await tester.pumpWidget(passage(onTap: taps.add, shown: [ayahs[1]]));
    await tester.tapAt(lineCenter(tester, 0));
    await tester.pumpWidget(passage(onTap: taps.add));
    await tester.tapAt(lineCenter(tester, 0));
    expect(taps, [12, 11]);
  });

  testWidgets('switching interaction off stops gestures and highlight', (
    tester,
  ) async {
    await tester.pumpWidget(passage(onTap: (_) => fail('tapped')));
    await tester.pumpWidget(
      passage(
        onTap: (_) => fail('tapped'),
        onLongPress: (_) => fail('pressed'),
        enabled: false,
      ),
    );
    await tester.tapAt(lineCenter(tester, 0));
    await tester.longPressAt(lineCenter(tester, 0));
  });

  testWidgets('only the chosen verse is highlighted', (tester) async {
    List<Color?> colors() => [
      for (final span in spans(tester)) span.style!.color,
    ];
    await tester.pumpWidget(passage(selected: 12));
    expect(colors(), [Colors.black, Colors.red, Colors.black]);
    await tester.pumpWidget(passage());
    expect(colors(), [Colors.black, Colors.black, Colors.black]);
  });

  testWidgets('removeNewLines joins the lines', (tester) async {
    await tester.pumpWidget(passage(removeNewLines: true));
    expect(
      spans(tester).map((span) => span.text).join(),
      text.replaceAll('\n', ''),
    );
  });

  testWidgets('shows nothing for no verses', (tester) async {
    await tester.pumpWidget(passage(shown: []));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader gets every verse, in order', (tester) async {
    final handle = tester.ensureSemantics();
    final taps = <int>[];
    final presses = <int>[];
    await tester.pumpWidget(
      passage(onTap: taps.add, onLongPress: presses.add, selected: 12),
    );

    List<SemanticsNode> verses() => tester.semantics
        .simulatedAccessibilityTraversal()
        .where((node) => node.label.isNotEmpty)
        .toList();
    expect(verses().map((node) => node.label), [
      'Verse 4',
      'نص ١٢',
      'Verse 13',
    ]);
    expect(
      verses()[1],
      isSemantics(
        isSelected: true,
        hasTapAction: true,
        hasLongPressAction: true,
      ),
    );
    expect(verses()[0], isSemantics(isSelected: false));

    final owner = tester.binding.renderViews.single.owner!.semanticsOwner!;
    final id = verses()[2].id;
    owner.performAction(id, SemanticsAction.tap);
    owner.performAction(id, SemanticsAction.longPress);
    expect(
      [taps, presses],
      [
        [13],
        [13],
      ],
    );

    // The screen reader stays on the verse it is reading.
    await tester.pumpWidget(passage(onTap: taps.add, selected: 13));
    expect(verses()[2].id, id);
    expect(
      verses()[2],
      isSemantics(isSelected: true, hasLongPressAction: false),
    );

    await tester.pumpWidget(passage(enabled: false));
    expect(
      verses()[2],
      isSemantics(hasTapAction: false, hasSelectedState: false),
    );
    handle.dispose();
  });
}
