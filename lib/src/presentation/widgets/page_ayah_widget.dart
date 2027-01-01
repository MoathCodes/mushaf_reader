import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/data/models/ayah_fragment.dart';
import 'package:mushaf_reader/src/presentation/mushaf_labels.dart';
import 'package:mushaf_reader/src/presentation/widgets/ayah_semantics.dart';
import 'package:mushaf_reader/src/presentation/widgets/basmalah_widget.dart';

/// A widget that displays Ayah text with per-Ayah tap and highlight support.
///
/// This is the core text rendering widget used by [MushafPage]. It displays
/// a portion of the page's glyph text and handles:
///
/// - Splitting text into individual Ayah spans
/// - Tap gesture detection for each Ayah
/// - Highlight styling for the selected Ayah
///
/// ## Usage
///
/// This widget is typically used internally by [MushafPage], but can be
/// used directly for custom layouts:
///
/// ```dart
/// PageAyahWidget(
///   fullText: pageData.glyphText,
///   ayahs: surahBlock.ayahs,
///   style: MushafFonts.pageStyle('QCF4_001'),
///   enableHighlight: true,
///   activeStyle: highlightStyle,
///   selectedAyahId: controller.selectedAyahId,
///   onAyahSelection: (ayahId) {
///     print('Selected ayah: $ayahId');
///   },
/// )
/// ```
///
/// See also:
/// - [MushafPage], which uses this widget
/// - [AyahFragment], for text boundary information
/// - [MushafReaderController], for selection state management
class PageAyahWidget extends StatefulWidget {
  /// The complete glyph text from which Ayah fragments are extracted.
  ///
  /// This is typically [QuranPage.glyphText].
  final String fullText;

  /// The Ayah fragments to display from [fullText].
  ///
  /// Each fragment specifies the start/end indices and Ayah ID.
  final List<AyahFragment> ayahs;

  /// The default text style for Ayah text.
  ///
  /// This style is applied to all non-selected Ayahs.
  final TextStyle style;

  /// Whether to enable tap highlighting for Ayahs.
  ///
  /// When `true`, Ayahs can be tapped and highlighted.
  /// When `false`, the text is non-interactive.
  final bool enableHighlight;

  /// The text style for the currently selected Ayah.
  ///
  /// Should include a background color or other visual distinction.
  final TextStyle? activeStyle;

  /// Callback invoked when an Ayah is tapped.
  ///
  /// Receives the global Ayah ID (1-6236). Required when [enableHighlight]
  /// is `true`.
  final void Function(int ayahNumber)? onAyahSelection;

  /// Callback invoked when an Ayah is long pressed.
  ///
  /// Receives the global Ayah ID (1-6236).
  final void Function(int ayahNumber)? onAyahLongPress;

  /// The currently selected Ayah ID, or `null` if none is selected.
  final int? selectedAyahId;

  /// Whether to strip newline characters from each ayah fragment.
  ///
  /// Used for compact single-verse layouts (e.g. share images). Page layout
  /// should keep the default `false` to preserve mushaf line breaks.
  final bool removeNewLines;

  /// Creates a PageAyahWidget.
  const PageAyahWidget({
    super.key,
    required this.fullText,
    required this.ayahs,
    required this.style,
    this.enableHighlight = true,
    required this.activeStyle,
    this.onAyahSelection,
    this.onAyahLongPress,
    this.selectedAyahId,
    this.removeNewLines = false,
  });

  @override
  State<PageAyahWidget> createState() => _PageAyahWidgetState();
}

class _PageAyahWidgetState extends State<PageAyahWidget> {
  final Map<int, _AyahRecognizer> _recognizers = {};

  @override
  void dispose() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  void _tap(int ayahId) => widget.onAyahSelection?.call(ayahId);
  void _longPress(int ayahId) => widget.onAyahLongPress?.call(ayahId);

  @override
  Widget build(BuildContext context) {
    final canTap = widget.enableHighlight && widget.onAyahSelection != null;
    final canLongPress =
        widget.enableHighlight && widget.onAyahLongPress != null;
    final labels = MushafLabels.of(context);

    final shown = {for (final ayah in widget.ayahs) ayah.ayahId};
    _recognizers.removeWhere((ayahId, recognizer) {
      if (shown.contains(ayahId)) return false;
      recognizer.dispose();
      return true;
    });

    final spans = <TextSpan>[];
    final nodes = <AyahSemanticsNode>[];
    var offset = 0;
    for (final ayah in widget.ayahs) {
      final id = ayah.ayahId;
      final chosen = widget.selectedAyahId;
      final selected = chosen != null && ayah.covers(chosen);
      var text = widget.fullText.substring(ayah.start, ayah.end);
      if (widget.removeNewLines) text = text.replaceAll('\n', '');

      _AyahRecognizer? recognizer;
      if (canTap || canLongPress) {
        recognizer = _recognizers.putIfAbsent(id, _AyahRecognizer.new)
          ..tap.onTap = canTap ? () => _tap(id) : null
          ..longPress.onLongPress = canLongPress ? () => _longPress(id) : null;
      }
      spans.add(
        TextSpan(
          text: text,
          style: selected ? widget.activeStyle ?? widget.style : widget.style,
          recognizer: recognizer,
        ),
      );
      nodes.add(
        AyahSemanticsNode(
          start: offset,
          end: offset += text.length,
          label: ayah.numberInSurah == 0
              ? ayah.spokenText ?? BasmalahWidget.spokenText
              : labels.ayah(ayah.numberInSurah ?? id, ayah.spokenText),
          selected: canTap ? selected : null,
          onTap: canTap ? () => _tap(id) : null,
          onLongPress: canLongPress ? () => _longPress(id) : null,
        ),
      );
    }

    return RepaintBoundary(
      child: AyahSemantics(
        nodes: nodes,
        child: RichText(
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.center,
          locale: const Locale('ar'),
          text: TextSpan(children: spans),
        ),
      ),
    );
  }
}

/// Listens for a tap and a long press on the same verse.
///
/// A [TextSpan] takes one recognizer, so this hands each touch to two. They
/// compete the way they do in a [GestureDetector].
class _AyahRecognizer extends GestureRecognizer {
  final tap = TapGestureRecognizer();
  final longPress = LongPressGestureRecognizer();

  @override
  void addPointer(PointerDownEvent event) {
    tap.addPointer(event);
    longPress.addPointer(event);
  }

  @override
  void acceptGesture(int pointer) {}

  @override
  void rejectGesture(int pointer) {}

  @override
  String get debugDescription => 'ayah';

  @override
  void dispose() {
    tap.dispose();
    longPress.dispose();
    super.dispose();
  }
}
