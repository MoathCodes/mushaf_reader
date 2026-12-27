/// Fails when the version number is not the same everywhere.
///
/// Run with `dart run tool/check_versions.dart` from the package root. CI runs
/// it too. `pubspec.yaml` is the one that counts.
library;

import 'dart:io';

void main() {
  String find(String file, String pattern) =>
      RegExp(
        pattern,
        multiLine: true,
      ).firstMatch(File(file).readAsStringSync())?[1] ??
      'none';

  final version = find('pubspec.yaml', r'^version: (\S+)$');
  final found = {
    'CHANGELOG.md, newest entry': find('CHANGELOG.md', r'^## (\S+)$'),
    'MIGRATION.md, title': find('MIGRATION.md', r'^# Moving to (\S+)$'),
    'README.md': find('README.md', r'\[Moving to (\S+)\]'),
    'README.ar.md': find('README.ar.md', r'\[الانتقال إلى (\S+)\]'),
    'example/pubspec.yaml': find('example/pubspec.yaml', r'^version: (\S+)$'),
    'example/pubspec.lock': find(
      'example/pubspec.lock',
      r'^  mushaf_reader:\n(?:    .*\n)*?    version: "(\S+)"$',
    ),
  };
  final wrong = found.entries.where((entry) => entry.value != version);
  for (final entry in wrong) {
    stderr.writeln(
      '${entry.key} says ${entry.value}, pubspec.yaml says $version',
    );
  }
  if (wrong.isNotEmpty) exit(1);
  stdout.writeln('Version $version everywhere.');
}
