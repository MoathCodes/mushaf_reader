import 'package:flutter/material.dart';
import 'package:mushaf_reader/src/presentation/mushaf_labels.dart';

/// Builds what is shown when Quran data could not be loaded.
///
/// [retry] loads it again.
typedef MushafErrorBuilder =
    Widget Function(BuildContext context, Object error, VoidCallback retry);

/// The error shown when no [MushafErrorBuilder] is given: one line of text and
/// a button that tries again.
class MushafErrorView extends StatelessWidget {
  /// Creates the view.
  const MushafErrorView({required this.onRetry, super.key});

  /// Loads the data again.
  final VoidCallback onRetry;

  /// This view as a [MushafErrorBuilder].
  static Widget builder(
    BuildContext context,
    Object error,
    VoidCallback retry,
  ) => MushafErrorView(onRetry: retry);

  @override
  Widget build(BuildContext context) {
    final labels = MushafLabels.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(labels.loadFailed, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: Text(labels.retry)),
        ],
      ),
    );
  }
}
