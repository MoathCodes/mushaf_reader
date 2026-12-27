import 'package:flutter/material.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// One box for `2:255`, `البقرة ٢٥٥`, `juz 5`, `kahf` or any words.
class QuranSearchDelegate extends SearchDelegate<QuranSearchResult?> {
  QuranSearchDelegate(this.controller)
    : super(searchFieldLabel: '2:255, kahf, juz 5, الرحمن');

  final MushafReaderController controller;

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Clear',
      icon: const Icon(Icons.clear),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) => FutureBuilder(
    future: controller.search(query),
    builder: (context, snapshot) {
      final results = snapshot.data ?? const [];
      return ListView.builder(
        itemCount: results.length,
        itemBuilder: (context, index) {
          final result = results[index];
          final surah = result.surah;
          return ListTile(
            title: Text(switch (result.kind) {
              QuranSearchKind.ayah => result.ayah!.readableText,
              QuranSearchKind.surah => surah!.displayName,
              final kind => '${kind.name} ${result.number}',
            }),
            subtitle: surah == null
                ? null
                : Text(
                    '${surah.nameEnglish} ${result.ayah?.numberInSurah ?? ''}',
                  ),
            onTap: () => close(context, result),
          );
        },
      );
    },
  );
}
