import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';

import 'meta_glasses.dart';

/// Configures the SDK when it mounts and rebuilds with every status change.
///
/// ```dart
/// MetaGlassesBuilder(
///   builder: (context, status, error) => Text(status?.detail ?? 'Configurando…'),
/// )
/// ```
class MetaGlassesBuilder extends StatefulWidget {
  const MetaGlassesBuilder({super.key, required this.builder, this.glasses});

  /// [status] is null until configure() completes; [error] is set if it failed
  /// (e.g. Bluetooth denied on Android).
  final Widget Function(
    BuildContext context,
    GlassesStatus? status,
    MetaGlassesException? error,
  )
  builder;

  /// Defaults to [MetaGlasses.instance].
  final MetaGlasses? glasses;

  @override
  State<MetaGlassesBuilder> createState() => _MetaGlassesBuilderState();
}

class _MetaGlassesBuilderState extends State<MetaGlassesBuilder> {
  GlassesStatus? _status;
  MetaGlassesException? _error;
  StreamSubscription<GlassesStatus>? _subscription;

  MetaGlasses get _glasses => widget.glasses ?? MetaGlasses.instance;

  @override
  void initState() {
    super.initState();
    _subscription = _glasses.statusChanges.listen((s) {
      if (mounted) setState(() => _status = s);
    });
    _glasses.configure().then(
      (s) {
        if (mounted) setState(() => _status = s);
      },
      onError: (Object e) {
        if (mounted) setState(() => _error = MetaGlassesException.from(e));
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _status, _error);
}
