# mushaf_reader

Shows the pages of the Madinah Mushaf in a Flutter app, line for line as they
are printed. You bring the app around it: your colours, your bookmarks, your
audio.

[العربية](https://github.com/MoathCodes/mushaf_reader/blob/main/README.ar.md) ·
[Moving to 0.4.0](https://github.com/MoathCodes/mushaf_reader/blob/main/MIGRATION.md) ·
[Fonts](https://github.com/MoathCodes/mushaf_reader/blob/main/FONTS.md)

![Two facing pages with verse 2:255 highlighted](https://raw.githubusercontent.com/MoathCodes/mushaf_reader/main/doc/reader.png)

- All 604 pages, on any screen size, one or two at a time
- Tap and long press on every verse, with a highlight
- Go to a page, verse, surah, juz or hizb, and step from verse to verse
- One search for `2:255`, `البقرة ٢٥٥`, `juz 5`, `kahf` or any words
- Passages of a few verses, for a card or a lesson
- Works offline and writes nothing to the device
- Read aloud by screen readers, verse by verse, in Arabic or English

## Start

```bash
flutter pub add mushaf_reader
```

```dart
import 'package:flutter/material.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: MushafReader(onAyahTap: (ayah) => debugPrint(ayah.reference)),
      ),
    ),
  ),
);
```

Nothing needs to be set up. To skip the empty first frame, load the data before
`runApp`:

```dart
WidgetsFlutterBinding.ensureInitialized();
await MushafReaderLibrary.ensureInitialized();
```

The [example](https://github.com/MoathCodes/mushaf_reader/tree/main/example) is
a small reader with search, contents, dark mode and arrow keys.

## Move around

Create one controller, give it to the reader, and dispose of it with your
screen.

```dart
final controller = MushafReaderController(initialPage: 50);

MushafReader(controller: controller);

controller.nextPage(animate: true);
controller.jumpToPage(293);
await controller.jumpToSurah(18); // also jumpToJuz and jumpToHizb
await controller.jumpToAyah(262, select: true); // go there and highlight it
await controller.selectNextAyah(); // turns the page when it has to
```

Verses have a number from 1 to 6236. `AyahReference` converts:

```dart
const AyahReference(surah: 2, ayah: 255).id; // 262
AyahReference.fromId(262); // 2:255
```

Text around the reader should listen to `controller.page`. It changes with the
page only, not with every highlight:

```dart
ListenableBuilder(
  listenable: controller.page,
  builder: (context, _) => Text('Page ${controller.currentPage}'),
);
```

Save the reading position from `onPageSettled`. It fires once the page has
stopped moving:

```dart
MushafReader(controller: controller, onPageSettled: savePage);
```

## Another riwayah

The package holds the pages of Hafs. To show Warsh or any other riwayah, give
the reader a `MushafPageSource` with your own pages and fonts:

```dart
MushafReader(controller: controller, pageSource: warsh);
```

Page turns, selection, zoom and dark mode work as before.

## Search

```dart
final results = await controller.search('البقرة ٢٥٥');

for (final result in results) {
  switch (result.kind) {
    case QuranSearchKind.ayah:
      print(result.ayah!.readableText);
    case QuranSearchKind.surah:
      print(result.surah!.displayName);
    case QuranSearchKind.juz || QuranSearchKind.hizb || QuranSearchKind.page:
      print('${result.kind.name} ${result.number}');
  }
}
```

It ignores vowel marks and spelling differences, and takes Arabic, Persian and
Latin digits. `searchAyahs` searches the text alone. `searchSurahs`,
`searchJuzs` and `searchHizbs` filter a list you already show.

## Two pages

```dart
LayoutBuilder(
  builder: (context, size) => MushafReader(
    controller: controller,
    pagesPerViewport: size.maxWidth > size.maxHeight * 1.2 ? 2 : 1,
  ),
);
```

The page on screen stays when the number of pages or the size changes.

## Look

Text is black on light and white on dark. Dark means that the text around the
reader is light, as it is in a dark `Scaffold`. Change any part of it:

```dart
MushafReader(
  style: MushafStyle.modify(
    ayah: (style) => style.copyWith(color: Colors.brown.shade900),
    activeAyah: (style) => style.copyWith(backgroundColor: Colors.amber),
    juz: (style) => style.copyWith(color: Colors.green),
    backgroundColor: const Color(0xFFFFFBF0),
  ),
);
```

`surahHeaderImage` and `surahHeaderImageDark` replace the surah banner with an
image of yours: `.svg`, precompiled `.svg.vec`, or a picture.

`surahHeaderBuilder` draws the banner itself, so it can follow the colours of
your app. It gets the width to fill and the surah name to place:

```dart
MushafStyle(
  surahHeaderBuilder: (context, width, name) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(vertical: 8),
    color: Theme.of(context).colorScheme.primaryContainer,
    alignment: Alignment.center,
    child: name,
  ),
)
```

A page always fits its space, so it shows whole without scrolling.
`MushafScale(readingBoost: 1.1)` makes it larger, up to the full width, and it
then scrolls up and down. Readers can zoom with Ctrl or ⌘ and the scroll wheel,
`+`, `-` and `0`, or a trackpad pinch. `enablePointerZoom: false` turns that
off.

## Loading and errors

The reader shows nothing while it loads, and a short message with a retry
button if that fails. Replace either:

```dart
MushafReader(
  loadingWidget: const Center(child: CircularProgressIndicator()),
  errorBuilder: (context, error, retry) =>
      TextButton(onPressed: retry, child: const Text('Try again')),
);
```

## Screen readers

Each verse is read as Arabic text with its number, and can be tapped and long
pressed. Page, surah and juz names follow the app's language, in Arabic or
English. Extend `MushafLabels` for another language:

```dart
class TurkishLabels extends MushafLabels {
  const TurkishLabels();

  @override
  String page(int number) => 'Sayfa $number';
}

MushafLabelsScope(labels: const TurkishLabels(), child: MushafReader());
```

## Parts

| Widget | Shows |
| ------ | ----- |
| `MushafReader` | Pages you swipe through |
| `MushafPage` | One page |
| `MushafPageRange` | Some verses, from one page or several |
| `AyahWidget` | One verse |
| `SurahHeaderWidget`, `SurahNameWidget` | A surah's banner, or its name |
| `BasmalahWidget`, `JuzWidget`, `PageNumberWidget` | What their names say |

```dart
MushafPageRange.contiguous(
  startAyahId: const AyahReference(surah: 1, ayah: 6).id!,
  endAyahId: const AyahReference(surah: 2, ayah: 4).id!,
);
```

`MushafReader` gives your tap callbacks a whole `Ayah`. `MushafPage` gives them
the verse's number, and `controller.getAyah(number)` the rest.

## Size and platforms

| | |
| - | - |
| Added to your app | About 60 MB, nearly all of it the 604 page fonts |
| Memory | About 0.2 MB for each new page. Reading all 604 took 106 MB on Linux |
| Tried on | Android (emulator) and Linux |

The package has no native code, so iOS, macOS and Windows should behave the
same, but nobody has tried them yet. The web is not a good fit: Flutter downloads
all 604 fonts there before it shows the first page.

## Not included

Audio, tafsir, translations, bookmarks and settings. `Ayah`, `Surah`, `Juz`,
`Hizb` and the verse numbers are there for you to connect your own.

## License

The code is under the [MIT License](LICENSE). The fonts are **not**: their
designs belong to the King Fahd Complex. Read [FONTS.md](FONTS.md) before you
ship an app with them.
