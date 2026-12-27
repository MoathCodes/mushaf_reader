import 'package:flutter/services.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// Loads the real fonts of [pages]. Without them Flutter tests draw boxes.
Future<void> loadMushafFonts(Iterable<int> pages) async {
  for (final family in [
    MushafFonts.basmalahFamily,
    ...pages.map(MushafFonts.forPage),
  ]) {
    final file = 'packages/mushaf_reader/assets/otf_fonts/$family.otf';
    await (FontLoader(
      'packages/mushaf_reader/$family',
    )..addFont(rootBundle.load(file))).load();
  }
}
