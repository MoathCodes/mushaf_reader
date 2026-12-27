import 'package:flutter/material.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// The widgets the reader is made of, each on its own.
class PiecesScreen extends StatelessWidget {
  const PiecesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    TextStyle tint(TextStyle style) => style.copyWith(color: color);

    Widget piece(String name, Widget child) => Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(name, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Single widgets')),
      body: ListView(
        children: [
          piece(
            'AyahWidget.fromSurahAyah(surah: 112, ayah: 1)',
            AyahWidget.fromSurahAyah(surah: 112, ayah: 1, styleModifier: tint),
          ),
          piece(
            'MushafPageRange.contiguous, 1:6 to 2:4, over two pages',
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: MushafPageRange.contiguous(
                startAyahId: const AyahReference(surah: 1, ayah: 6).id!,
                endAyahId: const AyahReference(surah: 2, ayah: 4).id!,
                style: MushafStyle.modify(ayah: tint, basmalah: tint),
              ),
            ),
          ),
          piece('BasmalahWidget', BasmalahWidget(styleModifier: tint)),
          piece(
            'SurahHeaderWidget.fromSurahNumber(18)',
            const SurahHeaderWidget.fromSurahNumber(18, width: 320),
          ),
          piece(
            'SurahNameWidget.fromSurahNumber(36)',
            SurahNameWidget.fromSurahNumber(36, styleModifier: tint),
          ),
          piece('JuzWidget', JuzWidget(number: 30, styleModifier: tint)),
          piece(
            'PageNumberWidget',
            PageNumberWidget(page: 604, styleModifier: tint),
          ),
        ],
      ),
    );
  }
}
