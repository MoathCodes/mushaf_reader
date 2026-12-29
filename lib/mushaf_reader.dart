/// A minimal Flutter building block for rendering Medina Mushaf pages.
///
/// `mushaf_reader` focuses on authentic Uthmanic script via QCF4 page fonts,
/// bundled Quran data, and composable widgets. It does **not** ship an app
/// shell, settings, audio, tafsir, bookmarks, or theming beyond [MushafStyle]
/// hooks — you bring those.
///
/// ## Quick start
///
/// ```dart
/// MushafReader(
///   onAyahTap: (ayah) => print(ayah.reference),
/// )
/// ```
///
/// Nothing needs to be set up first. [MushafReaderLibrary.ensureInitialized]
/// loads the data before the first frame, if you want that.
///
/// For full control, use [MushafPage] with your own [PageView] or
/// [MushafReaderController] for navigation and data access.
///
/// ### Callback naming
///
/// - [MushafReader] (`pagesPerViewport: 1` or `2`): [AyahTapCallback]
///   (`onAyahTap`) delivers a full [Ayah].
/// - [MushafPage]: [AyahIdTapCallback] (`onAyahIdTap`) delivers the global
///   ayah id only — use the controller or repository to resolve the model.
///
/// See also: [MushafReaderLibrary], [MushafReader], [MushafPage],
/// [MushafReaderController], [MushafConstants].
library;

import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';

export 'src/core/arabic_ordinals.dart';
export 'src/core/arabic_search_normalize.dart';
export 'src/core/callbacks.dart';
export 'src/core/extensions.dart';
export 'src/core/fonts.dart'
    show MushafBaseFontSizes, MushafFonts, MushafTextStyleMerger;
export 'src/core/mushaf_constants.dart';
export 'src/core/mushaf_layout.dart' show mushafReferencePageHeight;
export 'src/core/mushaf_page_range_layout.dart';
export 'src/data/models/ayah.dart';
export 'src/data/models/ayah_fragment.dart';
export 'src/data/models/ayah_reference.dart';
export 'src/data/models/hizb.dart';
export 'src/data/models/juz.dart';
export 'src/data/models/mushaf_page_info.dart';
export 'src/data/models/mushaf_style.dart';
export 'src/data/models/mushaf_style_extensions.dart';
export 'src/data/models/quran_page.dart';
export 'src/data/models/revelation_type.dart';
export 'src/data/models/surah.dart';
export 'src/data/models/surah_block.dart';
export 'src/data/repository/bundled_quran_repository.dart';
export 'src/data/repository/i_quran_repo.dart';
export 'src/data/repository/mushaf_page_source.dart';
export 'src/logic/mushaf_reader_controller.dart';
export 'src/logic/mushaf_reader_listenables.dart'
    show MushafPageListenable, MushafSelectionListenable;
export 'src/logic/quran_search.dart';
export 'src/presentation/mushaf_error_view.dart';
export 'src/presentation/mushaf_labels.dart';
export 'src/presentation/mushaf_loading.dart' show MushafLoading;
export 'src/presentation/screens/mushaf_page.dart';
export 'src/presentation/screens/mushaf_reader.dart';
export 'src/presentation/widgets/ayah_widget.dart';
export 'src/presentation/widgets/basmalah_widget.dart';
export 'src/presentation/widgets/juz_widget.dart';
export 'src/presentation/widgets/mushaf_page_range.dart';
export 'src/presentation/widgets/page_number_widget.dart';
export 'src/presentation/widgets/surah_header_widget.dart';
export 'src/presentation/widgets/surah_name_widget.dart';

/// Loads the package's Quran data ahead of time.
///
/// Optional. Widgets and controllers load it themselves, but then the first
/// frame is empty for a moment:
///
/// ```dart
/// Future<void> main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   await MushafReaderLibrary.ensureInitialized();
///   runApp(const MyApp());
/// }
/// ```
abstract final class MushafReaderLibrary {
  /// Whether the data is loaded.
  static bool get isInitialized => BundledQuranRepository.shared.isReady;

  /// Loads the data, once. After a failure the next call tries again.
  static Future<void> ensureInitialized() =>
      BundledQuranRepository.shared.ensureReady();
}
