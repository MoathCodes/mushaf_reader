import 'package:mushaf_reader/src/core/arabic_search_normalize.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/ayah_reference.dart';
import 'package:mushaf_reader/src/data/models/hizb.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';

/// Finds the verse of Hafs that a riwayah numbers as [typed], or null.
typedef AyahLookup = AyahReference? Function(AyahReference typed);

/// What a [QuranSearchResult] points at.
enum QuranSearchKind {
  /// A whole surah.
  surah,

  /// One of the 30 juzs.
  juz,

  /// One of the 60 hizbs.
  hizb,

  /// One of the 604 pages.
  page,

  /// A single verse.
  ayah,
}

/// One place in the Quran that a search found.
class QuranSearchResult {
  /// Creates a result.
  const QuranSearchResult(this.kind, this.number, {this.surah, this.ayah});

  /// What was found.
  final QuranSearchKind kind;

  /// The surah, juz, hizb or page number, or the verse's number in its surah.
  final int number;

  /// The surah found, or the surah that [ayah] is in.
  final Surah? surah;

  /// The verse found, or the first verse of a juz, hizb or page.
  final Ayah? ayah;
}

/// Turns [query] into the form that names and numbers are compared in.
///
/// Arabic and Persian digits become 0–9, letters become lower case, and Arabic
/// spelling is folded by [normalizeArabicForSearch].
String normalizeQuranSearchQuery(String query) {
  final digits = query.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
    final unit = match[0]!.codeUnitAt(0);
    return '${unit - (unit >= 0x06F0 ? 0x06F0 : 0x0660)}';
  });
  return normalizeArabicForSearch(digits.toLowerCase().trim());
}

/// The [surahs] that match a name or number, best match first.
///
/// Finds Arabic names, English spellings such as `baqarah` or `Al Baqara`, and
/// translated names such as `the cow`. An empty [query] returns all of them.
Iterable<Surah> searchSurahs(List<Surah> surahs, String query) {
  final wanted = normalizeQuranSearchQuery(query);
  if (wanted.isEmpty) return surahs;
  final loose = _looseName(query);

  int score(Surah surah) {
    final english = normalizeQuranSearchQuery(surah.nameEnglish ?? '');
    final meaning = normalizeQuranSearchQuery(
      surah.englishNameTranslation ?? '',
    );
    final arabic = normalizeQuranSearchQuery(surah.nameArabic ?? '');
    return switch (wanted) {
      _ when '${surah.number}' == wanted => 100,
      _ when _isNameOf(surah, query) => 90,
      _ when '${surah.number}'.startsWith(wanted) => 80,
      _
          when english.startsWith(wanted) ||
              _shortArabicName(arabic).startsWith(wanted) =>
        70,
      _ when meaning.startsWith(wanted) => 65,
      _ when english.contains(wanted) || arabic.contains(wanted) => 50,
      _ when meaning.contains(wanted) => 45,
      _
          when loose.length >= 2 &&
              [
                surah.nameEnglish,
                surah.englishNameTranslation,
                surah.nameArabic,
              ].nonNulls.any((name) => _looseName(name).contains(loose)) =>
        40,
      _ => 0,
    };
  }

  return _ranked(surahs, score, (surah) => surah.number);
}

/// The [juzs] whose number, Arabic name or English name contains [query].
Iterable<Juz> searchJuzs(List<Juz> juzs, String query) {
  final wanted = normalizeQuranSearchQuery(query);
  return juzs.where(
    (juz) =>
        '${juz.number}'.contains(wanted) ||
        _names(juz.nameArabic, juz.nameEnglish, wanted),
  );
}

/// The [hizbs] that match a number, a name, or the surah they start in.
///
/// Pass [surahs] to search by surah name too. Best match first.
Iterable<Hizb> searchHizbs(
  List<Hizb> hizbs,
  String query, {
  List<Surah> surahs = const [],
}) {
  final wanted = normalizeQuranSearchQuery(query);
  if (wanted.isEmpty) return hizbs;
  final named = {
    if (int.tryParse(wanted) == null)
      for (final surah in searchSurahs(surahs, query)) surah.number,
  };
  return _ranked(
    hizbs,
    (hizb) => switch (wanted) {
      _ when '${hizb.number}' == wanted => 100,
      _ when '${hizb.number}'.startsWith(wanted) => 80,
      _ when _names(hizb.nameArabic, hizb.nameEnglish, wanted) => 70,
      _ when named.contains(hizb.startSurahNumber) => 60,
      _ => 0,
    },
    (hizb) => hizb.number,
  );
}

/// Finds places and verses from what a reader types into one search box.
///
/// Understands, in Arabic or English and with any digits:
/// - a verse: `2:255`, `2 255`, `البقرة ٢٥٥`, `Al-Baqarah 255`
/// - a division: `juz 5`, `الجزء ٥`, `hizb 12`, `page 50`, `صفحة ٥٠`
/// - a surah by name or number: `kahf`, `سورة الكهف`, `the cow`
/// - a bare number: every surah, juz, hizb and page with that number
/// - anything else: verses that contain the words
Future<List<QuranSearchResult>> searchQuran(
  IQuranRepository repository,
  String input, {
  int maxSurahs = 6,
  int maxAyahs = 20,
  AyahLookup? ayahOf,
}) async {
  final query = normalizeQuranSearchQuery(input);
  if (query.isEmpty) return const [];
  final surahs = await repository.getAllSurahs();
  Surah? surahOf(int number) =>
      surahs.where((surah) => surah.number == number).firstOrNull;

  Future<List<QuranSearchResult>> verse(int surah, int number) async {
    final typed = AyahReference(surah: surah, ayah: number);
    final place = ayahOf == null ? typed : ayahOf(typed);
    if (place == null || !place.isValid) return const [];
    return [
      QuranSearchResult(
        QuranSearchKind.ayah,
        number,
        ayah: await repository.getAyahBySurah(place.surah, place.ayah),
        surah: surahOf(surah),
      ),
    ];
  }

  final reference = RegExp(r'^(\d+)(?:\s*[:：/.-]\s*|\s+)(\d+)$')
      .firstMatch(query);
  if (reference != null) {
    return verse(int.parse(reference[1]!), int.parse(reference[2]!));
  }

  final prefixed = RegExp(
    "^(juz|juz'|جزء|الجزء|hizb|حزب|الحزب|page|صفحه|الصفحه|surah|sura|سوره)"
    r'(?:\s+|(?=\d)|$)(.*)$',
  ).firstMatch(query);
  final kind = switch (prefixed?[1]) {
    'juz' || "juz'" || 'جزء' || 'الجزء' => QuranSearchKind.juz,
    'hizb' || 'حزب' || 'الحزب' => QuranSearchKind.hizb,
    'page' || 'صفحه' || 'الصفحه' => QuranSearchKind.page,
    'surah' || 'sura' || 'سوره' => QuranSearchKind.surah,
    _ => null,
  };
  final term = prefixed?[2]?.trim() ?? query;
  final number = int.tryParse(term);
  final results = <QuranSearchResult>[];

  if (kind == null || kind == QuranSearchKind.surah) {
    final matches = number == null
        ? searchSurahs(surahs, term)
        : surahs.where((surah) => surah.number == number);
    for (final surah in matches.take(maxSurahs)) {
      results.add(
        QuranSearchResult(QuranSearchKind.surah, surah.number, surah: surah),
      );
    }
  }

  if (number != null) {
    Future<void> division(
      QuranSearchKind type,
      int count,
      Future<int?> Function() firstAyahId,
    ) async {
      if (kind != null && kind != type) return;
      if (number < 1 || number > count) return;
      final id = await firstAyahId();
      final ayah = id == null ? null : await repository.getAyah(id);
      results.add(
        QuranSearchResult(
          type,
          number,
          ayah: ayah,
          surah: ayah == null ? null : surahOf(ayah.surahNumber),
        ),
      );
    }

    await division(
      QuranSearchKind.juz,
      MushafConstants.juzCount,
      () async => (await repository.getJuz(number)).startAyahId,
    );
    await division(
      QuranSearchKind.hizb,
      MushafConstants.hizbCount,
      () async => (await repository.getHizb(number)).startAyahId,
    );
    await division(
      QuranSearchKind.page,
      MushafConstants.pageCount,
      () async =>
          (await repository.getPage(number))
              .surahs
              .firstOrNull
              ?.ayahs
              .firstOrNull
              ?.ayahId,
    );
    return results;
  }
  if (term.isEmpty) return results;

  final named = RegExp(r'^(.+?)\s+(\d+)$').firstMatch(term);
  if (named != null) {
    final name = named[1]!;
    var matches = surahs.where((surah) => _isNameOf(surah, name)).toList();
    if (matches.isEmpty) matches = searchSurahs(surahs, name).toList();
    if (matches.length == 1) {
      return verse(matches.single.number, int.parse(named[2]!));
    }
  }

  // "حزب الله" and "سورة أنزلناها" are words of the Quran, not places.
  if (kind == QuranSearchKind.surah && results.isNotEmpty) return results;
  if (query.length >= 2) {
    for (final ayah in await repository.searchAyahs(
      input,
      maxResults: maxAyahs,
    )) {
      results.add(
        QuranSearchResult(
          QuranSearchKind.ayah,
          ayah.numberInSurah,
          ayah: ayah,
          surah: surahOf(ayah.surahNumber),
        ),
      );
    }
  }
  return results;
}

bool _names(String arabic, String english, String wanted) =>
    normalizeQuranSearchQuery(arabic).contains(wanted) ||
    normalizeQuranSearchQuery(english).contains(wanted);

/// Whether [query] is the whole name of [surah], with or without its "al".
bool _isNameOf(Surah surah, String query) {
  final arabic = _shortArabicName(surah.nameArabic ?? '');
  final wanted = _shortArabicName(query);
  final loose = _looseName(query);
  return wanted.isNotEmpty &&
      (wanted == arabic ||
          'ال$wanted' == arabic ||
          loose.isNotEmpty && loose == _looseName(surah.nameEnglish ?? ''));
}

/// "الحج" for "سُورَةُ ٱلۡحَجِّ".
String _shortArabicName(String name) =>
    normalizeQuranSearchQuery(name).replaceFirst(RegExp(r'^سوره\s+'), '');

/// Drops what Latin spellings of surah names disagree on: a leading "al",
/// spaces and hyphens, doubled vowels and a final h.
String _looseName(String name) =>
    normalizeQuranSearchQuery(name)
        .replaceFirst(RegExp(r'^al[\s-]*'), '')
        .replaceAll(RegExp(r"[\s’'\-]"), '')
        .replaceAllMapped(RegExp(r'([aeiou])\1+'), (match) => match[1]!)
        .replaceFirst(RegExp(r'(?<=[aeiou])h$'), '');

Iterable<T> _ranked<T>(
  List<T> items,
  int Function(T item) score,
  int Function(T item) number,
) {
  final scored = [
    for (final item in items)
      if (score(item) case final points when points > 0) (item, points),
  ];
  scored.sort((a, b) {
    final byScore = b.$2.compareTo(a.$2);
    return byScore != 0 ? byScore : number(a.$1).compareTo(number(b.$1));
  });
  return scored.map((entry) => entry.$1);
}
