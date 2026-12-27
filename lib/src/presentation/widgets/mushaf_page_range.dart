import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/fonts.dart';
import 'package:mushaf_reader/src/core/mushaf_layout.dart';
import 'package:mushaf_reader/src/core/mushaf_page_range_layout.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/mushaf_page_range_resolver.dart';
import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/logic/mushaf_reader_controller.dart';
import 'package:mushaf_reader/src/presentation/mushaf_error_view.dart';
import 'package:mushaf_reader/src/presentation/mushaf_ink.dart';
import 'package:mushaf_reader/src/presentation/mushaf_loading.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/widgets/mushaf_page_surah_blocks.dart';

/// Renders mushaf text for a full page or a subset of ayahs on one or more pages.
///
/// Host apps supply selection parameters and optional chrome flags. The package
/// handles fragment filtering, surah header / basmalah placement, and newline
/// compaction for excerpts.
///
/// ## Single-page range
///
/// ```dart
/// MushafPageRange.onPage(
///   page: 1,
///   startAyahId: 1,
///   endAyahId: 3,
///   style: MushafStyle.modify(ayah: (s) => s.copyWith(color: Colors.brown)),
/// )
/// ```
///
/// ## Cross-page contiguous range
///
/// ```dart
/// MushafPageRange.contiguous(
///   startAyahId: 5,
///   endAyahId: 10,
///   controller: controller,
/// )
/// ```
///
/// This is a rendering primitive — not a share card. Wrap with your own layout,
/// borders, and image capture as needed.
///
/// See also: [MushafPage], [MushafPageRangeLayout].
class MushafPageRange extends StatelessWidget {
  /// Renders a contiguous ayah range on one mushaf page.
  const MushafPageRange.onPage({
    required this.page,
    this.startAyahId,
    this.endAyahId,
    this.pageData,
    this.controller,
    this.repository,
    this.style,
    this.showSurahHeader = true,
    this.showBasmalah = true,
    this.preserveMushafLineBreaks = false,
    this.isDark,
    this.loadingWidget,
    this.errorBuilder,
    this.textDirection = TextDirection.rtl,
    this.sliceSpacing = 16,
    super.key,
  }) : assert(
         (startAyahId == null) == (endAyahId == null),
         'Give both startAyahId and endAyahId, or neither for the whole page',
       ),
       startAyahIdGlobal = null,
       endAyahIdGlobal = null,
       ayahIds = null;

  /// Renders a global contiguous ayah id range, spanning pages when needed.
  const MushafPageRange.contiguous({
    required int startAyahId,
    required int endAyahId,
    this.controller,
    this.repository,
    this.style,
    this.showSurahHeader = true,
    this.showBasmalah = true,
    this.preserveMushafLineBreaks = false,
    this.isDark,
    this.loadingWidget,
    this.errorBuilder,
    this.textDirection = TextDirection.rtl,
    this.sliceSpacing = 16,
    super.key,
  }) : page = null,
       startAyahId = null,
       endAyahId = null,
       startAyahIdGlobal = startAyahId,
       endAyahIdGlobal = endAyahId,
       pageData = null,
       ayahIds = null;

  /// Renders an explicit ordered list of ayah ids (grouped by page internally).
  const MushafPageRange.ayahIds({
    required List<int> this.ayahIds,
    this.controller,
    this.repository,
    this.style,
    this.showSurahHeader = true,
    this.showBasmalah = true,
    this.preserveMushafLineBreaks = false,
    this.isDark,
    this.loadingWidget,
    this.errorBuilder,
    this.textDirection = TextDirection.rtl,
    this.sliceSpacing = 16,
    super.key,
  }) : page = null,
       startAyahId = null,
       endAyahId = null,
       startAyahIdGlobal = null,
       endAyahIdGlobal = null,
       pageData = null;

  /// Mushaf page number for [MushafPageRange.onPage].
  final int? page;

  /// Inclusive range start on [page] for [MushafPageRange.onPage].
  ///
  /// Without [startAyahId] and [endAyahId] the whole page is shown.
  final int? startAyahId;

  /// Inclusive range end on [page] for [MushafPageRange.onPage].
  final int? endAyahId;

  /// Preloaded page model; skips async load for [MushafPageRange.onPage].
  final QuranPage? pageData;

  /// Global range start for [MushafPageRange.contiguous].
  final int? startAyahIdGlobal;

  /// Global range end for [MushafPageRange.contiguous].
  final int? endAyahIdGlobal;

  /// Explicit ayah ids for [MushafPageRange.ayahIds].
  final List<int>? ayahIds;

  /// Optional controller for repository access.
  final MushafReaderController? controller;

  /// Optional repository when no [controller] is provided.
  final IQuranRepository? repository;

  /// Mushaf styling.
  final MushafStyle? style;

  /// When `true`, surah headers may render per layout rules.
  final bool showSurahHeader;

  /// When `true`, basmalah lines may render per layout rules.
  final bool showBasmalah;

  /// When `true`, keeps mushaf line breaks even when a partial-page range
  /// would normally compact them.
  final bool preserveMushafLineBreaks;

  /// Surah banner SVG variant.
  ///
  /// When null, uses the dark banner where the app's text is light.
  final bool? isDark;

  /// Shown while page data is loading.
  final Widget? loadingWidget;

  /// Shown when the passage could not be loaded.
  ///
  /// Defaults to a line of text and a button that tries again.
  final MushafErrorBuilder? errorBuilder;

  /// Reading direction for the passage column.
  final TextDirection textDirection;

  /// Vertical gap between slices on cross-page selections.
  final double sliceSpacing;

  @override
  Widget build(BuildContext context) => QuranDataBuilder<List<_Slice>>(
    request: (
      page,
      pageData,
      startAyahId ?? startAyahIdGlobal,
      endAyahId ?? endAyahIdGlobal,
      ayahIds?.join(','),
    ),
    repository: controller?.repository ?? repository,
    peek: (repository) {
      if (page == null) return null;
      final data = pageData ?? repository.peekCachedPage(page!);
      return data == null ? null : [_sliceOf(data)];
    },
    load: _load,
    loading: loadingWidget ?? MushafLoading.none,
    errorBuilder: errorBuilder ?? MushafErrorView.builder,
    builder: _passage,
  );

  _Slice _sliceOf(QuranPage data) => (
    page: data,
    ayahIds: startAyahId == null
        ? MushafPageRangeLayout.orderedAyahIdsOnPage(data)
        : MushafPageRangeLayout.contiguousIdsOnPage(
            data,
            startAyahId: startAyahId!,
            endAyahId: endAyahId!,
          ),
  );

  Future<List<_Slice>> _load(IQuranRepository repository) async {
    if (page != null) return [_sliceOf(await repository.getPage(page!))];
    final ids =
        ayahIds ??
        MushafPageRangeLayout.contiguousGlobalIds(
          startAyahId: startAyahIdGlobal!,
          endAyahId: endAyahIdGlobal!,
        );
    return [
      for (final slice in await resolvePageRangeSlices(ids, repository))
        (
          page: await repository.getPage(slice.pageNumber),
          ayahIds: slice.ayahIds,
        ),
    ];
  }

  Widget _passage(BuildContext context, List<_Slice> slices) {
    final background = style?.backgroundColor;
    final paper = MushafInk.paper(context, background);
    final passage = MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.noScaling, boldText: false),
      child: Directionality(
        textDirection: textDirection,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, slice) in slices.indexed) ...[
                if (index > 0) SizedBox(height: sliceSpacing),
                _buildSlice(slice, constraints.maxWidth, MushafInk.on(paper)),
              ],
            ],
          ),
        ),
      ),
    );
    return MushafInk(
      paper: paper,
      child: background == null
          ? passage
          : ColoredBox(color: background, child: passage),
    );
  }

  Widget _buildSlice(_Slice slice, double availableWidth, Color ink) {
    final mushafStyle = style ?? const MushafStyle();
    final scaleConfig = mushafStyle.scale;
    // The height is open, so the text takes the width it is given.
    final scale = resolvePageScale(
      scaleConfig: scaleConfig,
      availableWidth: availableWidth.isFinite
          ? availableWidth
          : scaleConfig.referenceWidth,
      availableHeight: double.infinity,
    );
    final width = scaleConfig.referenceWidth * scale;
    final ayahStyle = MushafTextStyleMerger.mergeAyahStyle(
      userStyle: mushafStyle.ayahStyle,
      modifier: mushafStyle.ayahStyleModifier,
      pageNumber: slice.page.pageNumber,
      baseSize: scaleConfig.getAyahFontSize(scale),
      color: ink,
    );

    return Center(
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...MushafPageSurahBlocks.build(
              data: slice.page,
              repository:
                  controller?.repository ??
                  repository ??
                  BundledQuranRepository.shared,
              width: width,
              scale: scale,
              defaultAyahStyle: ayahStyle,
              activeStyle: ayahStyle,
              mushafStyle: mushafStyle,
              basmalahFontSize: scaleConfig.getBasmalahFontSize(scale),
              isDark: isDark,
              selectedAyahIds: slice.ayahIds.toSet(),
              showSurahHeader: showSurahHeader,
              showBasmalah: showBasmalah,
              preserveMushafLineBreaks: preserveMushafLineBreaks,
            ),
          ],
        ),
      ),
    );
  }
}

/// The chosen verses of one page.
typedef _Slice = ({QuranPage page, List<int> ayahIds});
