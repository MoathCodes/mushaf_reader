import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:mushaf_reader/src/core/arabic_search_normalize.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/data/models/ayah.dart';
import 'package:mushaf_reader/src/data/models/ayah_fragment.dart';
import 'package:mushaf_reader/src/data/models/ayah_reference.dart';
import 'package:mushaf_reader/src/data/models/hizb.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/quran_page.dart';
import 'package:mushaf_reader/src/data/models/revelation_type.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/models/surah_block.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';

/// The Quran data that ships with the package.
///
/// It reads two read-only files from the app bundle and keeps the verses as
/// the 2.5 MB of bytes they arrive in, turning a verse into text only when it
/// is asked for. It writes nothing to the device, so it needs no storage
/// permission, no path and no cleanup.
///
/// Use [shared] so the data is loaded once. After [ensureReady] every page is
/// also available without waiting, through [peekCachedPage].
class BundledQuranRepository implements IQuranRepository {
  /// Creates a separate copy, reading from [_bundle] (the app's by default).
  BundledQuranRepository({this._bundle});

  /// The one copy that every controller and widget uses by default.
  static final BundledQuranRepository shared = BundledQuranRepository();

  static const _root = 'packages/mushaf_reader/assets/quran';

  /// Pages kept built. A page is rebuilt in well under a millisecond, so this
  /// only needs to cover the pages on screen and their neighbours.
  static const _keptPages = 12;

  final AssetBundle? _bundle;
  final _pages = <int, QuranPage>{};
  _QuranData? _data;
  Future<void>? _loading;
  List<String>? _searchTexts;

  /// Whether [ensureReady] has finished.
  bool get isReady => _data != null;

  @override
  Future<void> ensureReady() {
    if (isReady) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    final bundle = _bundle ?? rootBundle;
    _data = _QuranData.parse(
      index: await bundle.load('$_root/index.json'),
      ayahs: await bundle.load('$_root/ayahs.tsv'),
    );
  }

  Future<_QuranData> _ready() async {
    await ensureReady();
    return _data!;
  }

  @override
  Future<Ayah> getAyah(int ayahId, [bool removeNewLines = true]) async {
    RangeError.checkValueInInterval(
      ayahId,
      1,
      MushafConstants.ayahCount,
      'ayahId',
    );
    final ayah = (await _ready()).ayah(ayahId);
    return removeNewLines
        ? ayah.copyWith(text: ayah.text.replaceAll('\n', ''))
        : ayah;
  }

  @override
  Future<Ayah> getAyahBySurah(
    int surah,
    int ayahInSurah, [
    bool removeNewLines = true,
  ]) async {
    final reference = AyahReference(surah: surah, ayah: ayahInSurah);
    final id = reference.id;
    if (id == null) throw ArgumentError('There is no ayah $reference');
    return getAyah(id, removeNewLines);
  }

  @override
  Future<QuranPage> getPage(int page) async {
    RangeError.checkValueInInterval(page, 1, MushafConstants.pageCount, 'page');
    await _ready();
    return peekCachedPage(page)!;
  }

  @override
  QuranPage? peekCachedPage(int page) {
    final data = _data;
    if (data == null || page < 1 || page > MushafConstants.pageCount) {
      return null;
    }
    // Reinserting keeps the most recently used page last.
    final built = _pages.remove(page) ?? data.buildPage(page);
    _pages[page] = built;
    if (_pages.length > _keptPages) _pages.remove(_pages.keys.first);
    return built;
  }

  @override
  Future<int> getPageForAyah(int ayahId) async => (await getAyah(ayahId)).page;

  @override
  Future<String> getBasmalah() async => (await _ready()).basmalah;

  @override
  String? getBasmalahSync() => _data?.basmalah;

  @override
  Future<List<Surah>> getAllSurahs() async => (await _ready()).surahs;

  @override
  Future<Surah?> getSurah(int surahNumber) async {
    await _ready();
    return getSurahSync(surahNumber);
  }

  @override
  List<Surah> getSurahsSync() => _data?.surahs ?? const [];

  @override
  Surah? getSurahSync(int number) => _find(_data?.surahs, number);

  @override
  Future<int> getStartPageForSurah(int surahNumber) async =>
      _numbered((await _ready()).surahs, surahNumber).startPage!;

  @override
  Future<Juz> getJuz(int number) async =>
      _numbered((await _ready()).juzs, number);

  @override
  Future<List<Juz>> getJuzs() async => (await _ready()).juzs;

  @override
  Map<int, Juz> getJuzsSync() => {
    for (final juz in _data?.juzs ?? const <Juz>[]) juz.number: juz,
  };

  @override
  Juz? getJuzSync(int number) => _find(_data?.juzs, number);

  @override
  Future<int> getJuzStartPage(int juzNumber) async =>
      (await getJuz(juzNumber)).startPage!;

  @override
  ({int startAyahId, int endAyahId})? juzAyahBounds(int juzNumber) {
    final juz = getJuzSync(juzNumber);
    if (juz == null) return null;
    return (startAyahId: juz.startAyahId!, endAyahId: juz.endAyahId!);
  }

  @override
  Future<Hizb> getHizb(int number) async =>
      _numbered((await _ready()).hizbs, number);

  @override
  Future<List<Hizb>> getHizbs() async => (await _ready()).hizbs;

  @override
  Map<int, Hizb> getHizbsSync() => {
    for (final hizb in _data?.hizbs ?? const <Hizb>[]) hizb.number: hizb,
  };

  @override
  Hizb? getHizbSync(int number) => _find(_data?.hizbs, number);

  @override
  Future<int> getHizbStartPage(int hizbNumber) async =>
      (await getHizb(hizbNumber)).startPage!;

  @override
  ({int startAyahId, int endAyahId})? hizbAyahBounds(int hizbNumber) {
    final hizb = getHizbSync(hizbNumber);
    if (hizb == null) return null;
    return (startAyahId: hizb.startAyahId!, endAyahId: hizb.endAyahId!);
  }

  @override
  Future<void> warmUpSearchIndex() async => _searchTextsOf(await _ready());

  @override
  Future<List<Ayah>> searchAyahs(
    String query, {
    int? surahNumber,
    int maxResults = 100,
  }) async {
    final wanted = normalizeArabicForSearch(query.trim());
    if (wanted.isEmpty || maxResults <= 0) return const [];
    final data = await _ready();

    var first = 1;
    var last = MushafConstants.ayahCount;
    if (surahNumber != null) {
      final start = AyahReference(surah: surahNumber, ayah: 1).id;
      if (start == null) return const [];
      first = start;
      last = start + MushafConstants.ayahsInSurah(surahNumber) - 1;
    }

    final texts = _searchTextsOf(data);
    final found = <Ayah>[];
    for (var id = first; id <= last && found.length < maxResults; id++) {
      if (texts[id - 1].contains(wanted)) found.add(data.ayah(id));
    }
    return found;
  }

  List<String> _searchTextsOf(_QuranData data) => _searchTexts ??= [
    for (var id = 1; id <= MushafConstants.ayahCount; id++)
      normalizeArabicForSearch(data.plainText(id)),
  ];

  static T? _find<T>(List<T>? items, int number) =>
      items == null || number < 1 || number > items.length
      ? null
      : items[number - 1];

  static T _numbered<T>(List<T> items, int number) {
    RangeError.checkValueInInterval(number, 1, items.length, 'number');
    return items[number - 1];
  }
}

/// The parsed files. Immutable, so it can be shared freely.
class _QuranData {
  _QuranData._(
    this._index, {
    required this._bytes,
    required this._lineStarts,
    required this._pageStarts,
  }) : basmalah = _index['basmalah'] as String,
       surahs = List.unmodifiable([
         for (final surah in _index['surahs'] as List) _surah(surah as Map),
       ]);

  static Surah _surah(Map<Object?, Object?> json) => Surah(
    number: json['number']! as int,
    glyph: json['glyph']! as String,
    hasBasmalah: json['hasBasmalah']! as bool,
    nameArabic: json['nameArabic']! as String,
    nameEnglish: json['nameEnglish']! as String,
    startPage: json['startPage']! as int,
    revelationType: RevelationType.values.byName(
      json['revelationType']! as String,
    ),
    englishNameTranslation: json['englishNameTranslation']! as String,
    ayahCount: json['ayahCount']! as int,
  );

  factory _QuranData.parse({required ByteData index, required ByteData ayahs}) {
    final bytes = Uint8List.sublistView(ayahs);
    const newline = 0x0A;
    const zero = 0x30;

    // One line per ayah; the first column is the page. Pages only ever go up,
    // so a page is a run of lines.
    final lineStarts = Int32List(MushafConstants.ayahCount + 1);
    final pageStarts = Int32List(MushafConstants.pageCount + 2);
    var line = 0;
    var page = 0;
    for (var i = 0; i < bytes.length; line++) {
      if (line == MushafConstants.ayahCount) break;
      lineStarts[line] = i;
      var number = 0;
      while (bytes[i] >= zero) {
        number = number * 10 + bytes[i++] - zero;
      }
      if (number == page + 1) pageStarts[++page] = line + 1;
      i = bytes.indexOf(newline, i) + 1;
      if (i == 0) break;
      lineStarts[line + 1] = i;
    }
    if (line != MushafConstants.ayahCount ||
        page != MushafConstants.pageCount ||
        lineStarts.last != bytes.length) {
      throw const FormatException(
        'The bundled Quran text is incomplete. Rebuild the app.',
      );
    }
    pageStarts[MushafConstants.pageCount + 1] = MushafConstants.ayahCount + 1;

    final json =
        jsonDecode(utf8.decode(Uint8List.sublistView(index)))
            as Map<String, dynamic>;
    return _QuranData._(
      json,
      bytes: bytes,
      lineStarts: lineStarts,
      pageStarts: pageStarts,
    );
  }

  final String basmalah;

  final List<Surah> surahs;

  late final List<Juz> juzs = List.unmodifiable([
    for (final (i, juz) in _divisions('juzs').indexed)
      () {
        final first = ayah(juz['startAyahId'] as int);
        return Juz(
          number: i + 1,
          glyph: juz['glyph'] as String,
          startPage: first.page,
          startAyahId: first.ayahId,
          endAyahId: juz['endAyahId'] as int,
          startSurahNumber: first.surahNumber,
          startAyahInSurah: first.numberInSurah,
        );
      }(),
  ]);

  late final List<Hizb> hizbs = List.unmodifiable([
    for (final (i, hizb) in _divisions('hizbs').indexed)
      () {
        final first = ayah(hizb['startAyahId'] as int);
        return Hizb(
          number: i + 1,
          startPage: first.page,
          startAyahId: first.ayahId,
          endAyahId: hizb['endAyahId'] as int,
          startSurahNumber: first.surahNumber,
          startAyahInSurah: first.numberInSurah,
          startHizbQuarter: first.hizbQuarter,
          startAyahUthmaniText: first.uthmaniText,
        );
      }(),
  ]);

  List<Map<String, dynamic>> _divisions(String key) =>
      (_index[key] as List).cast();

  final Map<String, dynamic> _index;
  final Uint8List _bytes;

  /// Byte offset of each ayah's line, then the end of the file.
  final Int32List _lineStarts;

  /// First ayah id of each page. Index 0 is unused; the last entry is 6237.
  final Int32List _pageStarts;

  /// The last column alone, which is all that search reads.
  String plainText(int id) {
    final end = _lineStarts[id] - 1;
    return utf8.decode(
      Uint8List.sublistView(_bytes, _bytes.lastIndexOf(0x09, end) + 1, end),
    );
  }

  Ayah ayah(int id) {
    final columns = utf8
        .decode(
          Uint8List.sublistView(
            _bytes,
            _lineStarts[id - 1],
            _lineStarts[id] - 1,
          ),
        )
        .split('\t');
    int number(int column) => int.parse(columns[column]);
    return Ayah(
      ayahId: id,
      page: number(0),
      juz: number(1),
      surahNumber: number(2),
      numberInSurah: number(3),
      manzil: number(4),
      ruku: number(5),
      hizbQuarter: number(6),
      sajda: columns[7] == '1',
      pageInSurah: number(8),
      text: columns[9].replaceAll('|', '\n'),
      uthmaniText: columns[10],
      textPlain: columns[11],
    );
  }

  QuranPage buildPage(int page) {
    final ayahs = [
      for (var id = _pageStarts[page]; id < _pageStarts[page + 1]; id++)
        ayah(id),
    ];
    final glyphs = StringBuffer();
    final fragments = <int, List<AyahFragment>>{};
    for (final ayah in ayahs) {
      final start = glyphs.length;
      glyphs.write(ayah.text);
      (fragments[ayah.surahNumber] ??= []).add(
        AyahFragment(
          ayahId: ayah.ayahId,
          start: start,
          end: glyphs.length,
          numberInSurah: ayah.numberInSurah,
          spokenText: ayah.uthmaniText,
        ),
      );
    }
    return QuranPage(
      pageNumber: page,
      juzNumber: ayahs.first.juz,
      glyphText: glyphs.toString(),
      surahs: List.unmodifiable([
        for (final MapEntry(key: surah, value: verses) in fragments.entries)
          SurahBlock(
            surahNumber: surah,
            glyph: surahs[surah - 1].glyph,
            start: verses.first.start,
            end: verses.last.end,
            hasBasmalah: verses.first.numberInSurah == 1,
            ayahs: List.unmodifiable(verses),
          ),
      ]),
    );
  }
}
