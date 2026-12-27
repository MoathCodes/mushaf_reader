import 'package:example/contents.dart';
import 'package:example/pieces.dart';
import 'package:example/search.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mushaf_reader/mushaf_reader.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Optional: with the data loaded, the first frame already shows a page.
  await MushafReaderLibrary.ensureInitialized();
  runApp(const ExampleApp());
}

class ExampleApp extends StatefulWidget {
  const ExampleApp({super.key});

  @override
  State<ExampleApp> createState() => _ExampleAppState();
}

class _ExampleAppState extends State<ExampleApp> {
  bool _dark = false;
  bool _arabic = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'mushaf_reader',
    debugShowCheckedModeBanner: false,
    // The reader speaks Arabic to a screen reader when the app is Arabic.
    locale: Locale(_arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      colorSchemeSeed: const Color(0xFF2D6A4F),
      brightness: _dark ? Brightness.dark : Brightness.light,
    ),
    home: ReaderScreen(
      onToggleTheme: () => setState(() => _dark = !_dark),
      onToggleLanguage: () => setState(() => _arabic = !_arabic),
    ),
  );
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    required this.onToggleTheme,
    required this.onToggleLanguage,
    super.key,
  });

  final VoidCallback onToggleTheme;
  final VoidCallback onToggleLanguage;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _controller = MushafReaderController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final result = await showSearch(
      context: context,
      delegate: QuranSearchDelegate(_controller),
    );
    if (result == null) return;
    switch (result.kind) {
      case QuranSearchKind.ayah:
        await _controller.jumpToAyah(result.ayah!.ayahId, select: true);
      case QuranSearchKind.surah:
        await _controller.jumpToSurah(result.number);
      case QuranSearchKind.juz:
        await _controller.jumpToJuz(result.number);
      case QuranSearchKind.hizb:
        await _controller.jumpToHizb(result.number);
      case QuranSearchKind.page:
        _controller.jumpToPage(result.number);
    }
  }

  void _showAyah(Ayah ayah) => showModalBottomSheet<void>(
    context: context,
    builder: (context) => Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        '${ayah.readableText}\n${ayah.position}',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CallbackShortcuts(
      // A Mushaf turns from right to left.
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _controller.nextPage(animate: true),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _controller.previousPage(animate: true),
        const SingleActivator(LogicalKeyboardKey.arrowDown):
            _controller.selectNextAyah,
        const SingleActivator(LogicalKeyboardKey.arrowUp):
            _controller.selectPreviousAyah,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          drawer: ContentsDrawer(controller: _controller),
          appBar: AppBar(
            title: ListenableBuilder(
              listenable: _controller.page,
              builder: (context, _) => Text(
                _controller.currentPageInfo?.surahNames.join(' · ') ?? '',
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Search',
                icon: const Icon(Icons.search),
                onPressed: _search,
              ),
              PopupMenuButton<VoidCallback>(
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: widget.onToggleTheme,
                    child: const Text('Light or dark'),
                  ),
                  PopupMenuItem(
                    value: widget.onToggleLanguage,
                    child: const Text('English / العربية'),
                  ),
                  PopupMenuItem(
                    value: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) => const PiecesScreen(),
                      ),
                    ),
                    child: const Text('Single widgets'),
                  ),
                ],
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) => MushafReader(
              controller: _controller,
              // Facing pages where both fit, such as a tablet on its side.
              pagesPerViewport:
                  constraints.maxWidth > constraints.maxHeight * 1.2 ? 2 : 1,
              style: MushafStyle.modify(
                ayah: (style) => style.copyWith(color: colors.onSurface),
                activeAyah: (style) => style.copyWith(
                  color: colors.onPrimaryContainer,
                  backgroundColor: colors.primaryContainer,
                ),
                basmalah: (style) => style.copyWith(color: colors.onSurface),
                surahName: (style) => style.copyWith(color: colors.primary),
                juz: (style) => style.copyWith(color: colors.primary),
                pageNumber: (style) => style.copyWith(color: colors.primary),
              ),
              onAyahTap: (ayah) => _controller.selectAyah(
                ayah.ayahId == _controller.selectedAyahId ? null : ayah.ayahId,
              ),
              onAyahLongPress: _showAyah,
            ),
          ),
          bottomNavigationBar: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous page',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => _controller.previousPage(animate: true),
                ),
                IconButton(
                  tooltip: 'Next page',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => _controller.nextPage(animate: true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
