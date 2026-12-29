import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/callbacks.dart';
import 'package:mushaf_reader/src/core/fonts.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/core/mushaf_layout.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/data/repository/mushaf_page_source.dart';
import 'package:mushaf_reader/src/logic/mushaf_reader_controller.dart';
import 'package:mushaf_reader/src/presentation/mushaf_error_view.dart';
import 'package:mushaf_reader/src/presentation/mushaf_ink.dart';
import 'package:mushaf_reader/src/presentation/mushaf_labels.dart';
import 'package:mushaf_reader/src/presentation/mushaf_loading.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/widgets/juz_widget.dart';
import 'package:mushaf_reader/src/presentation/widgets/mushaf_page_fit.dart';
import 'package:mushaf_reader/src/presentation/widgets/mushaf_page_surah_blocks.dart';
import 'package:mushaf_reader/src/presentation/widgets/page_number_widget.dart';
import 'package:mushaf_reader/src/presentation/widgets/surah_name_widget.dart';
import 'package:mushaf_reader/src/presentation/widgets/wheel_zoom_scope.dart';

/// A widget that displays a single page of the Mushaf (Quran).
///
/// This widget renders a complete Quran page with:
/// - Surah headers with decorative banners
/// - Basmalah (when appropriate)
/// - Ayah text with highlighting support
/// - Page number
/// - Juz indicator
///
/// ## Basic Usage
///
/// ```dart
/// MushafPage(
///   page: 1,
///   onAyahIdTap: (ayahId) {
///     print('Tapped ayah: $ayahId');
///   },
/// )
/// ```
///
/// ## With Custom Styling
///
/// ```dart
/// MushafPage(
///   page: 1,
///   style: MushafStyle(
///     highlightColor: Colors.amber.withValues(alpha: 0.3),
///     backgroundColor: Color(0xFFFFFBF0),
///   ),
/// )
/// ```
///
/// ## With a controller
///
/// ```dart
/// final controller = MushafReaderController();
///
/// MushafPage(page: 1, controller: controller)
///
/// controller.selectAyah(7); // Highlights verse 7.
/// ```
///
/// ## In a PageView (prefer MushafReader widget)
///
/// ```dart
/// MushafReader(
///   controller: controller,
///   onAyahTap: (ayah) => print('Tapped: ${ayah.reference}'),
/// )
/// ```
///
/// ## Layout
///
/// The widget measures the complete rendered page at its reference width,
/// including headers and the page number, then scales uniformly to the pane
/// so that all of it is visible without scrolling. A [MushafScale.readingBoost]
/// above 1 grows the page up to the full width, and it then scrolls up and
/// down, never sideways.
///
/// The system's text size does not apply to the page: its lines are fixed, like
/// a printed page. Use [MushafScale.readingBoost] for zoom.
///
/// See also:
/// - [MushafReaderController], for navigation and data access
/// - [MushafStyle], for customizing appearance
/// - [MushafReader], convenience widget with PageView navigation
class MushafPage extends StatefulWidget {
  /// The page number to display (1-604).
  final int page;

  /// The unified controller for data access and selection state.
  ///
  /// Without one, the page uses the package's own Quran data and keeps track of
  /// the highlighted ayah itself.
  final MushafReaderController? controller;

  /// The words of the page in another riwayah. Without one, the page shows the
  /// package's own.
  final MushafPageSource? pageSource;

  /// Widget to show while the page is loading.
  ///
  /// Defaults to [MushafLoading.none] (no built-in spinner).
  ///
  /// Host apps should pass their own indicator, e.g. Forui's
  /// `FCircularProgress.loader()`.
  final Widget? loadingWidget;

  /// Shown when the page could not be loaded.
  ///
  /// Defaults to a line of text and a button that tries again.
  final MushafErrorBuilder? errorBuilder;

  /// Called when an ayah is tapped. You then decide what to highlight.
  ///
  /// Without it, a tap highlights the ayah and a second tap clears it.
  ///
  /// Receives the global ayah id (1–6236). For a full [Ayah] model, use
  /// [MushafReader.onAyahTap] or fetch via [MushafReaderController.getAyah].
  final AyahIdTapCallback? onAyahIdTap;

  /// Callback invoked when an Ayah is long-pressed.
  final AyahIdLongPressCallback? onAyahIdLongPress;

  /// Styling options for the page.
  ///
  /// Controls highlight colors, scaling, and other visual aspects.
  /// See [MushafStyle] and [MushafScale] for configuration options.
  final MushafStyle? style;

  /// Callback invoked when a Surah header banner is tapped.
  ///
  /// Receives the Surah number (1-114).
  final SurahTapCallback? onTapSurahHeader;

  /// Callback invoked when a Surah header banner is long-pressed.
  final SurahTapCallback? onLongPressSurahHeader;

  /// Callback invoked when a Surah name (in page header) is tapped.
  final SurahTapCallback? onTapSurahName;

  /// Callback invoked when a Surah name (in page header) is long-pressed.
  final SurahTapCallback? onLongPressSurahName;

  /// Callback invoked when the Juz indicator is tapped.
  final JuzTapCallback? onTapJuz;

  /// Callback invoked when the Juz indicator is long-pressed.
  final JuzTapCallback? onLongPressJuz;

  /// Whether to hide the page header (surah name, page number, juz indicator).
  final bool? hideHeader;

  /// Whether ayahs can be tapped, selected, and visually highlighted.
  ///
  /// When `false`, ayah text is read-only (no tap targets or selection styling).
  /// Defaults to `true`.
  final bool enableAyahHighlight;

  /// Whether this page state should stay alive inside a [PageView].
  ///
  /// [MushafReader] sets this for a sliding window (current ±1) to limit RAM.
  /// Defaults to `false` for standalone [MushafPage] embeds.
  final bool keepAlive;

  /// Creates a MushafPage widget.
  ///
  /// [page] is required and must be in the range 1-604.
  const MushafPage({
    super.key,
    required this.page,
    this.controller,
    this.pageSource,
    this.loadingWidget,
    this.errorBuilder,
    this.onAyahIdTap,
    this.onAyahIdLongPress,
    this.style,
    this.onTapSurahHeader,
    this.onLongPressSurahHeader,
    this.onTapSurahName,
    this.onLongPressSurahName,
    this.onTapJuz,
    this.onLongPressJuz,
    this.hideHeader,
    this.enableAyahHighlight = true,
    this.keepAlive = false,
  }) : assert(
         page >= 1 && page <= MushafConstants.pageCount,
         'page must be 1 to 604',
       );

  @override
  State<MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<MushafPage>
    with AutomaticKeepAliveClientMixin {
  /// Height of the text on the taller of the two opening pages, at the
  /// reference width.
  ///
  /// Pages 1 and 2 face each other and hold a few lines each. With one height
  /// for both, their surah headers and page numbers are level.
  static const _openingTextHeight = 369.0;

  /// The highlighted ayah when there is no controller to keep it.
  int? _ownSelection;

  IQuranRepository get _repository =>
      widget.controller?.repository ?? BundledQuranRepository.shared;

  int? get _selectedAyahId => widget.controller == null
      ? _ownSelection
      : widget.controller!.selectedAyahId;

  @override
  bool get wantKeepAlive => widget.keepAlive;

  @override
  void didUpdateWidget(MushafPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.keepAlive != oldWidget.keepAlive) updateKeepAlive();
  }

  void _onAyahTap(int ayahId) {
    if (widget.onAyahIdTap case final onTap?) return onTap(ayahId);
    final selection = _selectedAyahId == ayahId ? null : ayahId;
    if (widget.controller case final controller?) {
      controller.selectAyah(selection);
    } else {
      setState(() => _ownSelection = selection);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return QuranDataBuilder<QuranPage>(
      request: (widget.page, widget.pageSource),
      repository: _repository,
      peek: (repository) => switch (widget.pageSource) {
        final source? => source.peekPage(widget.page),
        null => repository.peekCachedPage(widget.page),
      },
      load: (repository) => switch (widget.pageSource) {
        final source? => source.loadPage(widget.page),
        null => repository.getPage(widget.page),
      },
      loading: widget.loadingWidget ?? MushafLoading.none,
      errorBuilder: widget.errorBuilder ?? MushafErrorView.builder,
      builder: (context, data) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.noScaling, boldText: false),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: MushafLabels.of(context).page(widget.page),
          child: LayoutBuilder(
            builder: (context, constraints) =>
                _page(context, data, constraints),
          ),
        ),
      ),
    );
  }

  Widget _page(
    BuildContext context,
    QuranPage data,
    BoxConstraints constraints,
  ) {
    final style = widget.style ?? const MushafStyle();
    final scale = style.scale;
    final width = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : scale.referenceWidth;
    final height = constraints.maxHeight;

    // Font sizes in pixels rule out scaling the page as a whole. Such a page
    // scrolls when it is too tall.
    final fixedFonts =
        scale.ayahFontSize != null ||
        scale.basmalahFontSize != null ||
        scale.pageNumberFontSize != null;
    final layoutScale = fixedFonts
        ? resolvePageScale(
            scaleConfig: scale,
            availableWidth: width,
            availableHeight: height,
          )
        : 1.0;
    final layoutWidth = fixedFonts ? width : scale.referenceWidth;

    final paper = MushafInk.paper(context, style.backgroundColor);
    final ink = MushafInk.on(paper);
    final ayahFontSize = scale.getAyahFontSize(layoutScale);
    final ayahStyle = MushafTextStyleMerger.mergeAyahStyle(
      userStyle: style.ayahStyle,
      modifier: style.ayahStyleModifier,
      pageNumber: widget.page,
      baseSize: ayahFontSize,
      color: ink,
      family: data.fontFamily,
    );
    final activeStyle =
        style.activeAyahStyle != null || style.activeAyahStyleModifier != null
        ? MushafTextStyleMerger.mergeAyahStyle(
            userStyle: style.activeAyahStyle,
            modifier: style.activeAyahStyleModifier,
            pageNumber: widget.page,
            baseSize: ayahFontSize,
            color: ink,
            family: data.fontFamily,
          )
        : ayahStyle.copyWith(
            backgroundColor: style.highlightColor,
            // Text without a colour of its own stays readable on the highlight.
            color: ayahStyle.color == ink
                ? MushafInk.on(
                    MushafInk.paper(
                      context,
                      style.highlightColor,
                      under: paper,
                    ),
                  )
                : null,
          );

    Widget text() => ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: widget.page <= 2 ? _openingTextHeight * layoutScale : 0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...MushafPageSurahBlocks.build(
            data: data,
            repository: _repository,
            width: layoutWidth,
            scale: layoutScale,
            defaultAyahStyle: ayahStyle,
            activeStyle: activeStyle,
            mushafStyle: style,
            basmalahFontSize: scale.getBasmalahFontSize(layoutScale),
            basmalahGlyph: widget.controller?.basmalah,
            enableAyahHighlight: widget.enableAyahHighlight,
            selectedAyahId: _selectedAyahId,
            onAyahSelection: _onAyahTap,
            onAyahLongPress: widget.onAyahIdLongPress,
            onTapSurahHeader: widget.onTapSurahHeader,
            onLongPressSurahHeader: widget.onLongPressSurahHeader,
          ),
        ],
      ),
    );

    final page = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.hideHeader != true)
          SizedBox(
            width: layoutWidth,
            // Keeps the headers of facing pages apart.
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20 * layoutScale),
              child: _header(data, layoutScale),
            ),
          ),
        const SizedBox(height: 8),
        if (widget.enableAyahHighlight && widget.controller != null)
          ListenableBuilder(
            listenable: widget.controller!.selection,
            builder: (context, _) => text(),
          )
        else
          text(),
        // The page as a whole already carries its number.
        ExcludeSemantics(
          child: PageNumberWidget(
            page: widget.page,
            fontSize: scale.getPageNumberFontSize(layoutScale),
            textStyle: style.pageNumberStyle,
            styleModifier: style.pageNumberStyleModifier,
          ),
        ),
      ],
    );

    final content = SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: WheelZoomScope.listenInside(
        context,
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: height.isFinite ? height : 0),
          child: fixedFonts
              ? SizedBox(width: width, child: page)
              : MushafPageFit(
                  viewport: Size(width, height),
                  scale: scale,
                  child: page,
                ),
        ),
      ),
    );
    return MushafInk(
      paper: paper,
      child: style.backgroundColor == null
          ? content
          : ColoredBox(color: style.backgroundColor!, child: content),
    );
  }

  /// The surah name and the juz, above the text.
  Widget _header(QuranPage data, double scale) {
    final style = widget.style ?? const MushafStyle();
    return Row(
      textDirection: TextDirection.rtl,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (data.surahs.isNotEmpty)
          SurahNameWidget(
            surahData: MushafPageSurahBlocks.surahOf(
              data.surahs.first,
              _repository,
            ),
            fontSize: 16 * scale,
            textStyle: style.surahNameStyle,
            styleModifier: style.surahNameStyleModifier,
            onTap: widget.onTapSurahName,
            onLongPress: widget.onLongPressSurahName,
          ),
        JuzWidget(
          number: data.juzNumber,
          repository: _repository,
          fontSize: 32 * scale,
          textStyle: style.juzStyle,
          styleModifier: style.juzStyleModifier,
          onTap: widget.onTapJuz,
          onLongPress: widget.onLongPressJuz,
        ),
      ],
    );
  }
}
