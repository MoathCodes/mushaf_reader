import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/hizb.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';

/// Where the reader gets its Quran data.
///
/// The package uses [BundledQuranRepository] unless you pass your own. Write
/// your own to serve another data source; the widgets and the controller only
/// use this interface.
///
/// A repository belongs to whoever creates it. Controllers and widgets use the
/// one you pass but never close it, so several of them can share one.
abstract class IQuranRepository {
  /// Loads what the synchronous getters need. Every other method waits for it.
  ///
  /// Safe to call many times, also at the same time. After a failure the next
  /// call must try again.
  Future<void> ensureReady();

  /// Retrieves all 114 Surahs.
  ///
  /// Returns a list of [Surah] objects ordered by Surah number.
  /// Useful for building surah index navigation.
  Future<List<Surah>> getAllSurahs();

  /// Retrieves an Ayah by its global unique ID.
  ///
  /// [ayahId] must be in the range 1-6236.
  ///
  /// [removeNewLines] controls whether newline characters in the glyph
  /// text are removed. Defaults to `true` for inline display.
  ///
  /// Throws an [ArgumentError] if the Ayah is not found.
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]);

  /// Retrieves an Ayah by its Surah and verse number.
  ///
  /// [surah] must be in the range 1-114.
  /// [ayahInSurah] must be a valid verse number for the given Surah.
  ///
  /// [removeNewLines] controls whether newline characters in the glyph
  /// text are removed. Defaults to `true` for inline display.
  ///
  /// Throws an [ArgumentError] if the Ayah is not found.
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]);

  /// Retrieves the Basmalah glyph text.
  ///
  /// Returns the QCF4-encoded glyph for "Bismillah ir-Rahman ir-Raheem"
  /// to be displayed at the start of Surahs.
  ///
  /// This should be rendered with the Basmalah font (QCF4_BSML).
  Future<String> getBasmalah();

  /// Gets the Basmalah glyph synchronously from cache.
  ///
  /// Returns null if not cached. Call [ensureReady] first.
  String? getBasmalahSync();

  /// Retrieves a Juz by its number.
  ///
  /// [number] must be in the range 1-30.
  ///
  /// Returns the [Juz] with the display glyph.
  Future<Juz> getJuz(int number);

  /// Retrieves all 30 Juzs.
  ///
  /// Returns a list of [Juz] objects ordered by Juz number.
  /// Useful for building navigation or index views.
  Future<List<Juz>> getJuzs();

  /// Gets all Juzs synchronously from cache.
  ///
  /// Returns empty map if not cached. Call [ensureReady] first.
  Map<int, Juz> getJuzsSync();

  /// Gets the first page of a specific Juz.
  ///
  /// [juzNumber] must be in the range 1-30.
  ///
  /// Returns the page number (1-604) where the Juz begins.
  Future<int> getJuzStartPage(int juzNumber);

  /// Gets a Juz synchronously from cache.
  ///
  /// Returns null if not cached. Call [ensureReady] first.
  Juz? getJuzSync(int number);

  /// Global ayah id bounds for [juzNumber] (1–30), when known.
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber);

  /// Retrieves a Hizb by its number.
  ///
  /// [number] must be in the range 1-60.
  Future<Hizb> getHizb(int number);

  /// Retrieves all 60 Hizbs.
  Future<List<Hizb>> getHizbs();

  /// Gets all Hizbs synchronously from cache.
  ///
  /// Returns empty map if not cached. Call [ensureReady] first.
  Map<int, Hizb> getHizbsSync();

  /// Gets the first page of a specific Hizb.
  ///
  /// [hizbNumber] must be in the range 1-60.
  Future<int> getHizbStartPage(int hizbNumber);

  /// Gets a Hizb synchronously from cache.
  ///
  /// Returns null if not cached. Call [ensureReady] first.
  Hizb? getHizbSync(int number);

  /// Global ayah id bounds for [hizbNumber] (1–60), when known.
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber);

  /// Retrieves a complete Mushaf page with all content and layout data.
  ///
  /// [page] must be in the range 1-604.
  ///
  /// Returns a [QuranPage] containing:
  /// - The concatenated glyph text
  /// - Surah blocks with Ayah fragments
  /// - Juz number
  Future<QuranPage> getPage(int page);

  /// Returns a page that is available without waiting, or `null`.
  ///
  /// The bundled repository can answer for every page once it is ready.
  QuranPage? peekCachedPage(int page);

  /// Gets the page number for a specific Ayah.
  ///
  /// [ayahId] must be in the range 1-6236.
  ///
  /// Returns the page number (1-604) where the Ayah appears.
  Future<int> getPageForAyah(int ayahId);

  /// Gets the start page for a specific Surah.
  ///
  /// [surahNumber] must be in the range 1-114.
  ///
  /// Returns the page number (1-604) where the Surah begins.
  Future<int> getStartPageForSurah(int surahNumber);

  /// Retrieves a Surah by its number.
  ///
  /// [surahNumber] must be in the range 1-114.
  ///
  /// Returns null if the Surah is not found.
  Future<Surah?> getSurah(int surahNumber);

  /// Gets all Surahs synchronously from cache.
  ///
  /// Returns empty list if not cached. Call [ensureReady] first.
  List<Surah> getSurahsSync();

  /// Gets a Surah synchronously from cache.
  ///
  /// Returns null if not cached or not found. Call [ensureReady] first.
  Surah? getSurahSync(int number);

  /// Searches for Ayahs containing the given query text.
  ///
  /// The search uses the [Ayah.textPlain] property which contains
  /// plain Arabic text without diacritics (tashkeel), providing more
  /// flexible matching.
  ///
  /// [query] - The text to search for (can be partial).
  /// [surahNumber] - Optional filter to search within a specific Surah.
  /// [maxResults] - Maximum number of results to return (default: 100).
  ///
  /// Returns a list of matching [Ayah] objects sorted by ayah ID. Their glyph
  /// text keeps the line breaks of the page.
  ///
  /// Example:
  /// ```dart
  /// // Search entire Quran
  /// final results = await repository.searchAyahs('الرحمن');
  ///
  /// // Search within a specific Surah
  /// final results = await repository.searchAyahs('الله', surahNumber: 1);
  /// ```
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  });

  /// Prepares search, so the first [searchAyahs] answers sooner.
  ///
  /// Optional. Call it when a search screen opens.
  Future<void> warmUpSearchIndex();
}
