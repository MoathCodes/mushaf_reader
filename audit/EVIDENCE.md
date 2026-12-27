# Selected audit command output

See [RELEASE_AUDIT.md](RELEASE_AUDIT.md) for interpretation and limits.

## Existing suite

```text
00:12 +134: All tests passed!
```

## Publish dry run

```text
Total compressed archive size: 167 MB.
Validating package...
Package validation found the following hint:
* Your package is 167.8 MB.
  
  Consider the impact large downloads can have on the package consumer.
The server may enforce additional checks.

Package has 0 warnings and 1 hint.
```

## Native probes

```text
00:01 +0 -3: Some tests failed.

Failing tests:
  /home/moath/Projects/mushaf_reader/audit/native_probes_test.dart: concurrent data access awaits repository initialization
  /home/moath/Projects/mushaf_reader/audit/native_probes_test.dart: internally owned reader synchronizes page mode
  /home/moath/Projects/mushaf_reader/audit/native_probes_test.dart: sync basmalah lookup does not bypass metadata initialization
```

## Layout probes

```text
00:00 +0: loading /home/moath/Projects/mushaf_reader/audit/layout_probes_test.dart
00:00 +0: width-fit respects narrow panes
00:00 +0 -1: width-fit respects narrow panes [E]
  Expected: a value less than or equal to <100>
    Actual: <150.0>
     Which: is not a value less than or equal to <100>
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  audit/layout_probes_test.dart 10:5                  main.<fn>
  
00:00 +0 -1: page metadata agrees with currentPage in spread mode
00:00 +0 -2: page metadata agrees with currentPage in spread mode [E]
  Expected: <3>
    Actual: <4>
  
  package:matcher                                     expect
  package:flutter_test/src/widget_tester.dart 473:18  expect
  audit/layout_probes_test.dart 18:5                  main.<fn>
  
00:00 +0 -2: Some tests failed.

Failing tests:
  /home/moath/Projects/mushaf_reader/audit/layout_probes_test.dart: page metadata agrees with currentPage in spread mode
  /home/moath/Projects/mushaf_reader/audit/layout_probes_test.dart: width-fit respects narrow panes

```

## Host data metrics

```text
00:00 +0: loading /home/moath/Projects/mushaf_reader/audit/data_metrics_test.dart
00:00 +0: all bundled pages and ayahs are readable
surahs.hive changed, copying...
ayahs.hive changed, copying...
search_index.hive changed, copying...
juzs.hive changed, copying...
hizbs.hive changed, copying...
pagelayouts.hive changed, copying...
metadata.hive changed, copying...
HOST METRICS init=200ms page build p50=1501us p95=3480us max=9439us
HOST SEARCH الله: 24409us, 100 results
HOST SEARCH الرحمن: 12608us, 48 results
HOST SEARCH xyz-no-match: 4179us, 0 results
00:02 +1: All tests passed!

```

## Documentation tool failure

```text
Linking elements...
Precaching local docs for 1770171 elements...

dartdoc 9.0.6 (/home/moath/.local/share/mise/installs/flutter/3.47.6/bin/cache/dart-sdk/bin/snapshots/dartdev_aot.dart.snapshot) failed: ParallelWaitError(4 errors): RangeError (end): Invalid value: Only valid value is 79: 80
#0      RangeError.checkValidRange (dart:core/errors.dart:392)
#1      _StringBase.substring (dart:core-patch/string_patch.dart:437)
#2      DocumentationComment._stripDocImports (package:dartdoc/src/model/documentation_comment.dart:931)
#3      DocumentationComment.processComment (package:dartdoc/src/model/documentation_comment.dart:103)
#4      DocumentationComment.precacheLocalDocs (package:dartdoc/src/model/documentation_comment.dart:1050)
#5      PackageGraph._precacheLocalDocs (package:dartdoc/src/model/package_graph.dart:174)
#6      PackageGraph.initializePackageGraph (package:dartdoc/src/model/package_graph.dart:120)
#7      PubPackageBuilder.buildPackageGraph (package:dartdoc/src/model/package_builder.dart:161)
<asynchronous suspension>
#8      Dartdoc.generateDocsBase (package:dartdoc/src/dartdoc.dart:193)
<asynchronous suspension>
#9      Dartdoc.generateDocs (package:dartdoc/src/dartdoc.dart:237)
<asynchronous suspension>
#10     Dartdoc.executeGuarded.<anonymous closure> (package:dartdoc/src/dartdoc.dart:269)
<asynchronous suspension>

```

