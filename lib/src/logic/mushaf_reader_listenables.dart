import 'package:flutter/foundation.dart';
import 'package:mushaf_reader/src/data/models/mushaf_page_info.dart';

/// Tells listeners when the highlighted verse changes, and nothing else.
abstract interface class MushafSelectionListenable implements Listenable {
  /// The highlighted verse's global id, or `null` when there is none.
  int? get selectedAyahId;
}

/// Tells listeners when the page or its details change, and nothing else.
///
/// Use it for page numbers, juz labels and other text around the reader.
abstract interface class MushafPageListenable implements Listenable {
  /// The page on screen (1–604). With two pages, the first of them.
  int get currentPage;

  /// The pages on screen. The second is `null` when one page is shown.
  (int, int?) get currentPages;

  /// Details of [currentPage]. `null` until they are loaded.
  MushafPageInfo? get currentPageInfo;

  /// Details of both pages in [currentPages].
  (MushafPageInfo?, MushafPageInfo?) get currentPagesInfo;

  /// Pages shown side by side: 1 or 2.
  int get pagesPerViewport;
}

/// The controller's private side of [MushafSelectionListenable].
class MushafSelectionNotifier extends ChangeNotifier
    implements MushafSelectionListenable {
  int? _selectedAyahId;

  @override
  int? get selectedAyahId => _selectedAyahId;

  set selectedAyahId(int? value) {
    if (_selectedAyahId == value) return;
    _selectedAyahId = value;
    notifyListeners();
  }
}

/// The controller's private side of [MushafPageListenable].
class MushafPageNotifier extends ChangeNotifier
    implements MushafPageListenable {
  /// Starts on [currentPage] with nothing loaded.
  MushafPageNotifier(this.currentPage, this.pagesPerViewport);

  @override
  int currentPage;

  @override
  int pagesPerViewport;

  @override
  (int, int?) get currentPages =>
      (currentPage, pagesPerViewport == 2 ? currentPage + 1 : null);

  @override
  (MushafPageInfo?, MushafPageInfo?) currentPagesInfo = (null, null);

  @override
  MushafPageInfo? get currentPageInfo => currentPagesInfo.$1;

  /// Tells listeners that something above changed.
  void notify() => notifyListeners();
}
