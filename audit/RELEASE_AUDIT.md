# Publication readiness audit

**Verdict: hold the release.** The library has useful architecture and good bundled-data coverage, but confirmed initialization and interaction defects affect normal usage. Release automation, platform behavior, distribution hygiene, documentation, and asset provenance also need attention.

Audited on 2026-10-12 at commit `78d1d36`, with Flutter 3.47.6 / Dart 3.13.5 on Linux. The package declares version 0.3.2 and a minimum Flutter 3.38 / Dart 3.10; the changelog already describes 0.3.3. No library implementation was changed during this audit.

## Scope and evidence

Reviewed the entrypoint and exports, repository interface and implementation, Hive initialization/upgrades/lifecycle, controller and notifications, reader/page/range rendering, leaf widgets and gesture caching, models and style helpers, search, timing models, tests/goldens, generator configuration/tools, bilingual READMEs, example, licensing notices, package manifest, ignores, and CI. Generated model code was inspected for collection behavior rather than reviewed line by line.

| Check | Result |
| --- | --- |
| Existing `flutter test` suite | **134 passed**, including the seven available visual reference pages |
| Fresh-checkout root analysis | **Failed: 110 issues**, including missing example localization bindings |
| `flutter analyze lib test` | No errors/warnings; **25 informational lints** |
| Root analysis after example localization generation | No errors/warnings; **26 informational lints** before audit additions |
| Added behavioral probes | **10 intended-behavior assertions fail**; details below |
| Added complete bundled-data traversal | Passed: 604 nonempty pages; all 6,236 IDs represented; all ayahs have nonempty plain and Uthmanic text; fragment offsets valid |
| Hive manifest | All seven `.hive` files match their recorded MD5 hashes |
| `flutter pub publish --dry-run` | Exit 0; **0 warnings, 1 size hint; 167.8 MB compressed** |
| Example release web build after generating localization | Succeeded; a Cupertino font-family warning remains |
| Web startup inspection | Uncaught errors captured; empty body text is inconclusive for canvas-rendered Flutter; semantic snapshot tool failed twice |
| Dart API documentation generation | Failed inside bundled dartdoc 9.0.6 with `RangeError` in `_stripDocImports` |
| Minimum SDK, Android, iOS, macOS, Windows | Not executed; compatibility remains unverified |
| Device frame timing, retained font memory, app binary size | Not measured |

The behavioral probes live outside `test/` so the existing default test run is unaffected. Run them explicitly with `flutter test audit/reproductions_test.dart`, `flutter test audit/native_probes_test.dart`, and `flutter test audit/layout_probes_test.dart`. Their failures are deliberate evidence of current defects, not completed regression fixes. `flutter test audit/data_metrics_test.dart` is the passing integrity/host-timing check.

## Release-critical findings

### 1. Repository readiness can be bypassed — high, reproduced twice

Source: `lib/src/data/repository/hive_quran_repo.dart:153`, `:252`, `:643`.

`ensureReady()` and `_ensureReady()` treat a non-null `_boxManager` as proof that initialization has completed. That field is assigned **before** `await manager.init()` and before metadata hydration.

- With initialization held behind a gate, concurrent `getAllSurahs()` finishes immediately with an empty cache instead of awaiting readiness.
- After the manager is initialized, `getBasmalahSync()` assigns `_boxManager` without populating the repository's metadata. A later `ensureReady()` returns immediately; `getAllSurahs()` returns **0 instead of 114**. Widgets can reach this through the synchronous Basmalah cache path.

Failure also leaves `_boxManager` assigned, so retries can skip the failed initialization. This affects navigation, search, metadata widgets, and default reader initialization.

**Required:** distinguish acquired storage from fully initialized repository state, await one shared readiness future from every data method, keep synchronous cache lookup from mutating ownership/readiness, and reset/release partial state after errors.

### 2. Short taps fail whenever long press is enabled — high, reproduced

Source: `lib/src/presentation/widgets/page_ayah_widget.dart:210`.

The long-press branch installs only `LongPressGestureRecognizer`. It attempts to implement taps using `onLongPressUp`, which runs after recognition of a long press, not after a short tap. A real short tap produces **0 callbacks instead of 1**. The test reproduces this with the same widget used by `MushafPage` and `MushafReader`.

**Required:** a gesture implementation that supports both gestures, with exactly one dispatch per interaction. Verify short tap, long press, cancellation, drag, and callback changes.

Reference: [Flutter's onLongPressUp contract](https://api.flutter.dev/flutter/gestures/LongPressGestureRecognizer/onLongPressUp.html).

### 3. Gesture span cache ignores interaction settings — high, reproduced twice

Source: `lib/src/presentation/widgets/page_ayah_widget.dart:145`.

The cache key includes text, styles, selection, fragments, and newline handling, but omits `enableHighlight` and the presence of long-press handlers.

- Switching highlighting off still allows the existing recognizer to fire taps.
- Adding a long-press callback keeps the cached tap-only spans; long press never fires.

**Required:** invalidate or reconfigure recognizers when interaction mode changes, including cleanup when changing recognizer types. Callbacks that close over `widget` already see current callback values; the missing piece is recognizer presence/type.

### 4. Reader reconfiguration is incomplete — high, reproduced twice

Source: `lib/src/presentation/screens/mushaf_reader.dart:308`.

Replacing `MushafReader.controller` leaves its state attached to the original controller and original page listener. The probe finds the old `PageController` after supplying a new one.

Changing `pagesPerViewport` only updates the controller when `widget.controller != null`. An internally owned reader switches its page builder to spreads while its controller remains in single-page mode: **1 instead of 2**. Page/index conversion and navigation then disagree.

**Required:** reconcile external/internal controller ownership, listeners, readiness and mode in `didUpdateWidget`; guard stale initialization work during replacement. Test external-to-external, external-to-internal, internal-to-external, and single/spread transitions.

### 5. Web data initialization has no functioning bundled-data path — high, source-confirmed

Source: `lib/src/data/hive/hive_box_manager.dart:233`, `:319`; `example/lib/main.dart:9`.

Initialization unconditionally calls `getApplicationDocumentsDirectory()` and creates a `dart:io` directory before checking `kIsWeb`. `path_provider` has no web implementation. Further, `_copyBoxesFromAssets()` simply returns on web: there is no hydration of IndexedDB from the bundled Quran data. Compilation succeeds, but that does not demonstrate working runtime initialization. The browser probe captured uncaught startup errors; the tooling did not expose a useful exception message.

**Required:** either implement and test web-specific initialization and data seeding/upgrades, or explicitly restrict the advertised platforms and example instructions. Do not advertise offline web readiness based on the successful build alone.

Reference: [path_provider's supported platforms](https://pub.dev/packages/path_provider).

### 6. Storage failure and recovery can leave a blank or incomplete Quran — high, source-confirmed

Source: `lib/src/data/hive/hive_box_manager.dart:329`, `:368`, `:388`; `lib/src/presentation/screens/mushaf_page.dart:550`.

- `_copyBoxFromAssets()` throws on copy failure only in debug mode. In release/profile it logs and returns, allowing initialization to continue and the manifest hash to be recorded as installed despite a failed copy.
- Matching manifest hashes skip copying without checking that the local Hive file exists. A deleted data file can be reopened as an empty box.
- Copying writes directly to final files; there is no atomic replacement/staging for interrupted updates.
- `MushafPage` catches loading errors and retains its loading/blank widget indefinitely. `MushafPageRange` renders its loading widget for errors too. `MushafReader` has no initialization error/retry builder.

**Required:** fail consistently in all build modes, stage replacements atomically, check destination existence, update the manifest only after success, validate essential counts, and expose actionable error/retry state. MD5 here is a version-detection mechanism, not a runtime verification of installed bytes.

### 7. Package contents depend on local build history — high, measured

Source: `.pubignore:1`, `pubspec.yaml:55`.

The dry run includes `build/test_cache/...cache.dill.track.dill` (~79 MB), duplicated unit-test assets, coverage output, and unused `assets/qcf4_ttf/`. The root `.pubignore` overrides `.gitignore`, so its `build/` exclusion no longer applies. The archive is **167.8 MB compressed**, with zero validator warnings and one size hint; server acceptance was not tested.

Measured source content: OTF fonts **60.31 MB**, unused TTF directory **92.99 MB**, Hive **4.40 MB**, banners **0.32 MB**, visual reference PNGs **6.17 MB**. Built web package assets occupy about **64 MiB**. The unused TTF directory inflates the package download but is not declared as an app asset; it should not be counted as app payload.

**Required:** explicitly exclude build outputs, unused alternate fonts, coverage and other maintenance-only content. Inspect a clean staged archive, then repeat after tests/builds and confirm the contents stay the same. Consider excluding published tests that rely on JSON/tool files already omitted from the archive. Include `audit/` in maintenance-only exclusions when implementing the fix.

Reference: [Dart publication rules and `.pubignore` behavior](https://dart.dev/tools/pub/publishing) recommend below 100 MB compressed / 256 MB uncompressed and require checking redistribution rights. The local validator's actual success takes precedence over assuming a hard rejection at 100 MB.

### 8. Fresh checkout and CI do not reproduce the working example — high, observed

Source: `.github/workflows/flutter_ci.yml:19`, `example/lib/main.dart:4`, `example/README.md`, `README.md` example instructions.

CI uses `flutter-version-file: .fvmrc`, but `.fvmrc` does not exist. Localization bindings are absent from version control, imported by the example, and are not generated by CI. Root analysis already traverses the example and fails before the later example-analysis step. The root README's example command omits generation; the example README mentions it as something to run after editing translations.

**Required:** pin an existing SDK configuration, commit localization bindings or generate them before any root analysis, and make clean-checkout instructions match CI. Verify a fresh checkout, not only the generated local workspace.

### 9. Redistribution and modification provenance needs evidence — release gate, unresolved

Source: `LICENSE` font notice, README third-party assets, `CHANGELOG.md` 0.3.3.

The source MIT license correctly excludes the fonts. However, the repository does not include the actual upstream font terms or a precise terms URL. The changelog explicitly records a modification of `QCF4_379.otf` contours. The notice says modification and redistribution are subject to the Complex's terms, without establishing that this particular modification is permitted. Quran source datasets and reference artwork also need provenance/required notices.

The upstream copyright URL attempted during this audit was inaccessible. **This is an evidence gap, not a conclusion that use is unlawful.**

**Required:** retain the applicable upstream terms, acquisition/version/source information and required notices; establish permission for distribution and the patched font, or use an authorized unmodified asset. Record the patch reproducibly with checksums if it remains.

## API and developer experience

### Confirmed behavioral inconsistencies

| Priority | Finding | Evidence / remedy |
| --- | --- | --- |
| Medium | Spread metadata disagrees with `currentPage` | `mushaf_reader_listenables.dart:90` returns `_nextPageInfo` in spread mode. At current page 3, `currentPageInfo.pageNumber` is **4**. Define whether this is an intentional reading-order choice; return consistent anchor metadata or name/document the alternate semantics. |
| Medium | Narrow panes violate the width-fit contract | `mushaf_layout.dart:41`: default minimum scale 0.3 forces width **150** in a 100-wide pane. Higher user `minScale` values affect ordinary panes too. The physical width cap should override preferred minimum scale. |
| Medium | Ayah input updates are incomplete | `ayah_widget.dart:214` reloads only when identity changes; changing `removeNewLines` gives **[true] instead of [true, false]** fetch arguments. Repository replacement is ignored too. |

### Additional source-review concerns

- **Repository ownership is surprising:** a controller always disposes an injected repository, while a supplied `PageController` is borrowed. Two controllers sharing a custom repository can lose it when one is disposed. Document ownership explicitly or separate owned/borrowed repository construction.
- **Global Hive integration is invasive:** generic box names (`surahs`, `ayahs`, `metadata`, etc.), a generic `manifest.json`, global `Hive.init`, and adapter IDs share a host application's Hive namespace. A subdirectory helps filesystem organization but does not isolate global Hive registrations or open-box names. Test alongside a host that already uses Hive; prefer a package namespace or an isolated storage instance.
- **Lifecycle reset is incomplete:** close calls are unawaited; reinitialization registers adapters again without checking existing registrations. Reinitializing in the native probe first exposed `HiveError: There is already a TypeAdapter for typeId 443`. Library initialization keeps a permanent acquired manager reference and offers no paired shutdown; its static flag can disagree with forced storage teardown. Startup failures also acquire references before success.
- **Controllers start asynchronous work in constructors:** `_init` launches an unawaited future. Missing global initialization or a failing injected repository can emit an unhandled error before the consumer explicitly awaits readiness. `_initFuture` retains failure, preventing retry. Navigation/preload futures also lack a consistent error surface.
- **Data swapping is inconsistent across widgets:** `MushafPage` changes its repository without reloading same-page content; range, Surah name/header widgets omit repository changes from relevant reload conditions. Removing supplied Basmalah/Juz data can leave an uninitialized fallback future. Add a shared update contract and targeted tests.
- **Range injection leaks into defaults:** `_buildSlice` does not pass its resolved repository into the shared surah-block renderer. A custom-repository range with Basmalah can consult global Hive. Single-page ranges silently ignore a lone start/end bound; explicit ID order is grouped by page and rendered in page-fragment order. Clarify these contracts.
- **Public model promises drift:** `QuranPage.lines` is documented as populated line-layout data, but the default repository always supplies an empty list. `getPage` outside 1–604 can return an empty page instead of rejecting input. Constructor `pagesPerViewport: 0` divides by zero before validation; invalid initial pages are not consistently rejected.
- **Cached models expose mutable collections:** `build.yaml` disables collection immutability and cached pages are returned directly. A consumer can alter shared page data and affect later readers. Preserve immutable published data even if generation settings require an alternative wrapper.
- **Exports expose internals:** concrete selection/page notifiers and their mutators are exported alongside interfaces, allowing consumers to bypass controller invariants. Conversely, READMEs describe direct `HiveQuranRepository` use while the main entrypoint does not export it. Either support that public access consistently or keep docs at the controller/interface layer.
- **Small API consistency issues:** positional `removeNewLines` booleans are less discoverable than named arguments; errors vary between null, empty results, ignored input and exceptions; scale/style `copyWith`/`modify` cannot clear nullable overrides. These are improvements, not reasons to redesign the entire package before a patch release.

## Performance and resource use

Good foundations: ayahs use a lazy box; search opens only on demand; page-layout indexing avoids full scans; page models have a bounded LRU; readers attempt a limited keep-alive window; callbacks/selection can use narrow listenables; banners are precompiled; gesture recognizers are reused and removed IDs are disposed.

Host diagnostic measurements from one standalone traversal, under the Flutter test runner on this Linux machine:

| Operation | Observed |
| --- | --- |
| First initialization, including asset copy | 200 ms |
| Page construction across 604 pages | p50 1.50 ms; p95 3.48 ms; max 9.44 ms |
| First search `الله`, capped at 100 | 24.4 ms, including lazy search open |
| Subsequent search `الرحمن` | 12.6 ms, 48 results |
| No-match query | 4.18 ms |

These measure repository work, not layout/raster cost or production device performance. A concurrent audit run produced similar typical times but a larger maximum; no performance guarantee should be based on either run.

Remaining concerns:

- Browser startup requested many fonts eagerly: the resource buffer retained 243 package font requests (~23.49 MB decoded font resources) even though data initialization did not complete successfully. This is a lower bound from a bounded/cached resource buffer, not a full download or retained-memory measurement. Page-model LRU limits do not establish font-loading limits.
- No in-flight per-page deduplication: controller metadata loading, explicit warming and page widgets can build the same uncached page simultaneously.
- Search scans up to 6,236 in-memory entries and fetches matching ayahs serially. There is no cancellation/debounce API, and allocating/parsing every entry on each query remains work on the UI isolate. Measure typing latency before adding a more complex index.
- Cross-page ranges resolve the page for every selected ayah serially, then eagerly load and render every selected page. Large ranges can defeat bounded cache/rendering benefits. Document intended excerpt limits or add bounded/lazy resolution.
- Keep-alive flags are computed in the page builder. Rebuilding the parent does not by itself prove offscreen retained children release their old keep-alive requests. Verify retained states/fonts after traversing many pages.
- `SurahTiming.ayahAt()` builds a filtered list on every call before binary search, making each playback tick O(n) allocation/work. Its input ordering contract says ayah order while lookup assumes time order; validate once and cache playable timings if used frequently.
- The existing performance tests time font-name generation and numeral conversion. They do not cover startup, page loading, search, frame budgets or memory.

**Release evidence to add:** Android/iOS profile-mode cold/warm startup, 100+ sequential/random page turns, selection updates, rapid jumps, spreads, zoom, search typing and foreground/background transitions. Record build/raster p50/p95/p99, peak and post-navigation memory, retained font/page counts and application download/install-size deltas. Do not optimize the inexpensive helpers before measuring the actual bottleneck.

## Accessibility and rendering

QCF glyph strings are not readable Quran Unicode text. `PageAyahWidget` uses raw `TextSpan.text` without semantic labels from `uthmaniText`/`textPlain`, and standalone decorative glyph widgets similarly lack meaningful spoken labels. Ayahs have no keyboard focus/navigation/activation model. The exposed data needed for accessible labels already exists.

**Required for accessible consumption:** spoken verse and surah/juz labels, selection state and actions, page/spread announcements, keyboard activation, and TalkBack/VoiceOver tests. Make the authentic printed-layout policy for system text scaling explicit and provide a readable alternative or accessible zoom path. Test high contrast, theme switching and large text. Default glyph styles are black; dark-theme readability requires host styling beyond the automatic banner variant.

Goldens are useful severe-layout-corruption checks, not typography/content certification: only seven page references are available, comparison tolerates structural differences, and a full run skips missing references. Require expected reference coverage in a release job and inspect special/opening pages, dense pages, last pages, surah 9, multi-surah pages and the patched page 379. Data-to-source equality does not certify the upstream source's textual correctness.

## Documentation and release maintenance

Strengths: English/Arabic guides, initialization and controller-disposal examples, callback-shape explanation, range demos, search warm-up guidance, styling hooks, offline assets description, changelog and MIT/third-party separation.

Needed corrections:

- Remove backticks surrounding whole Markdown links in both READMEs; those currently render as code rather than clickable API links.
- Add an accurate supported-platform matrix, tested SDK range, numerical package/app asset sizes and explicit initialization/storage/error contracts.
- Clarify that supplying a tap callback delegates selection to the host; the callback example logs a verse but does not select it.
- Repair examples such as `MushafFonts.basmalahStyle()` without its required `fontSize`, and the promise of populated `QuranPage.lines`.
- Explain direct repository availability/ownership without requiring accidental imports from `src/`.
- Align scale documentation with contain-fit behavior; `minScale` docs say 0.5 while the constructor defaults to 0.3. A fixed `factor` is a reference-layout scale, not necessarily a percentage above the current auto-fit scale.
- Keep Arabic docs in step with layout/zoom behavior and fix example generation instructions in both entry points.
- `dart doc .` initially resolves to the machine's standalone Dart SDK, which cannot resolve this Flutter package. Using Flutter's bundled Dart reaches dartdoc but crashes internally. Reproduce under a supported dartdoc/Flutter combination; do not classify the internal tool exception as a confirmed library defect or claim docs are successfully generated.
- Reconcile `pubspec.yaml` version 0.3.2 with the pending 0.3.3 changelog before release.

CI should run clean-checkout dependency resolution/localization generation, minimum and current supported SDK analysis/tests, immutable asset/hash checks, a strict completeness mode for release goldens, at least one native integration smoke, supported web runtime smoke if advertised, API docs generation, and package dry-run/content inspection after builds. The Hive generator deletes the existing output directory before validating all input JSON (`tool/generate_hive_boxes.dart:54`); generate into staging and validate before replacing release assets. Generator scripts and generated adapters/models should be reproducible in a clean environment; code generation was not rerun here because it would rewrite the audited implementation.

## Recommended release order

1. Fix repository readiness, tap/long-press handling, interaction-cache updates and reader/controller transitions. Move the failing probes into permanent regression tests alongside the fixes.
2. Harden storage failure/update/retry behavior, namespacing and lifetime ownership; test concurrent startup, disposal during startup, missing files, interrupted upgrades and reopen.
3. Make CI and the example work from a fresh checkout; correct package ignores and inspect the resulting archive; reconcile the release version.
4. Resolve asset terms/provenance and the patched font's permission before distribution.
5. Declare only working platforms; complete minimum-SDK/native runtime checks and web seeding/runtime checks if web is included.
6. Correct API/docs contracts, provide meaningful error and accessibility hooks, and generate usable API documentation.
7. Establish device performance/memory/application-size baselines. Defer speculative search/index or helper micro-optimizations until these show a need.

A prerelease can communicate API instability, but it does not cure failed initialization, missing text, gesture defects or uncertain redistribution rights. After the release-critical items pass, this architecture is a reasonable basis for a public 0.x package. A 1.0 readiness claim would additionally require stable lifecycle/error/API contracts and broader device/platform evidence.
