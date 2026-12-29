import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:mushaf_reader/src/core/fonts.dart';
import 'package:mushaf_reader/src/core/mushaf_constants.dart';
import 'package:mushaf_reader/src/data/models/mushaf_style.dart'
    show StyleModifier, SurahHeaderBuilder;
import 'package:mushaf_reader/src/data/models/surah.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/presentation/mushaf_ink.dart';
import 'package:mushaf_reader/src/presentation/quran_data_builder.dart';
import 'package:mushaf_reader/src/presentation/widgets/surah_name_widget.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// A decorative banner widget displaying a Surah name.
///
/// This widget renders an ornate precompiled SVG banner with the Surah name
/// centered on top, matching the traditional Mushaf surah header design.
///
/// ## Appearance
///
/// The banner features:
/// - An ornate precompiled SVG background (light or dark theme)
/// - The Surah name in QCF4_BSML (Basmalah) font
/// - Scalable width for different screen sizes
///
/// When [isDark] is null, the light or dark banner is chosen from
/// how light the app's text is.
///
/// ## Usage
///
/// ```dart
/// // Light or dark, following the app
/// SurahHeaderWidget(
///   surahData: surah,
///   width: 400,
/// )
///
/// // Dark theme banner
/// SurahHeaderWidget(
///   surahData: surah,
///   isDark: true,
///   width: 500,
/// )
/// ```
///
/// See also:
/// - [SurahNameWidget], used internally for the text
/// - [MushafFonts.basmalahFamily], the font used for Surah names
class SurahHeaderWidget extends StatelessWidget {
  /// The Surah data to display.
  ///
  /// If provided, the widget renders directly.
  /// If null, [_surahNumber] must be set to load data asynchronously.
  final Surah? _surahData;

  /// The Surah number to load asynchronously.
  ///
  /// Used when created via [SurahHeaderWidget.fromSurahNumber].
  final int? _surahNumber;

  /// Whether to use the dark theme banner variant.
  ///
  /// When `true`, uses the dark header SVG (or [customHeaderImageDark]).
  /// When `false`, uses the light header SVG (or [customHeaderImageLight]).
  /// When `null`, uses the dark banner where the app's text is light.
  final bool? isDark;

  /// The width of the SVG banner.
  ///
  /// Height scales proportionally. Defaults to 500.
  final double width;

  /// The font size for the Surah name.
  ///
  /// If not provided, defaults to 25.
  final double? fontSize;

  /// Optional custom text style for the Surah name.
  ///
  /// If provided, the [MushafFonts.basmalahFamily] font is applied
  /// automatically while preserving other style properties.
  final TextStyle? textStyle;

  /// A function to modify the resolved text style.
  ///
  /// Use this for easy customization.
  final StyleModifier? styleModifier;

  /// Callback invoked when the Surah header is tapped.
  ///
  /// Receives the Surah number (1-114).
  final void Function(int surahNumber)? onTap;

  /// Callback invoked when the Surah header is long-pressed.
  ///
  /// Receives the Surah number (1-114).
  final void Function(int surahNumber)? onLongPress;

  /// Optional custom light-theme header banner asset path.
  ///
  /// If provided, used instead of [MushafConstants.surahHeaderLightAsset].
  /// Supports `.svg.vec` (precompiled), `.svg` (runtime parse), or raster.
  final String? customHeaderImageLight;

  /// Optional custom dark-theme header banner asset path.
  ///
  /// If provided, used instead of [MushafConstants.surahHeaderDarkAsset].
  /// Supports `.svg.vec` (precompiled), `.svg` (runtime parse), or raster.
  final String? customHeaderImageDark;

  /// Optional custom header banner asset path for light theme.
  ///
  /// Deprecated: use [customHeaderImageLight].
  @Deprecated('Use customHeaderImageLight instead.')
  final String? customHeaderImage;

  /// Draws the header around the surah name, in place of the banner picture.
  ///
  /// Until the name has loaded, it gets an empty box for it.
  final SurahHeaderBuilder? builder;

  /// Optional repository for testing.
  final IQuranRepository? repository;

  const SurahHeaderWidget({
    super.key,
    required Surah this._surahData,
    this.fontSize,
    this.textStyle,
    this.styleModifier,
    this.isDark,
    this.width = 300,
    this.onTap,
    this.onLongPress,
    this.customHeaderImageLight,
    this.customHeaderImageDark,
    @Deprecated('Use customHeaderImageLight instead.') this.customHeaderImage,
    this.builder,
    this.repository,
  }) : _surahNumber = null;

  const SurahHeaderWidget.fromSurahNumber(
    int surahNumber, {
    super.key,
    this.fontSize,
    this.textStyle,
    this.styleModifier,
    this.isDark,
    this.width = 500,
    this.onTap,
    this.onLongPress,
    this.customHeaderImageLight,
    this.customHeaderImageDark,
    @Deprecated('Use customHeaderImageLight instead.') this.customHeaderImage,
    this.builder,
    this.repository,
  }) : _surahData = null,
       _surahNumber = surahNumber;

  @override
  Widget build(BuildContext context) {
    final useDark = isDark ?? MushafInk.appPaper(context) == Brightness.dark;
    if (_surahData != null) return _header(context, _surahData, useDark);
    return QuranDataBuilder<Surah>(
      request: _surahNumber!,
      repository: repository,
      peek: (repository) => repository.getSurahSync(_surahNumber),
      load: (repository) => repository.getSurah(_surahNumber),
      loading: _decorated(context, const SizedBox.shrink(), useDark),
      builder: (context, surah) => _header(context, surah, useDark),
    );
  }

  /// [name] with the decoration around it.
  Widget _decorated(BuildContext context, Widget name, bool dark) {
    if (builder case final builder?) return builder(context, width, name);
    final custom = dark
        ? customHeaderImageDark
        : customHeaderImageLight ?? customHeaderImage;
    final banner = _banner(
      context,
      custom ??
          (dark
              ? MushafConstants.surahHeaderDarkAsset
              : MushafConstants.surahHeaderLightAsset),
      package: custom == null ? packageName : null,
    );
    return Stack(alignment: Alignment.center, children: [banner, name]);
  }

  Widget _banner(BuildContext context, String asset, {String? package}) {
    final key = ValueKey('surah-header-$asset');
    final path = asset.toLowerCase();
    if (path.endsWith('.svg.vec') || path.endsWith('.svg')) {
      return SvgPicture(
        path.endsWith('.vec')
            ? AssetBytesLoader(asset, packageName: package)
            : SvgAssetLoader(asset, packageName: package),
        key: key,
        width: width,
        excludeFromSemantics: true,
      );
    }
    return Image.asset(
      asset,
      key: key,
      package: package,
      width: width,
      fit: BoxFit.contain,
      cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
          .round()
          .clamp(1, 4096),
      excludeFromSemantics: true,
    );
  }

  Widget _header(BuildContext context, Surah surah, bool dark) =>
      MergeSemantics(
        child: Semantics(
          header: true,
          child: GestureDetector(
            // A header drawn by the app can leave parts of itself unpainted.
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null ? null : () => onTap!(surah.number),
            onLongPress: onLongPress == null
                ? null
                : () => onLongPress!(surah.number),
            child: _decorated(
              context,
              MushafInk(
                paper: dark ? Brightness.dark : Brightness.light,
                child: SurahNameWidget(
                  surahData: surah,
                  fontSize: fontSize ?? 25,
                  textStyle: textStyle,
                  styleModifier: styleModifier,
                ),
              ),
              dark,
            ),
          ),
        ),
      );
}
