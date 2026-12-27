# Mushaf Reader publication readiness specification

Status: proposed implementation specification. Created 2026-10-12. Target: **0.4.0**, preceded by release candidates. Source: [release audit](../../audit/RELEASE_AUDIT.md) at commit `78d1d36` and its reproducible probes. This document specifies work; it does not claim that any fix, compatibility check, legal review, or benchmark has been completed.

## 1. Outcome and scope

Ship a composable, offline Mushaf rendering library whose initialization, data, selection, navigation, accessibility, platform support, and resource ownership behave predictably. A clean consumer must be able to install it, display valid Quran content, handle loading/failure, navigate and select verses, and use assistive technologies through documented public APIs.

Address **every finding in the audit**, including additional source-review concerns and missing evidence. An item is complete only when its acceptance criteria pass or when the relevant unsupported capability is explicitly removed from the release contract. A prerelease label does not waive data correctness, redistribution rights, accessibility behavior, or failure handling.

Preserve the Madinah/Hafs dataset, authoritative ayah enumeration, QCF page glyphs and uniform page scaling. Keep app shell, audio player, translations, tafsir, bookmarks, search UI, and state-management frameworks outside the package. Preserve host control over selection callbacks and styling. Do not change Quran text or glyph contours to solve layout/performance issues.

Deliver implementation, regression tests, integration tests, benchmark evidence, public API documentation, English/Arabic guides, migration guide, asset notices, reproducible generators and automated release checks.

## 2. Decisions and compatibility policy

| Topic | Decision |
| --- | --- |
| Release version | 0.4.0 because ownership, notifier exposure, argument validation and some signatures change. Keep existing 0.3.3 notes as pending history and incorporate their changes accurately into the final release notes. No 1.0 claim. |
| Default lifecycle | Library configuration is process-wide, but each controller/widget owns a distinct resource lease. Async work starts through `ensureReady()` or widget initialization, never unobserved from a constructor. |
| Custom repository | Borrowed by default. An explicit `ownsRepository: true` transfers disposal responsibility to one controller. Shared instances must remain borrowed. |
| Page anchor | `currentPage`, `currentPageInfo.pageNumber`, pager index and callbacks all identify the first numerical page of the viewport. Reading direction changes presentation, not identity. |
| Selection with callbacks | Preserve existing host-owned behavior: an installed ayah-tap callback handles selection; otherwise the package toggles selection. Apply this rule to pointer, keyboard and semantic actions. |
| Interaction-disabled mode | `enableAyahHighlight: false` disables all ayah activation and highlighting, but retains readable semantics. Introduce a separately named selection policy only if a later use case warrants it. |
| Display modes | Printed page mode preserves layout and ignores system text scaling for QCF text. Add a reflowing Unicode mode honoring system text scaling. Both provide meaningful spoken content. |
| Error behavior | Loading, loaded and failed are distinct states. Widgets provide an error builder with retry; no permanent invisible error state. |
| Platform scope | Target Android, iOS, Linux, macOS, Windows and web. Advertise each only after its runtime matrix passes. Unsupported targets fail clearly rather than constructing empty Quran data. |
| Storage | No host-global Hive path, registry, box or close operation may be modified. A portable immutable asset representation is required for web and is the native fallback if isolated Hive cannot be implemented through supported public APIs. |
| Performance | Measure device rendering and font behavior. Implement bounded work/caching; do not replace search matching or alter glyphs speculatively. |
| Font rights | Distribution and any modification need recorded permission. No implementation decision can substitute for upstream terms or authorization. |

Changes to existing public signatures must appear in `docs/migration-0.4.md` with before/after compilable snippets. Additive alternatives should retain deprecated shims where unambiguous. Incompatible interface changes for custom repositories must be called out explicitly; do not silently support two conflicting ownership contracts.

## 3. Architecture and resource lifecycle — R1

### 3.1 Responsibilities

- `MushafReaderLibrary`: configuration, default-service creation, observable readiness, shutdown of its own lease.
- Default repository: data validation, metadata lookup, search and bounded immutable page caches. It owns a storage lease, not the host application's database.
- Storage backend: platform-specific installation/access and awaited close. No selection or widget logic.
- Controller: viewport and selection state, narrow read-only listenables, readiness and navigation errors.
- Widgets: reconcile inputs, await readiness, display state, route actions and release only what they own.
- Font service: await/coalesce page and shared-font loads; report load errors.

Inject asset access, storage location/installation, clock and failure hooks into internal services so tests can exercise startup and recovery without writing into package source assets. Keep test hooks out of the public barrel.

### 3.2 Initialization state machine

Use explicit `uninitialized → initializing → ready` states, with `initializing → failed` and `failed → initializing` retry paths. Closing transitions to `closing → closed`; reuse creates a new service generation. Track a generation token so old work cannot publish caches/readiness after close, replacement or retry.

Requirements:

1. All concurrent async reads await the same initialization operation. An assigned manager is not a readiness signal.
2. Validate and hydrate metadata into temporary immutable snapshots; publish them together only after the whole initialization succeeds.
3. Sync getters perform no I/O, acquisition, initialization or ownership mutation. Before readiness they return their documented null/empty cache state. After failure they do not expose partially hydrated data.
4. Failure preserves the cause and stack, closes partial resources, releases its acquisition exactly once, clears in-flight state and permits explicit retry.
5. Completing a shared initialization must not produce a second unhandled error through an unused completer. Every caller receives a normal observed future.
6. Disposing during initialization invalidates the generation, prevents later notifications and waits for owned cleanup through an asynchronous close operation.
7. Repeat initialization with equivalent configuration succeeds. Conflicting configuration produces `StateError`, even after successful initialization; do not silently ignore a new `subDirectory`.
8. Controllers do not require initialization in their constructors. Default readiness can initialize the library lazily with its default configuration; a custom configuration must be supplied before default services open.

Any filesystem configuration accepts only a normalized relative package-cache path: reject absolute paths, traversal segments and paths escaping the designated app directory. Validate configuration before acquisition; do not treat this as a user-controlled file access API.

### 3.3 Ownership and close contract

Add `Future<void> close()` for repositories/controllers that own asynchronous resources; retain idempotent synchronous `dispose()` for Flutter teardown. `dispose()` invalidates listeners/state immediately and schedules an internally observed close. Callers that need deterministic release await `close()`. Update the repository interface and all mocks accordingly.

A default repository acquisition returns an **ownership handle** rather than exposing one shared object whose arbitrary `dispose()` decrements other owners' count. Internal shared data/services may remain singleton. Factory/`instance` documentation must not imply disposal ownership that was never acquired. If retaining `HiveQuranRepository.acquire()` as a compatibility shim, it returns an independently disposable handle.

Add `MushafReaderLibrary.shutdown()` that releases the library lease, awaits cleanup if no active consumers remain, and updates its status. It must not force-close live readers. Reject attempts to replace storage configuration while consumers remain. Reinitialization after all leases close must succeed without test-only adapter resets.

Custom repositories and external `PageController`s are borrowed unless ownership is explicitly transferred. An externally supplied `MushafReaderController` is always borrowed by the widget. Access after close fails with `StateError`; repeated close/dispose is harmless.

**Acceptance:** gated concurrent reads never finish before readiness; the Basmalah-sync/readiness probe returns 114 surahs; injected failures can be retried; no ownership leak on failed initialization; close during startup has no post-disposal notification; 100 acquire/release cycles restore the baseline; two controllers sharing a borrowed repository remain usable when either closes; conflicting configurations are detected; a fresh initialization succeeds after shutdown without clearing host Hive adapters.

## 4. Storage integrity, isolation and web — R2

### 4.1 Isolation decision checkpoint

Before implementing the native backend, test the declared minimum Hive CE dependency and intended updated constraint for supported public per-instance storage/adapter isolation. Namespacing alone is insufficient if the adapter registry or path is still host-global. Do not depend on private `src/` imports, global `Hive.init`, `Hive.close`, `resetAdapters`, overwriting a host adapter, or host box renaming.

Retain native prebuilt Hive only if the spike proves independent path, registrations, box identities and lifecycle under a host that already uses the same logical box names and adapter IDs. Record the tested mechanism and constraint in `docs/storage.md`.

If that cannot be proven, use the same generated immutable asset backend on native and web and retire runtime Hive copying. This is the prescribed fallback, not permission to ship global interference. The public repository contract is backend-neutral; consumers should not need to change reader code when the backend changes. Remove unused runtime dependencies if the fallback is selected. The native Hive implementation, if retained as an explicit optional adapter, must pass the same isolation gate.

### 4.2 Data formats and installation

Generate a versioned data manifest with schema version, source-dataset identity, SHA-256 and byte length for every shipped data asset, entity counts and a deterministic generation version. Include a lightweight ayah-to-page table and shared metadata; keep page content and search independently loadable. Package assets are trusted release inputs, but runtime validation must detect truncation, incompatible schema and missing records.

For a copied native backend:

1. Store only in a dedicated package namespace beneath the configured app-support directory; do not place generic data/manifest files at the documents root.
2. Validate bundled manifest/schema before creating a new installation.
3. Install into a new versioned staging directory, check byte lengths/checksums, open it independently and validate essential counts/bounds.
4. Close staging handles before commit. Commit an active-generation pointer using a platform-supported atomic replacement strategy; readers see either the old complete generation or the new complete generation, never mixed boxes.
5. Keep the previous generation until successful reopen. Recover abandoned staging or incomplete pointer commits on startup. Delete only package-owned generations after all leases on them close.
6. A matching manifest is insufficient when files are missing, cannot open or fail validation. Reinstall from assets once; propagate failure if repair fails. Never mark a failed asset write as installed.
7. Serialize installation across processes/isolates sharing a location using a tested lock/transaction mechanism. Do not assume an in-process completer prevents filesystem races.
8. Legacy installs are disposable read-only dataset caches. Create a new namespaced installation from bundled sources. Do not delete generic legacy `ayahs.hive`/`metadata.hive` files because they could belong to the host.

For a portable asset backend, avoid copying/migrating local files entirely. Load immutable page shards through the asset bundle without retaining all decoded pages; validate each shard before publishing it. Missing/corrupt package assets are an explicit data error, never an empty page. `subDirectory` becomes an optional native persistent-cache setting only if such a cache exists; deprecate it with clear documentation if the backend needs no disk cache.

### 4.3 Web behavior

Use conditional platform imports. No filesystem/path-provider operation may run on web. The portable representation must contain glyphs, Unicode text, metadata, layout fragments and search inputs, with native/web output equality for the complete dataset.

Default web correctness must not require persistent browser storage. If IndexedDB caching is added, its failure/private mode/quota restrictions fall back to verified bundled assets. Version persisted caches using manifest identity and commit a complete new generation transactionally. Never seed IndexedDB by opening empty boxes and calling them ready.

Offline means reading requires no API/CDN requests once the host has made the application/package assets available offline; browser first-install offline availability remains a host service-worker responsibility. Document that distinction.

**Acceptance:** native failures under debug/profile/release produce the same observable error; missing file, altered bytes, malformed manifest, adapter/schema mismatch, out-of-space, denied permissions and interrupted update are covered; old complete data survives failed upgrades; a host Hive fixture is unchanged; web cold/warm startup, cache disabled, private storage failure, refresh, offline after host asset caching and upgrade all display pages 1/2/379/603/604 and search correctly. All 604 pages and 6,236 ayahs agree across backends.

## 5. Error and retry API — R3

Add a public structured failure type with stable codes: `initialization`, `assetMissing`, `dataCorrupt`, `storageUnavailable`, `fontUnavailable`, `unsupportedPlatform` and `operationFailed`. Carry a safe message, cause, stack and retryability. Do not expose filesystem paths/raw exceptions as default user text. Invalid arguments remain `ArgumentError`; access after disposal is `StateError` rather than a retryable failure.

Reader/page/range/ayah widgets accept a shared error builder contract: `(BuildContext, MushafFailure, VoidCallback? retry) → Widget`. A retry callback exists only for retryable failures. Keep custom loading widgets, but never use them for failures. Default error content is concise and localized, e.g. “Could not load this page” and “Retry”; hosts can replace it completely. Standalone Basmalah/Juz/Surah widgets must surface errors through the same hook or documented parent error propagation.

Expose read-only controller operation/readiness error state or an error listenable for host chrome. Every background warmup/preload task catches and reports errors through a documented nonfatal path; errors in the visible page remain fatal for that page. Retry coalesces repeated clicks, invalidates stale results and attempts current inputs only.

Main-page failures never return fabricated Quran text, an empty successful page, or silent substitutes. If loading a new valid page fails, retained previous content must remain labelled as the previous page; do not relabel stale text as the requested page.

**Acceptance:** custom/default error builders and retry are tested; invalid input has a distinct error; no duplicate unhandled-zone errors; multiple retries run one operation; failures from repository and font loader are visible; late errors from old inputs cannot overwrite the new page.

## 6. Interaction, selection and caching — R4

Per-ayah gestures must support short tap and long press simultaneously through one correct gesture-arena implementation. A long-press recognizer's release event must never substitute for a tap. Use Flutter's gesture arbitration; do not fire tap on pointer-up after a drag was won by scrolling. The implementation may use a combined internal recognizer or hit-tested tap/long-press recognizers; validate its semantics and keyboard integration before choosing it.

Behavior:

- A short primary-button/touch activation dispatches one tap.
- Long press dispatches one long-press callback and no tap on release.
- Drag, cancellation, secondary pointers and movement beyond slop do not activate a verse accidentally.
- Gesture targets use actual text-fragment bounds, including multiline ayahs; tapping adjacent whitespace does not select the wrong verse.
- Disabled interaction removes both actions and styling without removing spoken text.
- Pointer, keyboard and accessibility activation share one dispatch function and the same host-owned callback/selection rule.

Cache identity includes content, immutable fragment values, text styles, selected ID, newline handling, enabled state, available actions and semantic-content identity. Callback closures may read current widget values, but recognizer type/presence must be reconciled on changes. Dispose removed recognizers and obsolete types immediately; keep retained recognizers only when still appropriate. Do not keep a mutable fragment-list alias as the old cache snapshot.

**Acceptance:** the three existing gesture/cache probes pass. Add short/long/cancel/drag/multiline cases, both callbacks added/removed/replaced, enabling/disabling interaction repeatedly, changing fragments while a gesture is active, and semantics activation. Recognizer count remains bounded by displayed fragments and returns to zero after teardown.

## 7. Controller, viewport and widget updates — R5

### 7.1 Navigation contracts

Validate `pagesPerViewport ∈ {1,2}` and `initialPage ∈ [1,604]` before arithmetic or resource acquisition. Selection IDs are null or 1–6,236. All public setters validate at runtime, including release builds.

Normalize spread anchors as `((requestedPage - 1) ~/ 2) * 2 + 1`. `jumpToPage(4)` in spread mode anchors at 3; its metadata is page 3. `currentPages` returns `(currentPage, null)` in single-page mode and `(anchor, anchor+1)` in spread mode where the second exists. Update callback tuple types accordingly. `currentPageInfo` always corresponds to the anchor. `currentPagesInfo` exposes both slots without changing this contract.

Readiness and navigation methods return observable futures for success/failure. Methods may accept navigation before a pager attaches; state must be applied on attachment. Direct navigation validates rather than ignoring bad input. `nextPage`/`previousPage` at the book boundary are documented no-ops.

Publish page-number changes immediately with metadata cleared/pending; publish metadata only when it corresponds to the same current generation/anchor. Async callback results cannot arrive out of order. A navigation future superseded by a newer request must not later change the active page. Preserve externally driven `PageController` scrolling/animations; guard against resize-only events without rejecting legitimate external navigation.

### 7.2 Widget reconciliation

On controller replacement: detach old page/selection/error listeners, invalidate old initialization/load tasks, release the old controller only if owned, install the new controller and listenables, synchronize mode, await readiness and display the new state. A listener on the old controller must no longer rebuild the widget.

Internal ↔ external replacement uses the incoming external controller's page or the outgoing current page when creating an internal replacement. `initialPage` remains constructor-only and must not reset live navigation during an unrelated rebuild. Mode changes preserve the verse/page context and normalize the anchor, regardless of controller ownership. Retain logical focus where the selected/focused ayah remains visible.

Use one common input-load pattern for all leaf/page/range widgets. Reload on changes to identity, repository/controller, newline policy or transition from supplied data to fetched data. Changing style alone does not refetch data. A new data dependency invalidates same-page cache references and stale work.

Pass the resolved repository through range → shared surah-block → Basmalah/Juz/name/header paths. Custom repository operation must never require default library initialization or touch the global default backend.

**Acceptance:** both reader/controller probes and Ayah reload probe pass; test the full ownership transition matrix, every widget's repository/data/fallback changes, replacing dependencies during failed/pending loads, switching 1→2→1 on pages 1/2/3/603/604, rapid programmatic navigation, swipe vs resize, external animations, out-of-order callbacks and custom-repository ranges containing Basmalah.

## 8. Public data, validation and API surface — R6

### 8.1 Proposed public API inventory

These names define the implementation target. Resolve necessary naming changes in the API review before coding and update this spec/migration together.

| Surface | Addition/change |
| --- | --- |
| `MushafReaderLibrary` | Idempotent `ensureInitialized`, configuration-aware `isInitialized`, awaited `shutdown`; no forced teardown of live consumers |
| `IQuranRepository` | Awaited `close`; named `removeNewLines`; optional search cancellation; immutable outputs |
| `MushafReaderController` | `ownsRepository: false` for injection, awaited `close`, observable readiness/navigation futures, read-only selection/page/error/zoom interfaces |
| `MushafFailure` | `code`, safe `message`, `cause`, `stackTrace`, `isRetryable` |
| `MushafErrorBuilder` | Widget builder receiving context, structured failure and nullable retry action |
| `MushafErrorListenable` | Read-only current operation failure/readiness status; commands remain on the controller |
| Reader/page/range/ayah and fetching leaf widgets | `errorBuilder`; reader/page/range also get `displayMode` and `accessibilityLabels` |
| `MushafDisplayMode` | `printed` and `readable` |
| `MushafAccessibilityLabels` | Arabic/English defaults and host-supplied formatting for verses, continuation, surah, juz, page/spread, loading/error/actions |
| `MushafFonts` | Awaited `ensureLoadedForPage` and shared-font readiness for raw-style consumers |
| `SearchCancellationToken` | Per-request `cancel`/read-only cancellation state; cancelled search completes with a documented cancellation exception, never a misleading empty match list |
| Viewport metadata/callbacks | Nullable second page in single mode; canonical first-page anchor |
| Scale/style copy/reset | Omission preserves overrides; explicit reset clears them through documented typed methods or sentinel support |

Do not add implementation-specific storage types to ordinary reader constructors. New interface methods require updating all custom-repository examples and test doubles.

### 8.2 Error/return rules

| API category | Contract |
| --- | --- |
| Out-of-range page/ayah/surah/juz/hizb, invalid scale, negative result limit | `ArgumentError`, consistently before I/O where possible |
| Async required entity lookup | Complete model; absent valid bundled record is `dataCorrupt`, not an empty model |
| Existing optional surah lookup | Preserve nullable signature for custom repositories; null means a valid but intentionally absent entity. Default complete dataset treats absence as corruption. |
| Sync caches before ready | Documented null/empty, no side effects |
| Sync lookup after ready | Immutable result; missing default entity reported through integrity/readiness validation |
| Search empty normalized query or `maxResults: 0` | Empty immutable list |
| Search no matches | Empty immutable list |
| Closed controller/repository | `StateError` |

Change positional newline booleans to named `removeNewLines` arguments in the canonical repository/controller APIs. Explain migration for custom repository implementers and callers. Keep existing callback names/model-vs-ID shapes, but document them consistently.

### 8.3 Immutable data and actual line metadata

All public list/map/set fields and returned collections are immutable defensive snapshots, including nested fragments, timing data, surah/juz/hizb metadata and page-cache entries. Mutation of constructor input collections must not mutate stored models. Use supported Freezed generation or explicit wrappers compatible with the declared minimum SDK; do not rely on disabled collection immutability for published models.

Populate `QuranPage.lines` from glyph newline boundaries and intersect ayah spans with each line. Indices are UTF-16 offsets into `glyphText`; starts inclusive, ends exclusive. Define handling of newline delimiters, empty lines, continuation lines and opening-page chrome in docs and tests. These are **encoded text lines**, not fabricated physical positions; preserve original printed line numbers separately only when authoritative source data provides them. Never use `PageLayouts.lineStart` as a character offset.

Bounds must be valid, ordered and nonoverlapping as appropriate. Page-local fragments cover the intended glyph text; global ID mappings exactly cover 6,236 ayahs; surah counts sum correctly; juz/hizb divisions cover their intended full range without gaps. Reject inconsistent custom start tables at runtime before computing incorrect IDs.

### 8.4 Public exports and customization

Expose only `MushafSelectionListenable`, `MushafPageListenable` and read-only zoom/error interfaces as controller properties. Make concrete notifiers and their setters internal, including test-only merged/recognizer helpers. Controller commands are the only public mutation path.

Keep one primary `mushaf_reader.dart` entrypoint. Expose the supported default repository factory/handle if direct repository access remains documented; if Hive is retained, expose it through an explicit documented storage entrypoint instead of encouraging `src/` imports. Verify every documented symbol is importable.

Add unambiguous clearing of nullable scale/style overrides using typed reset methods or a sentinel-based `copyWith`; `modify` still composes modifiers in order. Define omission versus explicit clearing for background color, custom banner paths, fixed font sizes/factor and per-element modifiers. Test fonts/package identity cannot be overridden accidentally by a style modifier.

**Acceptance:** invalid-argument matrix passes; cached/nested models and constructor inputs cannot be mutated to corrupt another reader; nonempty real line data is available for every nonempty page; model equality/hash remain stable; external consumers cannot call internal notifier setters; style resets return to automatic/theme defaults; all migration snippets compile using public imports only.

## 9. Range rendering and layout — R7

Single-page range bounds may both be omitted (whole page) or both supplied (inclusive interval). A lone bound is `ArgumentError`. Reversed endpoints normalize to the same inclusive reading-order interval. Explicit ayah IDs are validated, deduplicated and rendered in canonical ascending Quran order; rename documentation that promises arbitrary explicit order. Empty explicit selections produce `ArgumentError`. Supplied `pageData.pageNumber` must match the requested page.

Build a compact ayah-to-page lookup during generation so page grouping does not perform thousands of serialized verse reads. Resolve distinct required pages with bounded concurrency, reuse cached/in-flight loads and preserve canonical output order. Set a default maximum of **20 distinct pages** for eager excerpt widgets; exceeding it returns a documented argument error. Hosts needing full-book passage rendering use a lazy page builder rather than raising this bound silently. The limit is a proposed resource policy and must appear in API docs/migration guidance.

Full-page layout obeys a hard physical width cap. Preferred `minScale` may yield to available width/height; it must not force clipping. For bounded height, contain-fit takes precedence over minimum scale at reading boost 1. Boost may introduce vertical scrolling up to width-fit. Zero-size constraints return empty layout safely; reject NaN/negative/inconsistent configuration. Validate `min ≤ max`, positive reference width/font sizes and finite boosts/factors.

A fixed `factor` is an absolute multiplier of the reference page and is capped by physical constraints. Fixed font sizes can intentionally change printed geometry; explain this and permit vertical scrolling without horizontal overflow. Default body/banner/header colors resolve against theme; explicit user styles win. Theme changes update ink and banners without refetching data or resetting selection.

**Acceptance:** width probe passes; golden/layout tests include 0/100/150/320/390/768-wide panes, short landscape heights, split-screen spreads, high DPR, unbounded dimensions, custom minima and boosts, dark/high contrast themes, full/single/multi-surah ranges and page/ID mismatch. Rendered content never silently loses a requested verse.

## 10. Accessibility and readable mode — R8

Accessibility is part of the renderer contract, not an example-only feature. Add a configurable semantic label formatter/localized message provider, with usable Arabic and English defaults. Hosts can supply their own labels without replacing glyph rendering.

### 10.1 Semantic content and actions

- Each displayed ayah exposes readable Uthmanic Unicode text (plain Unicode fallback), surah name/number and verse number. Never expose PUA/QCF glyph strings as the spoken label.
- A multiline ayah forms one semantic action target with the union of its visible fragment regions. A verse continuing across pages is labelled as a continuation; announcing full verse text is acceptable if explicitly identified, without claiming the entire verse is visible.
- Partial excerpts expose only included ayahs. Surah names/juz labels/page numbers are meaningful spoken text; decorative banner artwork is excluded when its textual label is separately exposed. Basmalah is spoken once.
- Reading traversal follows canonical Quran order; offscreen kept-alive pages are excluded from semantics and keyboard traversal. A spread follows the documented numerical/Quran sequence, independent of visual row direction.
- Include selected state and supported tap/long-press actions only when enabled. Semantics invoke the same dispatcher as pointer input. Read-only pages remain readable with no activation actions.
- Announce settled page/spread changes once with meaningful localized labels. Do not announce every intermediate animation frame, metadata refresh or selection repaint. Coordinate built-in announcements with a host override to prevent duplicates.
- Semantics loading/errors/retry must be discoverable. Missing Unicode semantic text is a data-integrity error for the default dataset, not a reason to speak glyph codes.

Resolve semantic metadata from the same injected repository/snapshot as the glyph page. Hydrate only bounded visible-page data; no extra full-Quran load during a semantics rebuild. Prefer adding validated page-local accessibility metadata during generation. Custom repositories can provide readable verse metadata through the existing ayah lookup or a documented batch capability.

### 10.2 Keyboard and focus

Provide one focusable entry for the page/passage and roving verse focus: Tab enters/leaves; unmodified Up/Down moves through canonical verse order within the viewport; Enter/Space activates; Shift+F10 invokes the long-press/context action if available. PageUp/PageDown navigate pages/spreads in `MushafReader`; standalone pages do not invent navigation. Cross-viewport verse focus requests navigation through the controller and restores focus after load when supported.

Shortcuts operate only when the reader owns focus. Do not intercept host text-field input. Keep existing Ctrl/Command zoom controls, support explicit keyboard/button zoom commands for assistive users, and distinguish focused from selected verses visually. Focus indicators do not change line breaks. Ensure scroll-into-view for focused ayahs, including boosted pages.

### 10.3 Reflowing Unicode presentation

Add an explicit `MushafDisplayMode.printed` / `.readable` setting on reader/page/range widgets and a themeable Unicode text style. Printed is the existing default, preserving QCF proportions with explicit `TextScaler.noScaling` for glyph text; state this policy clearly. Readable renders the same selected page/range's Uthmanic Unicode verses as reflowing RTL text with verse identifiers and semantic actions, honoring system `TextScaler`, available width and locale. It may scroll vertically; it does not promise printed pagination geometry. It must not require network access or introduce translation content.

Apply meaningful text scaling to controls/chrome/error content in both modes. A host can expose a mode toggle; demonstrate one in the example. Reader zoom remains bounded in printed mode and must not masquerade as system accessibility scaling.

**Acceptance:** semantic-tree tests assert actual Unicode, order, labels, selection and actions; no raw glyph labels, duplicate multiline actions or offscreen pages. Keyboard tests cover focus/activation/navigation/mode changes/error recovery. Manual TalkBack and VoiceOver flows cover reading, selection, context action, paging, retry and mode switching. At text scales 1.0/1.5/2.0/3.0, readable text reflows without clipping; printed glyph geometry stays stable. Test high contrast, reduced motion, RTL/LTR host shells and large touch-target alternatives. Automated semantics are necessary but do not replace manual screen-reader evidence.

## 11. Performance and bounded resources — R9

### 11.1 Required changes

- Coalesce each page load/build and font load by identity/generation. Concurrent callers share one operation. Remove in-flight entries on success/failure; a failed page can retry.
- Keep the default page LRU at 16 entries for single page and 20 for spread mode, with immutable entries. Define shared-reader capacity centrally so one reader's mode cannot unpredictably shrink another's working set. Consumer capacity requests combine as the maximum active requirement.
- Keep only visible and immediate neighbor **viewports** alive: at most 3 pages in single mode / 6 in spread mode after transitions settle. Offscreen children must observe retention-window changes directly or be actively evicted; a stale builder flag is insufficient. Semantic/focus retention is limited to visible pages.
- Decode/cache normalized search entries once on first use. Do not allocate/parse the entire serialized index for every keystroke. Preserve Arabic normalization and global-ID result order.
- Add an optional cancellation token to search; cancellation is checked between bounded work chunks and before publishing results. Yield scanning/materialization work to keep UI-isolate chunks below 4 ms on benchmark devices, or use a verified worker strategy. Bound parallel result fetches (initial setting 8). A cancelled query releases only its own work, not another reader's shared index. Search UI debounce remains host-owned; example demonstrates latest-query-wins behavior.
- Generate direct ayah→page mapping and impose R7's excerpt bound. No unlimited eager multi-page render.
- Validate/copy timing input once: playable windows sorted by start time, positive intervals, no overlapping playable windows, unique positive verse IDs and valid surah IDs. Permit intro ID 0; reject other invalid IDs. Gaps are valid and return null; endpoints use `[startMs,endMs)`. Cache sorted playable windows and verse lookup/total duration. `ayahAt()` is allocation-free O(log n) after construction/deserialization; model immutability makes the cache safe.

### 11.2 Fonts

Measure first-view font requests on each platform. On web, load shared and needed page fonts on demand through a coalesced package font service, avoiding eager download of all 604 page fonts. If this requires removing declarative font registration, apply a consistent supported loading contract across platforms and preserve public font-family/package identities.

All package renderers await the needed fonts before painting glyphs. Add a public `MushafFonts.ensureLoadedForPage(page)`/shared-font loader for consumers composing raw text styles; document that obtaining a style alone does not load a font. Prewarm visible/immediate neighbor pages only. Avoid redundant copies of font bytes after registration. Never claim engine-registered fonts can be unloaded unless that is verified through supported APIs.

Opening a first single page should request no more than its visible/neighbor page fonts plus the shared font; opening a spread may request up to six page fonts plus shared. Record retained engine memory over full-book navigation separately; byte-LRU eviction does not prove engine font eviction. Authorized font format optimization is allowed only after R12's terms gate and glyph equivalence checks; an alternate bitmap/text renderer requires its own reviewed design, not a hidden fallback changing script.

### 11.3 Benchmark plan and proposed release budgets

Commit a reproducible profile-mode harness using a fixed dataset and scripted flows. Record device/model, OS, renderer, SDK, refresh rate, run count and cold/warm/cache conditions. Use at least five measured runs after a warmup for warm operations and five fresh cold starts. Host test timings are diagnostics only.

| Measurement | Proposed gate on designated 60 Hz midrange Android and iPhone |
| --- | --- |
| Cold initialization → first readable page, offline | p95 ≤ 1,500 ms, excluding OS process launch; instrument data and fonts separately |
| Warm cached page data retrieval | p95 ≤ 5 ms |
| Warm normal/spread navigation and selection | build and raster p95 ≤ 16.7 ms independently; frames exceeding 33.3 ms ≤ 1% during the fixed flow |
| Warm search → capped results | p95 ≤ 100 ms; first-query cost reported separately; no UI-isolate scan chunk >4 ms |
| Repeated query/navigation retention | After two full traversals, no monotonic growth in package-owned state; post-GC second-pass Dart heap within max(5 MiB, 10%) of first-pass steady state |
| Page/recognizer/cache counts | Within declared bounds after frames settle; zero owned recognizers/listeners after close |
| Download/install size | Exact before/after consumer deltas recorded; no undeclared alternate fonts, duplicate package assets or unexplained duplicate binaries |

These are targets, not existing measurements. Select and name devices before the implementation benchmark phase. If a target cannot be met, document root cause and an explicit reviewed budget change; silently dropping a failing benchmark is not completion. Measure low-end Android and desktop/browser separately for published limitations. Report peak/RSS/native font memory even where it differs from the Dart-heap gate.

**Acceptance:** operation-count tests prove deduplication and bounded fetching; cancellation prevents stale results; retained widget/recognizer tests traverse 100+ pages; full dataset search parity remains unchanged; timing lookup boundary/order/overlap tests pass; web network capture meets the font-request bound; device benchmark report meets or explicitly resolves every target.

## 12. Tests, source verification and visual fidelity — R10

Move the ten audit behavior probes into appropriate permanent test suites, keeping descriptive assertions and fixing teardown through real lifecycle APIs rather than resetting global Hive. Replace the audit-only duplicate probes with links once regression coverage exists; preserve the original audit/evidence as history.

Test layers:

1. Unit: state machine, failures/retry, lease accounting, argument validation, data/schema/hash checks, normalization/search cancellation, page deduplication, line/fragment generation, immutable collections, timing, scale math.
2. Widget: input-transition matrix, gestures, selection parity, theme/constraints, loading/error/retry, keyboard/focus, semantic trees and retained state.
3. Integration: actual native plugin/filesystem behavior where retained, host-Hive coexistence, release/profile failures, browser runtime/offline/storage restrictions, locale switching and public consumer setup.
4. Complete dataset: every shipped page/ayah/source mapping, Unicode fields, divisions, fragment/line offsets and manifest equality; all tests read temporary copies or read-only inputs and never rewrite release assets.
5. Visual: smoke refs on normal PRs; a strict 604-page release comparison with no missing refs/skips. Keep density/structure checks and add tighter page-region or deterministic rendered goldens where needed to detect line-count/marker/boundary errors. Cross-platform anti-aliasing differences need documented tolerances, not broad thresholds hiding layout defects.

Expand the reference set to page 379 and representative opening/surah-9/multi-surah/dense/last pages immediately. The release full set can be stored as a pinned checksum-verified CI artifact rather than 604 PNGs in the published package. Missing/inaccessible reference artifacts fail the release gate. Fixing a golden requires explaining the content/layout cause; do not regenerate expected images blindly from broken candidate renders.

Have a qualified Quran-text reviewer compare shipped source identity, text/glyph correspondence and the patched/critical page renderings against authoritative references. Data equality tests establish consistency with a source, not independent certification of that source. Record reviewer/date/scope and unresolved exceptions; no claim of certification beyond the review's actual scope.

**Acceptance:** full test matrix passes without skips where required; fault tests pass in product-mode paths; all ten original failures become passing regressions; source assets remain byte-identical after tests; required visual references are present and reviewed; Quran-text verification evidence is recorded.

## 13. Package, example, CI and documentation — R11

### 13.1 Distribution

Make `.pubignore` explicitly exclude root/nested build caches, `.dart_tool`, coverage, local research, alternate unused fonts, maintenance tools/source JSON, audit artifacts and large test references. Publish only required runtime assets, library sources/generated files, pubspec, README(s), changelog, license/notices and a minimal working example where useful. Never publish tests that require omitted source data/tools.

Create a staging archive both from clean checkout and after test/build/doc generation. Compare normalized path lists and runtime-asset digests; the package contents must not depend on local build history. Target **<100 MB compressed** and **<256 MB uncompressed** as release budgets, distinct from actual server validation rules. Fail on forbidden paths even if archive size passes. Record consumer app assets separately from package download size.

Run `flutter pub publish --dry-run` against staged content with no actual publication in the implementation workflow. Zero warnings, no unexplained size hints, accurate metadata/version/platforms and legal notices are required. Verify installability by a separate throwaway app using the staged package, not a path dependency on a dirty development tree.

### 13.2 Example and CI

Pin an SDK in a committed configuration actually consumed by CI. Keep package minimum at Flutter 3.38 / Dart 3.10 only if dependency resolution, generation compatibility, analysis, tests and a minimal consumer pass there; otherwise raise both with a migration explanation before release. Test pinned minimum and current stable; do not rely on the machine's ambient standalone Dart SDK.

Commit example localization bindings for immediate checkout usability and provide an explicit regeneration command. CI regenerates them and requires no diff. Fix the Cupertino icon/font warning by using declared fonts or replacing undeclared icons. Run root analysis after dependency resolution with example bindings available.

PR checks: formatting of handwritten code, strict static analysis (including informational issues), unit/widget/data tests, localization/codegen no-diff checks, smoke goldens, example compile, package-content inspection. Generated code is formatted by the pinned generator rather than handwritten edits; define explicit generated-file exclusions without concealing handwritten diagnostics.

Release checks add: minimum/current consumer matrix, native runtime evidence for every advertised OS, browser runtime and supported browser matrix, 604-page visual gate, API doc generation, device benchmarks, provenance review and staged publish validation. At minimum test Chromium and Firefox for web; document Safari status based on an actual runtime test. Device/manual jobs may be recorded signoffs tied to the release commit, not a pretend automated success.

### 13.3 Documentation deliverables

Update English and Arabic together:

- Compilable quick start using only public imports; optional explicit readiness, borrowed/owned repository examples, async close and shutdown.
- Platform/minimum-SDK/browser matrix, offline limitations, exact measured package/app size and startup/font behavior.
- Error codes/builders/retry and data-failure recovery; no recommendations to clear host databases.
- Callback shapes and host-owned selection; keyboard and accessibility actions; printed/readable modes, text scaling and theme defaults.
- Canonical spread anchoring/callback timing; range order/bounds/limits; populated encoded-line metadata.
- Scale defaults and physical-cap semantics, absolute factors, nullable resets, font/style loading.
- Search normalization/order/cancellation/warmup; avoid equating asset bytes with actual runtime RAM.
- Timing input validation/order and interval boundaries.
- Direct repository surface and custom implementer checklist; version migration and removed/internalized APIs.
- Example generation/run commands; maintenance/codegen/font/reference regeneration commands; source/third-party rights notices.

Fix Markdown API links, missing `fontSize` examples and pending changelog/version mismatch. Add a small compiling docs-snippet harness rather than relying on visual inspection of fenced code alone.

Generate usable API HTML with a pinned supported Flutter/Dart/dartdoc combination. Reproduce/report the observed dartdoc internal failure separately and pin a working supported combination; do not suppress malformed docs or record the tool crash as success. Check unresolved links and public API coverage. Archive docs evidence and instructions for future releases.

**Acceptance:** a fresh clone can analyze/test/run the example using stated commands; all snippets compile; English/Arabic topics agree; current and minimum SDK checks pass; codegen leaves no diff; staged contents are stable and within budgets; API docs build with no unresolved public-reference warnings.

## 14. Asset provenance and generator safety — R12

Create `THIRD_PARTY_NOTICES.md` and a machine-readable provenance inventory containing each font family/source dataset/banner/reference-artwork group, source URL, acquisition/version/date, hashes, applicable terms, attribution requirements and whether modified. Keep MIT source licensing separate from third-party terms; do not label unspecified freeware as MIT.

For `QCF4_379.otf`, record the original/modified hashes and exact patch script/diff, review of its visual/textual effect and evidence that redistribution/modification is permitted. If permission is unavailable or forbids modification, use an authorized unmodified asset and solve the collision through rendering changes that preserve text, or obtain explicit permission. Do not generate a replacement contour patch until its rights are resolved. Store provenance/terms where redistribution of the terms themselves is allowed; otherwise provide retained evidence and a precise authoritative link.

Fonts, Quran datasets and external raster/SVG references each require their own notices. Publisher/maintainer owns the final rights decision and evidence. A unavailable URL is unresolved evidence, not proof of permission or violation. The release remains gated until each shipped asset has an established right to distribute.

Generator requirements:

- Validate all input files/schema/counts before touching existing outputs.
- Generate in a temporary staging directory; close all handles; verify full dataset/manifest; swap outputs only after success.
- Pin generator tooling/source identities and deterministic ordering. Compare normalized model outputs where storage format bytes cannot be deterministic; explain any nondeterminism before release.
- Exit nonzero on failures and leave last known-good assets untouched. Fetch scripts need bounded retries/timeouts, explicit source-version/checksum tracking and schema validation.
- Generate native and portable-web data from one canonical validated model; require full parity, including Arabic normalization and accessibility fields.
- Maintain font declarations/load maps from a verified inventory; fail on missing/duplicate/out-of-range families. Regeneration never silently edits Quran text.

**Acceptance:** missing/invalid input and mid-generation failure preserve prior outputs; clean regeneration matches expected semantic checksums and produces no unexplained tracked diff; native/web parity passes; complete rights inventory and required notices are present; patched-font decision is resolved with evidence.

## 15. Implementation sequence and review units

Each unit ends with its acceptance tests and updated docs. This is a dependency order, not a request to ship intermediate broken states.

| Unit | Work | Dependencies | Done when |
| --- | --- | --- | --- |
| A | Stabilize regression probes, define error/ownership/public API migration contracts | None | Tests reproduce ten failures reliably; migration/API signatures reviewed |
| B | Storage isolation spike, canonical portable format, safe generators and provenance inventory | A | Native strategy selected through isolation test; portable parity and non-destructive generation pass |
| C | Readiness state machine, leases, close/shutdown, installation/recovery or asset backend | B | R1/R2 fault/lifecycle tests pass |
| D | Controller navigation/metadata/listenables; error/retry and input reconciliation | C | R3/R5 transition tests pass |
| E | Dual gestures, cache reconciliation, layout/range correctness and immutable line models | D | R4/R6/R7 tests and original probes pass |
| F | Semantic metadata, keyboard/focus, localized labels and readable mode | B, D, E | R8 automated and manual evidence passes |
| G | Deduplicated loads, bounded retention/search/ranges/timing, deferred fonts | C, E, F | R9 operation bounds and device/browser benchmarks pass |
| H | Complete reference/data validation, consumer/platform integration matrix | C–G | R10 and platform evidence pass |
| I | Packaging, clean CI/example/codegen/docs, bilingual migration and release candidate | A–H | R11 passes on clean staging |
| J | Final provenance/patch decision, manual signoffs and release checklist | B, H, I | R12 resolved; every release gate below has evidence |

Provenance outreach and device scheduling can proceed independently of coding, but unresolved external evidence must stay visible. No estimate of completion time is assumed here.

## 16. Audit traceability

| Audit item | Requirement |
| --- | --- |
| Repository readiness, sync Basmalah bypass, failure retry | R1, R3 |
| Tap/long-press failure and gesture cache omissions | R4 |
| Controller replacement/internal mode changes | R5 |
| Web path-provider/filesystem/empty data | R2, R11 |
| Release copy swallowing, missing files, non-atomic upgrades, blank failures | R2, R3 |
| 167.8 MB archive, build caches, unused TTF/duplicated test assets | R11 |
| Missing `.fvmrc`, absent example localization bindings | R11 |
| Font modification/distribution and dataset/artwork provenance | R12 |
| Spread metadata mismatch, narrow-pane cap, newline updates | R5, R7 |
| Borrowed repository disposal, global Hive integration and reset/ref leaks | R1, R2 |
| Constructor async work, stale readiness/error futures, warmup failures | R1, R3, R5 |
| Leaf widget swaps/fallback data, range default-repository leakage | R5 |
| Empty line metadata, invalid page/mode/ID inputs | R6 |
| Mutable cached collections and input aliases | R6 |
| Concrete exported notifier mutation, undocumented repository availability | R6, R11 |
| Positional booleans, inconsistent errors, nullable resets | R6 |
| Eager fonts, page-build duplication, search work/cancellation | R9 |
| Serial/eager large ranges, stale offscreen keep-alive | R7, R9 |
| Playback timing allocations/order assumptions | R9 |
| Missing frame/memory/app-size/minimum-SDK/native evidence | R9–R11 |
| Spoken glyphs, missing actions/focus/announcements, text scaling/dark contrast | R7, R8 |
| Tolerant sparse/skipped goldens and source-certification limits | R10 |
| Broken links/examples, callback/scale docs, Arabic parity, dartdoc failure | R11 |
| Version mismatch and unsafe/nonreproducible generation | R11, R12 |

## 17. Publication gates and unresolved evidence

All gates are mandatory for the advertised feature/platform set:

- [ ] All R1–R12 acceptance criteria have tests/evidence tied to the release commit; no original regression is left failing.
- [ ] Default data and accessible Unicode content are complete; no failure path reports a successful empty Mushaf.
- [ ] Runtime isolation, concurrent startup, repair/upgrade, disposal and retry are verified in product-mode paths.
- [ ] Keyboard, semantic-tree, readable-mode and TalkBack/VoiceOver flows pass.
- [ ] Every advertised OS/browser and minimum SDK has actual successful consumer evidence.
- [ ] Strict complete visual/data/source checks pass with no missing release refs; qualified content-review scope recorded.
- [ ] Device rendering/search/startup and resource bounds meet agreed budgets; browser font requests are bounded.
- [ ] Fresh-checkout CI/example, generation no-diff checks, snippets, bilingual docs and API docs pass.
- [ ] Staged package contains only intentional distributable files; size/asset-content checks and publish dry-run pass.
- [ ] All third-party redistribution terms and the patched-font decision are resolved; notices are included.
- [ ] Version/changelog/migration/platform metadata agree; release-candidate consumer smoke passes.

Evidence still to obtain during implementation: supported native storage isolation mechanism, upstream asset permissions/patch rights, designated benchmark devices, device/manual accessibility sessions, complete visual references and content review, working dartdoc toolchain, and per-platform consumer results. These are assigned implementation/release tasks, not reasons to omit the corresponding requirements.

The implementation work is complete when these gates pass. Actual publication is a separate action requiring an explicit instruction to publish.
