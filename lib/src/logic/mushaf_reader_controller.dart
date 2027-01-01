import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/core/mushaf_page_range_layout.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/ayah_reference.dart';
import 'package:mushaf_reader/src/data/models/hizb.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/mushaf_page_info.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/logic/mushaf_reader_listenables.dart';
import 'package:mushaf_reader/src/logic/quran_search.dart' as quran_search;

/// Moves the reader, highlights verses and answers questions about the Quran.
///
/// ```dart
/// final controller = MushafReaderController(initialPage: 50);
///
/// controller.nextPage(animate: true);
/// await controller.jumpToAyah(262, select: true);
/// final results = await controller.search('البقرة ٢٥٥');
/// ```
///
/// Call [dispose] when you are done. It leaves a `pageController` or
/// `repository` that you passed in open, because they are yours.
///
/// Listen to [page] or [selection] when only one of them matters, and to the
/// controller itself for everything.
class MushafReaderController implements Listenable {
  /// Creates a controller that opens on [initialPage].
  ///
  /// [pagesPerViewport] is 1, or 2 for facing pages. [repository] replaces the
  /// Quran data that ships with the package.
  ///
  /// Loading starts at once. A failure reaches whoever awaits [ensureReady].
  MushafReaderController({
    PageController? pageController,
    this.initialPage = 1,
    int pagesPerViewport = 1,
    IQuranRepository? repository,
  }) : _pageController = pageController,
       _ownsPageController = pageController == null,
       _repo = repository ?? BundledQuranRepository.shared {
    RangeError.checkValueInInterval(
      initialPage,
      1,
      MushafConstants.pageCount,
      'initialPage',
    );
    RangeError.checkValueInInterval(pagesPerViewport, 1, 2, 'pagesPerViewport');
    _page = MushafPageNotifier(
      _firstPageOfView(initialPage, pagesPerViewport),
      pagesPerViewport,
    );
    if (!_initNow()) ensureReady().ignore();
  }

  /// Creates a controller for a test, with a stand-in for the Quran data.
  @visibleForTesting
  MushafReaderController.withRepository({
    required IQuranRepository repository,
    PageController? pageController,
    int initialPage = 1,
    int pagesPerViewport = 1,
  }) : this(
         repository: repository,
         pageController: pageController,
         initialPage: initialPage,
         pagesPerViewport: pagesPerViewport,
       );

  /// The page this controller opened on.
  final int initialPage;

  final IQuranRepository _repo;
  final bool _ownsPageController;
  PageController? _pageController;

  late final MushafPageNotifier _page;
  final _selection = MushafSelectionNotifier();

  /// Changes of the highlighted verse only.
  MushafSelectionListenable get selection => _selection;

  /// Changes of the page and its details only.
  MushafPageListenable get page => _page;

  /// Zoom chosen while reading, by Ctrl/⌘ + scroll, pinch or the keyboard.
  ///
  /// `null` means the style's [MushafScale.readingBoost] applies.
  final ValueNotifier<double?> sessionReadingBoost = ValueNotifier(null);

  late final Listenable _merged = Listenable.merge([
    _selection,
    _page,
    sessionReadingBoost,
  ]);

  bool _isInitialized = false;
  Future<void>? _initializing;
  String? _basmalah;
  Map<int, Juz> _juzs = const {};
  Map<int, Hizb> _hizbs = const {};
  Map<int, Surah> _surahs = const {};
  bool _notificationScheduled = false;
  bool _disposed = false;

  /// Where a running page animation will stop.
  int? _animationTarget;

  /// Counts slides, so one that was cut short knows whether another began.
  int _slides = 0;

  /// Waits until surahs, juzs, hizbs and the first page are loaded.
  ///
  /// Throws what the repository threw. The next call tries again.
  Future<void> ensureReady() {
    if (_isInitialized) return Future.value();
    return _initializing ??= _init().whenComplete(() => _initializing = null);
  }

  Future<void> _init() async {
    await _repo.ensureReady();
    if (_disposed) return;
    if (_initNow()) return _notifyPage();
    final basmalah = await _repo.getBasmalah();
    final juzs = await _repo.getJuzs();
    final hizbs = await _repo.getHizbs();
    final surahs = await _repo.getAllSurahs();
    if (_disposed) return;
    _fill(basmalah, juzs, hizbs, surahs);
    await loadCurrentPageInfo();
    if (!_disposed) _isInitialized = true;
  }

  /// Skips the wait, and the blank first frame, when all data is at hand.
  bool _initNow() {
    final basmalah = _repo.getBasmalahSync();
    if (basmalah == null || _repo.peekCachedPage(currentPage) == null) {
      return false;
    }
    _fill(
      basmalah,
      _repo.getJuzsSync().values,
      _repo.getHizbsSync().values,
      _repo.getSurahsSync(),
    );
    _page.currentPagesInfo = _pagesInfoNow(currentPage)!;
    _isInitialized = true;
    return true;
  }

  void _fill(
    String basmalah,
    Iterable<Juz> juzs,
    Iterable<Hizb> hizbs,
    Iterable<Surah> surahs,
  ) {
    _basmalah = basmalah;
    _juzs = {for (final juz in juzs) juz.number: juz};
    _hizbs = {for (final hizb in hizbs) hizb.number: hizb};
    _surahs = {for (final surah in surahs) surah.number: surah};
  }

  /// A host may turn the page while Flutter builds widgets. Listeners cannot
  /// rebuild then, so they are told right after that frame.
  void _notifyPage() {
    if (_disposed || _notificationScheduled) return;
    if (!_isBuilding) {
      _page.notify();
      return;
    }
    _notificationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notificationScheduled = false;
      if (!_disposed) _page.notify();
    });
  }

  static bool get _isBuilding {
    try {
      return SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks;
    } on Object {
      // A plain unit test has no binding, and nothing to build either.
      return false;
    }
  }

  @override
  void addListener(VoidCallback listener) => _merged.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _merged.removeListener(listener);

  /// The basmalah in its page font, or `null` before [ensureReady].
  String? get basmalah => _basmalah;

  /// The page on screen (1–604). With two pages, the first of them.
  int get currentPage => _page.currentPage;

  /// The pages on screen. The second is `null` when one page is shown.
  (int, int?) get currentPages => _page.currentPages;

  /// Details of [currentPage]. `null` until they are loaded.
  MushafPageInfo? get currentPageInfo => _page.currentPageInfo;

  /// Details of both pages in [currentPages].
  (MushafPageInfo?, MushafPageInfo?) get currentPagesInfo =>
      _page.currentPagesInfo;

  /// Whether [ensureReady] has finished.
  bool get isInitialized => _isInitialized;

  /// The page view's own controller, for a custom page view.
  PageController get pageController =>
      _pageController ??= _CurrentPageController(this);

  /// Where this controller gets its data.
  IQuranRepository get repository => _repo;

  /// The highlighted verse's global id, or `null` when there is none.
  int? get selectedAyahId => _selection.selectedAyahId;

  /// Pages shown side by side: 1 or 2.
  int get pagesPerViewport => _page.pagesPerViewport;

  set pagesPerViewport(int value) {
    RangeError.checkValueInInterval(value, 1, 2, 'pagesPerViewport');
    if (value == pagesPerViewport) return;
    final page = currentPage;
    _page.pagesPerViewport = value;
    _animationTarget = null;
    // The same page is at another position in a view of facing pages.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_disposed) _movePageView();
    });
    _show(_firstPageOfView(page, value), always: true);
  }

  static int _firstPageOfView(int page, int pagesPerViewport) =>
      (page - 1) ~/ pagesPerViewport * pagesPerViewport + 1;

  int _viewIndex(int page) => (page - 1) ~/ pagesPerViewport;

  void _movePageView() {
    if (_pageController?.hasClients ?? false) {
      _pageController!.jumpToPage(_viewIndex(currentPage));
    }
  }

  /// Makes [page] the current one and gets its details.
  void _show(int page, {bool always = false}) {
    if (page == currentPage && !always) return;
    _page
      ..currentPage = page
      ..currentPagesInfo = _pagesInfoNow(page) ?? (null, null);
    _notifyPage();
    if (currentPageInfo == null) loadCurrentPageInfo().ignore();
  }

  /// Goes to a page (1–604) without animation.
  ///
  /// Does nothing outside 1–604.
  void jumpToPage(int pageNumber) {
    if (pageNumber < 1 || pageNumber > MushafConstants.pageCount) return;
    _animationTarget = null;
    _show(_firstPageOfView(pageNumber, pagesPerViewport));
    _movePageView();
  }

  /// Slides to a page (1–604).
  ///
  /// Does nothing outside 1–604. [currentPage] changes at once, so calling
  /// this again before the slide ends continues from the new page.
  Future<void> animateToPage(
    int pageNumber, {
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeInOut,
  }) async {
    if (pageNumber < 1 || pageNumber > MushafConstants.pageCount) return;
    final target = _firstPageOfView(pageNumber, pagesPerViewport);
    _show(target);
    if (!pageController.hasClients) return;
    _animationTarget = target;
    final slide = ++_slides;
    await pageController.animateToPage(
      _viewIndex(target),
      duration: duration,
      curve: curve,
    );
    if (_disposed || slide != _slides || _animationTarget == null) return;
    _animationTarget = null;
    // A touch stops the slide early, and the view stays near another page.
    if (!pageController.hasClients) return;
    if (pageController.page?.round() case final index?) onPageChanged(index);
  }

  /// Goes one page forward, or one spread when two pages are shown.
  ///
  /// Does nothing on the last page.
  Future<void> nextPage({bool animate = false}) => _turn(1, animate);

  /// Goes one page back, or one spread when two pages are shown.
  ///
  /// Does nothing on the first page.
  Future<void> previousPage({bool animate = false}) => _turn(-1, animate);

  Future<void> _turn(int direction, bool animate) async {
    final target = currentPage + direction * pagesPerViewport;
    if (animate) return animateToPage(target);
    jumpToPage(target);
  }

  /// Goes to the page of a verse, and highlights it when [select] is true.
  Future<void> jumpToAyah(int ayahId, {bool select = false}) async {
    final target = await _repo.getPageForAyah(ayahId);
    if (_disposed) return;
    jumpToPage(target);
    if (select) selectAyah(ayahId);
  }

  /// Goes to the first page of a surah.
  Future<void> jumpToSurah(int surahNumber) async =>
      _jumpIfOpen(await _repo.getStartPageForSurah(surahNumber));

  /// Goes to the first page of a juz.
  Future<void> jumpToJuz(int juzNumber) async =>
      _jumpIfOpen(await _repo.getJuzStartPage(juzNumber));

  /// Goes to the first page of a hizb.
  Future<void> jumpToHizb(int hizbNumber) async =>
      _jumpIfOpen(await _repo.getHizbStartPage(hizbNumber));

  void _jumpIfOpen(int page) {
    if (!_disposed) jumpToPage(page);
  }

  /// Tells the controller that the reader swiped to view [index].
  ///
  /// `MushafReader` calls this. Call it from `PageView.onPageChanged` when you
  /// build your own page view. Returns whether the page changed.
  bool onPageChanged(int index) {
    final page = index * pagesPerViewport + 1;
    // A slide across several pages passes over the ones in between.
    if (_animationTarget != null && page != _animationTarget) return false;
    if (page == currentPage) return false;
    _show(page);
    return true;
  }

  /// Highlights a verse (1–6236), or clears the highlight with `null`.
  void selectAyah(int? ayahId) {
    if (ayahId != null) {
      RangeError.checkValueInInterval(
        ayahId,
        1,
        MushafConstants.ayahCount,
        'ayahId',
      );
    }
    _selection.selectedAyahId = ayahId;
  }

  /// Removes the highlight.
  void clearSelection() => selectAyah(null);

  /// Highlights the verse after the highlighted one and shows its page.
  ///
  /// With no highlight it takes the first verse on the current page. Returns
  /// the new verse, or `null` at the end of the Quran, or when the reader
  /// moved on before the verse was loaded.
  Future<Ayah?> selectNextAyah() => _selectNeighbour(1);

  /// Highlights the verse before the highlighted one and shows its page.
  ///
  /// Works like [selectNextAyah], in the other direction.
  Future<Ayah?> selectPreviousAyah() => _selectNeighbour(-1);

  Future<Ayah?> _selectNeighbour(int step) async {
    final from = selectedAyahId;
    final onPage = currentPage;
    final Ayah ayah;
    if (from == null) {
      ayah = await firstAyahOnPage(onPage);
    } else {
      final id = from + step;
      if (id < 1 || id > MushafConstants.ayahCount) return null;
      ayah = await getAyah(id);
    }
    final movedOn = selectedAyahId != from || currentPage != onPage;
    if (_disposed || movedOn) return null;
    selectAyah(ayah.ayahId);
    jumpToPage(ayah.page);
    return ayah;
  }

  /// The first verse on [pageNumber].
  Future<Ayah> firstAyahOnPage(int pageNumber) async {
    final page = await getPage(pageNumber);
    return getAyah(MushafPageRangeLayout.orderedAyahIdsOnPage(page).first);
  }

  /// Frees what this controller created.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_ownsPageController) _pageController?.dispose();
    _selection.dispose();
    _page.dispose();
    sessionReadingBoost.dispose();
  }

  /// The zoom in use: [sessionReadingBoost], or the one from [scale].
  double effectiveReadingBoost({required MushafScale scale}) {
    if (scale.ayahFontSize != null) return 1;
    return (sessionReadingBoost.value ?? scale.readingBoost).clamp(
      scale.minReadingBoost,
      scale.maxReadingBoost,
    );
  }

  /// Zooms in by [delta], or out when it is negative.
  ///
  /// [MushafScale.readingBoostStep] is the step the keyboard uses.
  void nudgeReadingBoost(double delta, {required MushafScale scale}) {
    if (_disposed) return;
    sessionReadingBoost.value = (effectiveReadingBoost(scale: scale) + delta)
        .clamp(scale.minReadingBoost, scale.maxReadingBoost);
  }

  /// Returns to the zoom that the style asks for.
  void resetSessionReadingBoost() {
    if (!_disposed) sessionReadingBoost.value = null;
  }

  /// Finds places and verses from one search box, such as `2:255`,
  /// `البقرة ٢٥٥`, `juz 5`, `kahf` or any words of the Quran.
  ///
  /// See [quran_search.searchQuran] for everything it understands.
  Future<List<quran_search.QuranSearchResult>> search(
    String input, {
    int maxSurahs = 6,
    int maxAyahs = 20,
    quran_search.AyahLookup? ayahOf,
  }) => quran_search.searchQuran(
    _repo,
    input,
    maxSurahs: maxSurahs,
    maxAyahs: maxAyahs,
    ayahOf: ayahOf,
  );

  /// Verses whose text contains [query], in Quran order.
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) => _repo.searchAyahs(
    query,
    surahNumber: surahNumber,
    maxResults: maxResults,
  );

  /// Prepares search, so the first result comes sooner. Optional.
  Future<void> warmUpSearchIndex() => _repo.warmUpSearchIndex();

  /// All 114 surahs in order.
  Future<List<Surah>> getAllSurahs() => _repo.getAllSurahs();

  /// A surah (1–114).
  Future<Surah?> getSurah(int surahNumber) => _repo.getSurah(surahNumber);

  /// A surah without waiting, or `null` before [ensureReady].
  Surah? getSurahSync(int surahNumber) => _surahs[surahNumber];

  /// The first page of a surah.
  Future<int> getStartPageForSurah(int surahNumber) =>
      _repo.getStartPageForSurah(surahNumber);

  /// The first page of a surah without waiting.
  int? getStartPageForSurahSync(int surahNumber) =>
      _surahs[surahNumber]?.startPage;

  /// A verse by its global id (1–6236).
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) =>
      _repo.getAyah(ayahId, removeNewLines);

  /// A verse by its surah and its number in that surah.
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]) => _repo.getAyahBySurah(surah, ayahInSurah, removeNewLines);

  /// The verse at [reference], or `null` when the Hafs Mushaf has none there.
  ///
  /// Use this for numbers from outside, such as another recitation's timings.
  Future<Ayah?> getAyahOrNull(AyahReference reference) async =>
      reference.isValid
      ? _repo.getAyahBySurah(reference.surah, reference.ayah)
      : null;

  /// The page (1–604) that a verse is on.
  Future<int> getPageForAyah(int ayahId) => _repo.getPageForAyah(ayahId);

  /// The basmalah in its page font.
  Future<String> getBasmalah() async => _basmalah ?? await _repo.getBasmalah();

  /// A juz (1–30).
  Future<Juz> getJuz(int number) => _repo.getJuz(number);

  /// All 30 juzs in order.
  Future<List<Juz>> getJuzs() => _repo.getJuzs();

  /// The first page of a juz.
  Future<int> getJuzStartPage(int juzNumber) =>
      _repo.getJuzStartPage(juzNumber);

  /// A juz without waiting, or `null` before [ensureReady].
  Juz? getJuzSync(int juzNumber) => _juzs[juzNumber];

  /// The first and last verse of a juz, by global id.
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber) =>
      _repo.juzAyahBounds(juzNumber);

  /// The juz (1–30) that a verse is in, or `null` before [ensureReady].
  int? juzNumberForAyah(int ayahId) =>
      _divisionOf(ayahId, MushafConstants.juzCount, juzAyahBounds);

  /// A hizb (1–60).
  Future<Hizb> getHizb(int number) => _repo.getHizb(number);

  /// All 60 hizbs in order.
  Future<List<Hizb>> getHizbs() => _repo.getHizbs();

  /// The first page of a hizb.
  Future<int> getHizbStartPage(int hizbNumber) =>
      _repo.getHizbStartPage(hizbNumber);

  /// A hizb without waiting, or `null` before [ensureReady].
  Hizb? getHizbSync(int hizbNumber) => _hizbs[hizbNumber];

  /// The first and last verse of a hizb, by global id.
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber) =>
      _repo.hizbAyahBounds(hizbNumber);

  /// The hizb (1–60) that a verse is in, or `null` before [ensureReady].
  int? hizbNumberForAyah(int ayahId) =>
      _divisionOf(ayahId, MushafConstants.hizbCount, hizbAyahBounds);

  static int? _divisionOf(
    int ayahId,
    int count,
    ({int startAyahId, int endAyahId})? Function(int number) boundsOf,
  ) {
    for (var number = 1; number <= count; number++) {
      final bounds = boundsOf(number);
      if (bounds == null) continue;
      if (ayahId >= bounds.startAyahId && ayahId <= bounds.endAyahId) {
        return number;
      }
    }
    return null;
  }

  /// Everything needed to draw a page (1–604).
  Future<QuranPage> getPage(int pageNumber) => _repo.getPage(pageNumber);

  /// Global ids of the verses on a page, in reading order.
  Future<List<int>> orderedAyahIdsOnPage(int pageNumber) async =>
      MushafPageRangeLayout.orderedAyahIdsOnPage(await getPage(pageNumber));

  /// Details of a page (1–604).
  Future<MushafPageInfo> getPageInfo(int pageNumber) async =>
      _pageInfo(await getPage(pageNumber));

  /// Details of a page and of the one after it, if there is one.
  Future<(MushafPageInfo, MushafPageInfo?)> getTwoPagesInfo(
    int pageNumber,
  ) async => (
    await getPageInfo(pageNumber),
    pageNumber < MushafConstants.pageCount
        ? await getPageInfo(pageNumber + 1)
        : null,
  );

  /// Loads the details of the pages on screen again.
  Future<MushafPageInfo> loadCurrentPageInfo() async {
    final (first, second) = currentPages;
    final info = second == null
        ? (await getPageInfo(first), null)
        : await getTwoPagesInfo(first);
    if (!_disposed && currentPages == (first, second)) {
      _page.currentPagesInfo = info;
      _notifyPage();
    }
    return info.$1;
  }

  (MushafPageInfo, MushafPageInfo?)? _pagesInfoNow(int pageNumber) {
    final first = _repo.peekCachedPage(pageNumber);
    if (first == null) return null;
    if (pagesPerViewport == 1) return (_pageInfo(first), null);
    final second = _repo.peekCachedPage(pageNumber + 1);
    return second == null ? null : (_pageInfo(first), _pageInfo(second));
  }

  MushafPageInfo _pageInfo(QuranPage page) {
    final ayahIds = MushafPageRangeLayout.orderedAyahIdsOnPage(page);
    return MushafPageInfo(
      pageNumber: page.pageNumber,
      juzNumber: page.juzNumber,
      hizbNumber: ayahIds.isEmpty ? null : hizbNumberForAyah(ayahIds.first),
      surahNumbers: [for (final block in page.surahs) block.surahNumber],
      surahNames: [
        for (final block in page.surahs)
          _surahs[block.surahNumber]?.displayName ?? block.glyph,
      ],
      firstAyahId: ayahIds.firstOrNull ?? 0,
      lastAyahId: ayahIds.lastOrNull ?? 0,
      ayahIds: ayahIds,
    );
  }

  /// Loads the pages around the current one, so turning to them is instant.
  Future<void> preloadAdjacentPages({int? count}) {
    final reach = count ?? pagesPerViewport + 1;
    return preloadPages([
      for (var page = currentPage - reach; page <= currentPage + reach; page++)
        if (page >= 1 && page <= MushafConstants.pageCount) page,
    ]);
  }

  /// Loads [pageNumbers] into the repository's cache.
  Future<void> preloadPages(List<int> pageNumbers) async {
    await Future.wait(pageNumbers.map(getPage));
  }
}

/// Starts every new page view on the page the reader is on.
///
/// A plain [PageController] keeps the page it was created with, and a reader
/// that is shown again, or changes to two pages, would start there.
class _CurrentPageController extends PageController {
  _CurrentPageController(this._reader) : super(keepPage: false);

  final MushafReaderController _reader;

  @override
  int get initialPage => _reader._viewIndex(_reader.currentPage);
}
