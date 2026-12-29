import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/callbacks.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style_extensions.dart';
import 'package:mushaf_reader/src/data/repository/mushaf_page_source.dart';
import 'package:mushaf_reader/src/logic/mushaf_reader_controller.dart';
import 'package:mushaf_reader/src/presentation/mushaf_error_view.dart';
import 'package:mushaf_reader/src/presentation/mushaf_loading.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/screens/mushaf_page.dart';
import 'package:mushaf_reader/src/presentation/widgets/wheel_zoom_scope.dart';

/// A convenient widget for displaying a complete Mushaf reader with navigation.
///
/// Supports single-page (`pagesPerViewport: 1`, default) or two-page spread
/// (`pagesPerViewport: 2`) layouts.
///
/// ## Desktop zoom
///
/// When [enablePointerZoom] is true (default):
/// - **Ctrl/⌘ + scroll** (mouse wheel or trackpad) zooms within
///   [MushafScale.minReadingBoost]–[MushafScale.maxReadingBoost]
/// - **Trackpad pinch**
/// - **Ctrl/⌘ + / − / 0** zoom in, out, and reset session zoom
///
/// Zoom never exceeds width-fit (no horizontal scrolling). Larger than
/// contain-fit enables vertical scroll on the page.
///
/// ## Quick Start
///
/// ```dart
/// MushafReader(
///   onAyahTap: (ayah) => print('Tapped ${ayah.reference}'),
/// )
/// ```
///
/// ## Two-page spread
///
/// ```dart
/// MushafReader(
///   pagesPerViewport: 2,
///   onAyahTap: (ayah) => print(ayah.reference),
///   onSpreadChanged: (info) => print(info.$1.pageNumber),
/// )
/// ```
///
/// See also:
/// - [MushafReaderController], for programmatic control
/// - [MushafPage], for single-page display
class MushafReader extends StatefulWidget {
  /// The controller for managing navigation and state.
  ///
  /// Without one, the reader creates its own.
  final MushafReaderController? controller;

  /// Mushaf pages shown per viewport: `1` (default) or `2`.
  final int pagesPerViewport;

  /// The words of the pages in another riwayah. Without one, the reader shows
  /// the package's own.
  final MushafPageSource? pageSource;

  /// The initial page to display (1-604).
  ///
  /// Only used when [controller] is not provided.
  final int initialPage;

  /// Whether to reverse page order within the [textDirection].
  final bool reverse;

  /// The reading direction for the Mushaf.
  ///
  /// Defaults to [TextDirection.rtl].
  final TextDirection textDirection;

  /// Callback invoked when an Ayah is tapped.
  final AyahTapCallback? onAyahTap;

  /// Callback invoked when an Ayah is long-pressed.
  final AyahLongPressCallback? onAyahLongPress;

  /// Called with the details of the page when it changes. One page only.
  ///
  /// A swipe, the controller and a screen reader all count as changes.
  final MushafPageChangedCallback? onPageChanged;

  /// Called with the page number when it changes. One page only.
  final void Function(int page)? onPageNumberChanged;

  /// Called with the details of both pages when they change. Two pages only.
  final MushafTwoPageChangedCallback? onSpreadChanged;

  /// Called with both page numbers when they change. Two pages only.
  final void Function((int, int) pages)? onSpreadPageNumbersChanged;

  /// Called once the reader has come to rest on another page.
  ///
  /// [onPageNumberChanged] fires halfway through a swipe. Use this one for work
  /// that would make the swipe stutter, such as saving the reading position.
  /// With two pages it gets the first of them.
  final void Function(int page)? onPageSettled;

  /// Styling options for the pages.
  final MushafStyle? style;

  /// Widget to show while the reader is initializing.
  final Widget? loadingWidget;

  /// Widget to show while individual pages are loading.
  final Widget? pageLoadingWidget;

  /// Shown when the Quran data could not be loaded, in place of the reader or
  /// of one page.
  ///
  /// Defaults to a line of text and a button that tries again.
  final MushafErrorBuilder? errorBuilder;

  /// Whether to hide the header (surah name, page number).
  final bool hideHeader;

  /// How to clip the page content.
  final Clip clipBehavior;

  /// Scroll physics for the page view.
  final ScrollPhysics? physics;

  /// Enables Ctrl/⌘+scroll, pinch, and Ctrl/⌘+±/0 session zoom.
  ///
  /// Defaults to `true`. Disable when the host owns zoom exclusively.
  final bool enablePointerZoom;

  /// Creates a MushafReader widget.
  const MushafReader({
    super.key,
    this.controller,
    this.pagesPerViewport = 1,
    this.pageSource,
    this.initialPage = 1,
    this.reverse = false,
    this.textDirection = TextDirection.rtl,
    this.onAyahTap,
    this.onAyahLongPress,
    this.onPageChanged,
    this.onPageNumberChanged,
    this.onSpreadChanged,
    this.onSpreadPageNumbersChanged,
    this.onPageSettled,
    this.style,
    this.loadingWidget,
    this.pageLoadingWidget,
    this.errorBuilder,
    this.hideHeader = false,
    this.clipBehavior = Clip.hardEdge,
    this.physics,
    this.enablePointerZoom = true,
  }) : assert(
         pagesPerViewport == 1 || pagesPerViewport == 2,
         'pagesPerViewport must be 1 or 2',
       );

  @override
  State<MushafReader> createState() => _MushafReaderState();
}

class _MushafReaderState extends State<MushafReader> {
  late MushafReaderController _controller;
  bool _isInitialized = false;
  Object? _error;

  late (int, int?) _reportedPages;
  late int _settledPage;

  /// The zoom when the running trackpad pinch began.
  double _pinchBaseBoost = 1;

  /// Whether the fingers on the trackpad moved apart enough to mean a pinch.
  bool _pinching = false;

  bool get _isTwoPage => widget.pagesPerViewport == 2;

  MushafScale get _baseScale => (widget.style ?? const MushafStyle()).scale;

  @override
  void initState() {
    super.initState();
    _attach(initialPage: widget.initialPage);
  }

  @override
  void didUpdateWidget(MushafReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      final page = _controller.currentPage;
      _detach(owned: oldWidget.controller == null);
      _attach(initialPage: page);
    } else if (widget.pagesPerViewport != oldWidget.pagesPerViewport) {
      _controller.pagesPerViewport = widget.pagesPerViewport;
      _realign();
    }
    if (widget.style?.scale.readingBoost !=
        oldWidget.style?.scale.readingBoost) {
      final controller = _controller;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controller.resetSessionReadingBoost(),
      );
    }
  }

  @override
  void dispose() {
    _detach(owned: widget.controller == null);
    super.dispose();
  }

  void _attach({required int initialPage}) {
    _controller =
        widget.controller ??
        MushafReaderController(
          initialPage: initialPage,
          pagesPerViewport: widget.pagesPerViewport,
        );
    _controller.pagesPerViewport = widget.pagesPerViewport;
    _reportedPages = _controller.currentPages;
    _settledPage = _controller.currentPage;
    _controller.page.addListener(_onControllerPageChanged);
    _isInitialized = _controller.isInitialized;
    _error = null;
    if (_isInitialized) {
      _start();
    } else {
      _load();
    }
  }

  void _detach({required bool owned}) {
    _controller.page.removeListener(_onControllerPageChanged);
    if (owned) _controller.dispose();
  }

  Future<void> _load() async {
    final controller = _controller;
    Object? error;
    try {
      await controller.ensureReady();
    } on Object catch (caught, stack) {
      error = caught;
      reportLoadError(
        widget.errorBuilder ?? MushafErrorView.builder,
        caught,
        stack,
        'the Quran data',
      );
    }
    if (!mounted || controller != _controller) return;
    setState(() {
      _error = error;
      _isInitialized = error == null;
    });
    if (error == null) _start();
  }

  void _start() {
    _realign();
    _controller.preloadAdjacentPages().ignore();
  }

  /// Puts the view back on the controller's page after the next layout.
  void _realign() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final view = _controller.pageController;
      final index = (_controller.currentPage - 1) ~/ widget.pagesPerViewport;
      if (view.hasClients && view.page?.round() != index) {
        view.jumpToPage(index);
      }
    });
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics is! PageMetrics) return false;
    // A touch also ends a scroll, with the view still between two pages.
    final view = metrics.page!;
    if ((view - view.round()).abs() > 0.01) return false;
    final page = view.round() * widget.pagesPerViewport + 1;
    if (page != _settledPage) {
      _settledPage = page;
      widget.onPageSettled?.call(page);
    }
    return false;
  }

  /// Runs for every change, whoever made it.
  void _onControllerPageChanged() {
    if (!mounted) return;
    setState(() {}); // Moves the pages that are kept alive.

    final pages = _controller.currentPages;
    if (pages == _reportedPages) return;
    _reportedPages = pages;
    _controller.preloadAdjacentPages().ignore();

    final (first, second) = pages;
    if (second != null) {
      widget.onSpreadPageNumbersChanged?.call((first, second));
    } else {
      widget.onPageNumberChanged?.call(first);
    }
    if (widget.onSpreadChanged != null || widget.onPageChanged != null) {
      _reportDetails(pages).ignore();
    }
  }

  Future<void> _reportDetails((int, int?) pages) async {
    final controller = _controller;
    final info = pages.$2 == null
        ? (await controller.getPageInfo(pages.$1), null)
        : await controller.getTwoPagesInfo(pages.$1);
    // The reader may have turned on while the details were loading.
    if (!mounted || pages != _reportedPages) return;
    if (pages.$2 == null) {
      widget.onPageChanged?.call(info.$1);
    } else {
      widget.onSpreadChanged?.call(info);
    }
  }

  Future<void> _report(int ayahId, void Function(Ayah ayah)? callback) async {
    final ayah = await _controller.getAyah(ayahId);
    if (mounted) callback?.call(ayah);
  }

  /// Pages next to the visible ones stay built, so turning back is smooth.
  bool _keepsAlive(int page) {
    final first = _controller.currentPage;
    return page >= first - 1 && page <= first + widget.pagesPerViewport;
  }

  MushafStyle _styleWithSessionBoost() {
    final base = widget.style ?? const MushafStyle();
    if (_controller.sessionReadingBoost.value == null) return base;
    return base.modify(
      scale: base.scale.copyWith(
        readingBoost: _controller.effectiveReadingBoost(scale: base.scale),
      ),
    );
  }

  void _zoom(double delta) =>
      _controller.nudgeReadingBoost(delta, scale: _baseScale);

  void _zoomIn() => _zoom(MushafScale.readingBoostStep);
  void _zoomOut() => _zoom(-MushafScale.readingBoostStep);
  void _zoomReset() => _controller.resetSessionReadingBoost();

  double get _zoomNow => _controller.effectiveReadingBoost(scale: _baseScale);

  void _startPinch() {
    _pinching = false;
    _pinchBaseBoost = _zoomNow;
  }

  void _pinchTo(double scale) => _zoom(_pinchBaseBoost * scale - _zoomNow);

  /// Desktop trackpads send these, for two-finger scrolling too.
  void _onPanZoomUpdate(PointerPanZoomUpdateEvent event) {
    _pinching = _pinching || (event.scale - 1).abs() > 0.05;
    if (_pinching) _pinchTo(event.scale);
  }

  void _onPointerSignal(PointerSignalEvent event) {
    final resolver = GestureBinding.instance.pointerSignalResolver;
    if (event is PointerScaleEvent) {
      // Browsers send these.
      resolver.register(event, (_) {
        if (event.scale == 1) _startPinch();
        _pinchTo(event.scale);
      });
    } else if (event is PointerScrollEvent &&
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed)) {
      resolver.register(event, (_) {
        final delta = -event.scrollDelta.dy.clamp(-80.0, 80.0) * 0.0015;
        if (delta != 0) _zoom(delta);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) {
      return (widget.errorBuilder ?? MushafErrorView.builder)(
        context,
        error,
        () {
          setState(() => _error = null);
          _load();
        },
      );
    }
    if (!_isInitialized) return widget.loadingWidget ?? MushafLoading.none;

    final pages = Directionality(
      textDirection: widget.textDirection,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: _onScrollEnd,
        child: ListenableBuilder(
          listenable: _controller.sessionReadingBoost,
          builder: (context, _) {
            final style = _styleWithSessionBoost();
            return PageView.builder(
              key: ValueKey((_controller, widget.pagesPerViewport)),
              controller: _controller.pageController,
              reverse: widget.reverse,
              clipBehavior: widget.clipBehavior,
              physics: widget.physics,
              itemCount: _isTwoPage
                  ? MushafConstants.twoPageSpreadCount
                  : MushafConstants.pageCount,
              onPageChanged: _controller.onPageChanged,
              itemBuilder: (context, index) => _isTwoPage
                  ? _spread(index * 2 + 1, style)
                  : _page(index + 1, style),
            );
          },
        ),
      ),
    );
    if (!widget.enablePointerZoom) return pages;

    return Listener(
      onPointerPanZoomStart: (_) => _startPinch(),
      onPointerPanZoomUpdate: _onPanZoomUpdate,
      child: CallbackShortcuts(
        bindings: {
          for (final (key, action) in [
            (LogicalKeyboardKey.equal, _zoomIn),
            (LogicalKeyboardKey.add, _zoomIn),
            (LogicalKeyboardKey.numpadAdd, _zoomIn),
            (LogicalKeyboardKey.minus, _zoomOut),
            (LogicalKeyboardKey.numpadSubtract, _zoomOut),
            (LogicalKeyboardKey.digit0, _zoomReset),
            (LogicalKeyboardKey.numpad0, _zoomReset),
          ]) ...{
            SingleActivator(key, control: true): action,
            SingleActivator(key, meta: true): action,
          },
        },
        child: Focus(
          child: WheelZoomScope(onSignal: _onPointerSignal, child: pages),
        ),
      ),
    );
  }

  Widget _page(int page, MushafStyle style) => RepaintBoundary(
    child: MushafPage(
      key: ValueKey(page),
      page: page,
      controller: _controller,
      pageSource: widget.pageSource,
      keepAlive: _keepsAlive(page),
      style: style,
      loadingWidget: widget.pageLoadingWidget,
      errorBuilder: widget.errorBuilder,
      hideHeader: widget.hideHeader,
      onAyahIdTap: widget.onAyahTap == null
          ? null
          : (ayahId) => _report(ayahId, widget.onAyahTap),
      onAyahIdLongPress: widget.onAyahLongPress == null
          ? null
          : (ayahId) => _report(ayahId, widget.onAyahLongPress),
    ),
  );

  Widget _spread(int firstPage, MushafStyle style) => Row(
    children: [
      Expanded(child: _page(firstPage, style)),
      Expanded(child: _page(firstPage + 1, style)),
    ],
  );
}
