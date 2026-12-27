import 'package:flutter/widgets.dart';
import 'package:mushaf_reader/src/data/repository/bundled_quran_repository.dart';
import 'package:mushaf_reader/src/data/repository/i_quran_repo.dart';
import 'package:mushaf_reader/src/presentation/mushaf_error_view.dart';

/// Gets a value from the repository and rebuilds when it arrives.
///
/// Every widget that reads Quran data goes through here, so they all load
/// again when [repository] or [request] changes, ignore late answers to an
/// older request, and show errors the same way.
class QuranDataBuilder<T extends Object> extends StatefulWidget {
  /// Creates a builder.
  const QuranDataBuilder({
    required this.request,
    required this.load,
    required this.builder,
    this.peek,
    this.repository,
    this.loading = const SizedBox.shrink(),
    this.errorBuilder,
    super.key,
  });

  /// Identifies what is asked for. Compared with `==`.
  final Object request;

  /// Returns the value if it is there without waiting.
  final T? Function(IQuranRepository repository)? peek;

  /// Loads the value. `null` counts as missing data.
  final Future<T?> Function(IQuranRepository repository) load;

  /// Builds the loaded value.
  final Widget Function(BuildContext context, T value) builder;

  /// Where to read. The package's own data by default.
  final IQuranRepository? repository;

  /// Shown until the value arrives.
  final Widget loading;

  /// Shown after a failure. Without it nothing is shown.
  ///
  /// The error goes to [FlutterError.reportError] unless the host passed a
  /// builder of its own, which receives it.
  final MushafErrorBuilder? errorBuilder;

  @override
  State<QuranDataBuilder<T>> createState() => _QuranDataBuilderState<T>();
}

/// Tells the developer about a failure that no code of theirs has seen.
void reportLoadError(
  MushafErrorBuilder? errorBuilder,
  Object error,
  StackTrace stack,
  Object request,
) {
  if (errorBuilder != null && errorBuilder != MushafErrorView.builder) return;
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'mushaf_reader',
      context: ErrorDescription('while loading $request'),
    ),
  );
}

class _QuranDataBuilderState<T extends Object>
    extends State<QuranDataBuilder<T>> {
  T? _value;
  Object? _error;
  int _generation = 0;

  IQuranRepository get _repository =>
      widget.repository ?? BundledQuranRepository.shared;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(QuranDataBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.request != oldWidget.request ||
        widget.repository != oldWidget.repository) {
      _start();
    }
  }

  void _start() {
    final generation = ++_generation;
    _error = null;
    try {
      _value = widget.peek?.call(_repository);
    } on Object {
      _value = null; // [load] meets the same problem, and reports it.
    }
    if (_value == null) _load(generation);
  }

  Future<void> _load(int generation) async {
    T? value;
    Object? error;
    try {
      value = await widget.load(_repository);
      if (value == null) error = StateError('No data for ${widget.request}');
    } on Object catch (caught, stack) {
      error = caught;
      reportLoadError(widget.errorBuilder, caught, stack, widget.request);
    }
    if (!mounted || generation != _generation) return;
    setState(() {
      _value = value;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_value case final value?) return widget.builder(context, value);
    if (_error case final error?) {
      return widget.errorBuilder?.call(
            context,
            error,
            () => setState(_start),
          ) ??
          const SizedBox.shrink();
    }
    return widget.loading;
  }
}
