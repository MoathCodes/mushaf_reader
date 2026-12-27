import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// What a screen reader is told about one verse.
class AyahSemanticsNode {
  /// Describes the characters from [start] to [end] of the paragraph.
  const AyahSemanticsNode({
    required this.start,
    required this.end,
    required this.label,
    this.selected,
    this.onTap,
    this.onLongPress,
  });

  /// First character.
  final int start;

  /// One past the last character.
  final int end;

  /// The words to speak.
  final String label;

  /// Whether the verse is highlighted. `null` when it cannot be.
  final bool? selected;

  /// The screen reader's double tap.
  final VoidCallback? onTap;

  /// The screen reader's double tap and hold.
  final VoidCallback? onLongPress;
}

/// Gives every verse of the paragraph below it a place of its own in the
/// screen reader's order.
///
/// Flutter's paragraph would speak the font codes, and it cannot offer both a
/// tap and a long press.
class AyahSemantics extends SingleChildRenderObjectWidget {
  /// Describes [child] with [nodes].
  const AyahSemantics({
    required this.nodes,
    required RichText super.child,
    super.key,
  });

  /// The verses, in reading order.
  final List<AyahSemanticsNode> nodes;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAyahSemantics(nodes);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) => (renderObject as _RenderAyahSemantics).nodes = nodes;
}

class _RenderAyahSemantics extends RenderProxyBox {
  _RenderAyahSemantics(this._nodes);

  List<AyahSemanticsNode> _nodes;
  set nodes(List<AyahSemanticsNode> value) {
    _nodes = value;
    markNeedsSemanticsUpdate();
  }

  /// Kept between updates, so the screen reader does not lose its place.
  List<SemanticsNode> _children = [];

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {}

  @override
  void assembleSemanticsNode(
    SemanticsNode node,
    SemanticsConfiguration config,
    Iterable<SemanticsNode> children,
  ) {
    final paragraph = child! as RenderParagraph;
    final nodes = <SemanticsNode>[];
    for (final (index, ayah) in _nodes.indexed) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: ayah.start, extentOffset: ayah.end),
      );
      if (boxes.isEmpty) continue;
      final rect = boxes
          .map((box) => box.toRect())
          .reduce((all, box) => all.expandToInclude(box));
      final configuration = SemanticsConfiguration()
        ..sortKey = OrdinalSortKey(index.toDouble())
        ..textDirection = TextDirection.rtl
        ..label = ayah.label;
      if (ayah.onTap case final onTap?) configuration.onTap = onTap;
      if (ayah.onLongPress case final onLongPress?) {
        configuration.onLongPress = onLongPress;
      }
      if (ayah.selected case final selected?) {
        configuration.isSelected = selected;
      }
      if (node.parentPaintClipRect case final clip?) {
        configuration.isHidden = !clip.overlaps(rect);
      }
      final reused = nodes.length < _children.length
          ? _children[nodes.length]
          : null;
      late final SemanticsNode verse;
      verse =
          reused ??
          SemanticsNode(
            showOnScreen: () =>
                showOnScreen(descendant: this, rect: verse.rect),
          );
      nodes.add(
        verse
          ..updateWith(config: configuration)
          ..rect = rect,
      );
    }
    _children = nodes;
    node.updateWith(config: config, childrenInInversePaintOrder: nodes);
  }

  @override
  void clearSemantics() {
    super.clearSemantics();
    _children = [];
  }
}
