# Moving to 0.4.0

Most apps change one or two lines. Rebuild the app fully afterwards; a hot
restart does not pick up new package files.

## Start-up

The Quran data now stays inside your app. Nothing is copied to the device, so
there is no folder to choose.

```dart
// Before
await MushafReaderLibrary.ensureInitialized(storageDirectory: directory);

// Now. Optional: it only saves an empty first frame.
await MushafReaderLibrary.ensureInitialized();
```

Earlier versions left Hive files in your app's support folder, under
`mushaf_reader/` or in the `storageDirectory` you passed: `ayahs`, `hizbs`,
`juzs`, `metadata`, `pagelayouts`, `search_index` and `surahs`, each with
`.hive`, and `manifest.json`. The package never touches them again. Delete them
if you want the 4 MB back, but only those names: your own files may be in the
same folder.

## Renamed and removed

| Before | Now |
| ------ | --- |
| `Ayah.globalIdFor(surah: 2, ayahInSurah: 255)` | `AyahReference(surah: 2, ayah: 255).id` |
| `AyahIdResolver.globalId(…)` | `AyahReference(…).id`, or `AyahReference.fromId(id)` for the way back |
| `AyahIdResolver.ayahsPerSurah[surah - 1]` | `MushafConstants.ayahsInSurah(surah)` |
| `HiveQuranRepository.acquire()`, `.instance`, `.dispose()` | `BundledQuranRepository.shared`. Never close it |
| `IQuranRepository.dispose()` | Removed. Whoever creates a repository closes it |
| `MushafTwoPageReader(…)` | `MushafReader(pagesPerViewport: 2, …)` |
| `QuranPage.lines`, `PageLine` | Removed. Split `QuranPage.glyphText` at `\n` |
| `MushafScale.scaleForWidth` | Removed. It did not match what the page draws |
| `KfqcPageGeometry` | Removed. Use `mushafReferencePageHeight` |
| `SurahTiming`, `AyahTiming` | Removed. Keep your own model for recitation times |
| `MushafPageNotifier`, `MushafSelectionNotifier` | Private now. A stand-in for a test implements `MushafPageListenable` or `MushafSelectionListenable` |

## New names that may clash with yours

The package now has `AyahReference`, `QuranSearchKind`, `QuranSearchResult`,
`searchSurahs`, `searchJuzs`, `searchHizbs`, `normalizeQuranSearchQuery`,
`normalizeArabicForSearch`, `arabicSearchContains` and
`arabicSearchStartsWith`. If your app has its own, delete yours, or import the
package with `hide AyahReference`.

- `QuranSearchKind` has a `page` value, so a `switch` over it needs that case.
- `AyahReference` is a plain class. If yours was made by `freezed` and other
  `freezed` classes contain it, run `build_runner` again.

## Behaves differently

- `controller.currentPages.$2` is `null` when one page is shown.
- `controller.currentPageInfo` is always the first page on screen. With two
  pages, use `currentPagesInfo`.
- `onPageChanged`, `onPageNumberChanged`, `onSpreadChanged` and
  `onSpreadPageNumbersChanged` fire once for each change, whether it came from a
  swipe, the controller or a screen reader. Work that should wait until the page
  has stopped moving belongs in the new `onPageSettled`.
- `selectAyah` throws a `RangeError` for an id outside 1–6236.
- Text without a colour is white on a dark page. It was always black.
- A `TextStyle` in `MushafStyle` keeps the defaults you leave out, such as the
  line height. It used to drop them.
- Verses and names in the page fonts no longer pick up line spacing from the
  app's text style. A picture test of your screen may move by a pixel or two.
- The page ignores the system's text size and bold text. If you wrapped the
  reader in a `MediaQuery` for that, remove it.
- The page describes itself to screen readers. If you wrapped the reader in
  `ExcludeSemantics` with a description of your own, remove both.
- A failed load shows a message and a retry button. Pass `errorBuilder` to show
  your own.
