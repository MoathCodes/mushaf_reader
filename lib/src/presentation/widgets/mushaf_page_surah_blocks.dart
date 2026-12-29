import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/callbacks.dart';
import 'package:mushaf_reader/src/core/extensions.dart';
import 'package:mushaf_reader/src/core/mushaf_page_range_layout.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/models/surah_block.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/presentation/widgets/basmalah_widget.dart';
import 'package:mushaf_reader/src/presentation/widgets/glyph_text.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_ayah_widget.dart';
import 'package:mushaf_reader/src/presentation/widgets/surah_header_widget.dart';

/// Shared surah-block rendering for [MushafPage] and [MushafPageRange].
abstract final class MushafPageSurahBlocks {
  /// The surah of [block], with its names when [repository] has them.
  static Surah surahOf(SurahBlock block, IQuranRepository repository) =>
      repository.getSurahSync(block.surahNumber) ?? block.toSurah();

  /// Builds surah headers, optional basmalah, and ayah text for [data].
  static Iterable<Widget> build({
    required QuranPage data,
    required IQuranRepository repository,
    required double width,
    required double scale,
    required TextStyle defaultAyahStyle,
    required TextStyle activeStyle,
    required MushafStyle mushafStyle,
    required double basmalahFontSize,
    bool? isDark,
    Set<int>? selectedAyahIds,
    bool showSurahHeader = true,
    bool showBasmalah = true,
    bool preserveMushafLineBreaks = false,
    bool enableAyahHighlight = false,
    int? selectedAyahId,
    void Function(int ayahId)? onAyahSelection,
    AyahIdLongPressCallback? onAyahLongPress,
    SurahTapCallback? onTapSurahHeader,
    SurahTapCallback? onLongPressSurahHeader,
    String? basmalahGlyph,
  }) {
    final isRangeMode = selectedAyahIds != null;
    final selectedIds = selectedAyahIds ?? const <int>{};

    return data.surahs.expand((block) {
      final fragments = isRangeMode
          ? MushafPageRangeLayout.fragmentsForSelection(block, selectedIds)
          : block.ayahs;
      if (fragments.isEmpty) return const <Widget>[];

      final widgets = <Widget>[];

      final renderSurahHeader = isRangeMode
          ? showSurahHeader &&
                MushafPageRangeLayout.shouldShowSurahHeader(block, selectedIds)
          : block.hasBasmalah;

      if (renderSurahHeader) {
        widgets.addAll([
          SurahHeaderWidget(
            surahData: surahOf(block, repository),
            width: width * 0.8,
            fontSize: basmalahFontSize,
            textStyle:
                mushafStyle.headerSurahNameStyle ?? mushafStyle.surahNameStyle,
            styleModifier:
                mushafStyle.headerSurahNameStyleModifier ??
                mushafStyle.surahNameStyleModifier,
            customHeaderImageLight: mushafStyle.surahHeaderImage,
            customHeaderImageDark: mushafStyle.surahHeaderImageDark,
            builder: mushafStyle.surahHeaderBuilder,
            isDark: isDark,
            onTap: onTapSurahHeader,
            onLongPress: onLongPressSurahHeader,
          ),
          SizedBox(height: 8 * scale),
        ]);
      }

      final renderBasmalah = isRangeMode
          ? showBasmalah &&
                MushafPageRangeLayout.shouldShowBasmalah(block, selectedIds)
          : block.hasBasmalah &&
                block.surahNumber != 9 &&
                block.surahNumber != 1;

      if (renderBasmalah) {
        widgets.add(switch (data.basmalahGlyph) {
          final glyph? => GlyphText(
            glyph,
            label: BasmalahWidget.spokenText,
            textAlign: TextAlign.center,
            style: defaultAyahStyle.copyWith(
              color: mushafStyle.basmalahStyle?.color,
            ),
          ),
          null => BasmalahWidget(
            fontSize: basmalahFontSize,
            textStyle: mushafStyle.basmalahStyle,
            styleModifier: mushafStyle.basmalahStyleModifier,
            glyph: basmalahGlyph,
            repository: repository,
          ),
        });
      }

      final compactNewlines =
          isRangeMode &&
          !preserveMushafLineBreaks &&
          MushafPageRangeLayout.shouldCompactNewlines(data, block, selectedIds);

      widgets.add(
        PageAyahWidget(
          fullText: data.glyphText,
          ayahs: fragments,
          style: defaultAyahStyle,
          enableHighlight: enableAyahHighlight,
          activeStyle: activeStyle,
          selectedAyahId: enableAyahHighlight ? selectedAyahId : null,
          removeNewLines: compactNewlines,
          onAyahSelection: onAyahSelection,
          onAyahLongPress: onAyahLongPress,
        ),
      );

      return widgets;
    });
  }
}
