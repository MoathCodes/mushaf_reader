import 'dart:io';

import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// Uses the example the way a reader would, in the real app:
///
/// ```bash
/// flutter test integration_test -d linux
/// ```
///
/// Pass `--dart-define=SCREENSHOT=grim` to run that command with a file name
/// after every step.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const screenshot = String.fromEnvironment('SCREENSHOT');
  const folder = String.fromEnvironment('FOLDER', defaultValue: '.');

  testWidgets('read, turn pages, highlight, search and browse', (tester) async {
    await MushafReaderLibrary.ensureInitialized();
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();

    var step = 0;
    Future<void> settle(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      if (screenshot.isEmpty) return;
      await Process.run(screenshot, ['$folder/${step++}-$name.png']);
    }

    final controller = tester
        .widget<MushafReader>(find.byType(MushafReader))
        .controller!;
    await settle('start');

    await tester.tap(find.byTooltip('Next page'));
    await settle('next-page');
    expect(controller.currentPage, greaterThan(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await settle('arrow-key-back');
    expect(controller.currentPage, 1);

    await tester.fling(find.byType(MushafReader), const Offset(500, 0), 2000);
    await settle('swipe');
    expect(controller.currentPage, greaterThan(1));

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await settle('first-verse-highlighted');
    final first = controller.selectedAyahId!;
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await settle('next-verse-highlighted');
    expect(controller.selectedAyahId, first + 1);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'البقرة ٢٥٥');
    await settle('search');
    await tester.tap(find.byType(ListTile).first);
    await settle('search-result');
    expect(controller.selectedAyahId, 262);
    expect(controller.currentPages.$1, inInclusiveRange(41, 42));

    // Verse 2:255 fills the middle of page 42.
    await tester.longPressAt(
      tester.getCenter(
        find.byWidgetPredicate((w) => w is MushafPage && w.page == 42),
      ),
    );
    await settle('long-press');
    expect(find.textContaining('2:25'), findsOneWidget);
    await tester.tapAt(const Offset(20, 120));
    await settle('sheet-closed');
    expect(find.textContaining('2:25'), findsNothing);

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Juz'));
    await settle('contents');
    await tester.tap(find.text('Juz 2'));
    await settle('juz-2');
    expect(controller.currentPage, inInclusiveRange(21, 22));

    for (final (item, name) in [
      ('Light or dark', 'dark'),
      ('English / العربية', 'arabic'),
      ('Single widgets', 'single-widgets'),
    ]) {
      await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      await settle(name);
    }
    expect(find.byType(AyahWidget), findsOneWidget);
  });
}
