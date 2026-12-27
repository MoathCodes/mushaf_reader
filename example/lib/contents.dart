import 'package:flutter/material.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

/// The lists of surahs, juzs and hizbs.
class ContentsDrawer extends StatelessWidget {
  const ContentsDrawer({required this.controller, super.key});

  final MushafReaderController controller;

  @override
  Widget build(BuildContext context) {
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    // The lists are there without waiting once the reader is ready.
    final repository = controller.repository;
    Widget list(Iterable<(String title, int? page)> items) => ListView(
      children: [
        for (final (title, page) in items)
          ListTile(
            title: Text(title),
            trailing: Text('$page'),
            onTap: () {
              controller.jumpToPage(page!);
              Navigator.pop(context);
            },
          ),
      ],
    );

    return Drawer(
      child: DefaultTabController(
        length: 3,
        child: SafeArea(
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Surah'),
                  Tab(text: 'Juz'),
                  Tab(text: 'Hizb'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    list([
                      for (final surah in repository.getSurahsSync())
                        (
                          '${surah.number}. '
                              '${surah.localizedName(arabic: arabic)}',
                          surah.startPage,
                        ),
                    ]),
                    list([
                      for (final juz in repository.getJuzsSync().values)
                        (
                          arabic ? juz.nameArabic : juz.nameEnglish,
                          juz.startPage,
                        ),
                    ]),
                    list([
                      for (final hizb in repository.getHizbsSync().values)
                        (
                          arabic ? hizb.nameArabic : hizb.nameEnglish,
                          hizb.startPage,
                        ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
