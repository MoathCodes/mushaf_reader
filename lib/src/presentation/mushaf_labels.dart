import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/core/extensions.dart';
import 'package:mushaf_reader/src/data/models/juz.dart';
import 'package:mushaf_reader/src/data/models/surah.dart';

/// The words a screen reader speaks, and the text of the built-in error.
///
/// Arabic and English are built in and follow the app's language. For another
/// language, extend this class and put a [MushafLabelsScope] above the reader:
///
/// ```dart
/// class TurkishLabels extends MushafLabels {
///   const TurkishLabels();
///   @override
///   String page(int number) => 'Sayfa $number';
/// }
///
/// MushafLabelsScope(labels: const TurkishLabels(), child: MushafReader())
/// ```
class MushafLabels {
  /// The English labels.
  const MushafLabels();

  /// The labels for [context]: from a [MushafLabelsScope], or by language.
  static MushafLabels of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MushafLabelsScope>()?.labels ??
      (Localizations.maybeLocaleOf(context)?.languageCode == 'ar'
          ? const MushafLabelsAr()
          : const MushafLabels());

  /// Names the page as a whole. Spoken before its verses.
  String page(int number) => 'Page $number';

  /// A verse: its Arabic [text], then its number in the surah.
  ///
  /// [text] is `null` when a repository of your own supplies none.
  String ayah(int number, String? text) =>
      text == null ? 'Verse $number' : '$text ${number.toHinduArabic()}';

  /// A surah's name, in the page header and on its banner.
  String surah(Surah surah) => 'Surah ${surah.nameEnglish ?? surah.number}';

  /// The juz marker in the page header.
  String juz(Juz juz) => juz.nameEnglish;

  /// Shown when the Quran data could not be loaded.
  String get loadFailed => 'The page could not be loaded.';

  /// The button under [loadFailed].
  String get retry => 'Try again';
}

/// The Arabic labels.
class MushafLabelsAr extends MushafLabels {
  /// Creates the Arabic labels.
  const MushafLabelsAr();

  @override
  String page(int number) => 'الصفحة ${number.toHinduArabic()}';

  @override
  String ayah(int number, String? text) => text == null
      ? 'الآية ${number.toHinduArabic()}'
      : super.ayah(number, text);

  @override
  String surah(Surah surah) =>
      surah.nameArabic ?? 'سورة ${surah.number.toHinduArabic()}';

  @override
  String juz(Juz juz) => juz.nameArabic;

  @override
  String get loadFailed => 'تعذّر تحميل الصفحة.';

  @override
  String get retry => 'إعادة المحاولة';
}

/// Gives the readers below it their [MushafLabels].
class MushafLabelsScope extends InheritedWidget {
  /// Creates a scope.
  const MushafLabelsScope({
    required this.labels,
    required super.child,
    super.key,
  });

  /// The labels to use.
  final MushafLabels labels;

  @override
  bool updateShouldNotify(MushafLabelsScope oldWidget) =>
      labels != oldWidget.labels;
}
