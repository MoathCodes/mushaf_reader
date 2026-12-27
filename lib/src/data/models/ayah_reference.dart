import 'package:flutter/foundation.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';

/// A verse named by its surah and its number in that surah, such as `2:255`.
///
/// References sort in Quran order and convert to and from the global ayah id
/// (1–6236) without loading any data:
///
/// ```dart
/// const AyahReference(surah: 2, ayah: 255).id; // 262
/// AyahReference.fromId(262).toString(); // '2:255'
/// ```
@immutable
class AyahReference implements Comparable<AyahReference> {
  /// Creates a reference. It is not checked: see [isValid].
  const AyahReference({required this.surah, required this.ayah});

  /// The reference of the global ayah [id].
  ///
  /// Throws a [RangeError] outside 1–6236.
  factory AyahReference.fromId(int id) {
    RangeError.checkValueInInterval(id, 1, MushafConstants.ayahCount, 'id');
    var surah = MushafConstants.surahCount;
    while (_firstIds[surah] > id) {
      surah--;
    }
    return AyahReference(surah: surah, ayah: id - _firstIds[surah] + 1);
  }

  /// Surah number, 1–114.
  final int surah;

  /// Verse number inside [surah], starting at 1.
  final int ayah;

  /// Global id of the first ayah of each surah. Index 0 is unused.
  static final List<int> _firstIds = () {
    var next = 1;
    return [
      0,
      for (var s = 1; s <= MushafConstants.surahCount; s++)
        (next += MushafConstants.ayahsInSurah(s)) -
            MushafConstants.ayahsInSurah(s),
    ];
  }();

  /// Whether this verse exists in the Hafs Mushaf.
  bool get isValid =>
      surah >= 1 &&
      surah <= MushafConstants.surahCount &&
      ayah >= 1 &&
      ayah <= MushafConstants.ayahsInSurah(surah);

  /// The global ayah id (1–6236), or `null` when this is not [isValid].
  int? get id => isValid ? _firstIds[surah] + ayah - 1 : null;

  /// Whether this is the first verse of its surah.
  bool get isSurahStart => ayah == 1;

  /// Whether this is the last verse of its surah.
  bool get isSurahEnd => isValid && ayah == MushafConstants.ayahsInSurah(surah);

  /// Whether this comes before [other] in the Quran.
  bool isBefore(AyahReference other) => compareTo(other) < 0;

  /// Whether this is [other] or comes before it in the Quran.
  bool isBeforeOrEqual(AyahReference other) => compareTo(other) <= 0;

  @override
  int compareTo(AyahReference other) => surah == other.surah
      ? ayah.compareTo(other.ayah)
      : surah.compareTo(other.surah);

  @override
  bool operator ==(Object other) =>
      other is AyahReference && other.surah == surah && other.ayah == ayah;

  @override
  int get hashCode => Object.hash(surah, ayah);

  /// The verse as `surah:ayah`.
  @override
  String toString() => '$surah:$ayah';
}
