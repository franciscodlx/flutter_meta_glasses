import 'dart:async';
import 'dart:io' show File;

import 'package:material_ui/material_ui.dart';
import 'package:meta_glasses/meta_glasses.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Meta Glasses',
    theme: ThemeData(colorSchemeSeed: const Color(0xFF1D4ED8)),
    home: const GlassesScreen(),
  );
}

class _Log {
  _Log(this.text, {this.ok = true}) : at = TimeOfDay.now();
  final TimeOfDay at;
  final String text;
  final bool ok;
}

class GlassesScreen extends StatefulWidget {
  const GlassesScreen({super.key});

  @override
  State<GlassesScreen> createState() => _GlassesScreenState();
}

class _GlassesScreenState extends State<GlassesScreen> {
  final glasses = MetaGlasses.instance;
  final List<_Log> log = [];
  GlassesPhoto? photo;
  String? busy;
  GlassesFrame? frame;
  bool previewing = false;
  double liveFps = 0;
  final List<int> frameTimes = [];
  StreamSubscription<GlassesFrame>? frames;

  @override
  void initState() {
    super.initState();
    // Live preview: every frame replaces the previous one; the measured fps is
    // what really arrives.
    frames = glasses.frames.listen((f) {
      final now = DateTime.now().millisecondsSinceEpoch;
      frameTimes
        ..add(now)
        ..removeWhere((t) => now - t >= 2000);
      setState(() {
        frame = f;
        liveFps = frameTimes.length / 2;
      });
    });
  }

  @override
  void dispose() {
    frames?.cancel();
    super.dispose();
  }

  Future<String?> togglePreview() async {
    if (previewing) {
      await glasses.stopPreview();
      setState(() => previewing = false);
      return 'detenida';
    }
    await glasses.startPreview(fps: 8);
    setState(() => previewing = true);
    return '8 fps pedidos';
  }

  // stopCamera and disconnect end the preview natively too.
  Future<String?> closing(Future<void> Function() fn) async {
    await fn();
    setState(() => previewing = false);
    return null;
  }

  void write(String text, {bool ok = true}) =>
      setState(() => log.insert(0, _Log(text, ok: ok)));

  Future<void> act(String label, Future<String?> Function() fn) async {
    setState(() => busy = label);
    try {
      write('$label: ${await fn() ?? 'OK'}');
    } on MetaGlassesException catch (e) {
      write('$label → ERROR ${e.code.value}: ${e.message}', ok: false);
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<String?> takePhoto() async {
    final p = await glasses.capturePhoto(maxSide: 1024);
    setState(() => photo = p);
    return '${p.width}×${p.height}, ${p.bytes ~/ 1024} KB, ${p.latencyMs} ms (intento ${p.attempts})';
  }

  Future<String?> benchmark() async {
    final latencies = <int>[];
    for (var i = 0; i < 5; i++) {
      final p = await glasses.capturePhoto(maxSide: 512);
      latencies.add(p.latencyMs);
      setState(() => photo = p);
    }
    final sorted = [...latencies]..sort();
    final avg = latencies.reduce((a, b) => a + b) ~/ latencies.length;
    final p95 =
        sorted[((0.95 * sorted.length).ceil() - 1).clamp(0, sorted.length - 1)];
    return 'prom $avg ms · p95 $p95 ms · $latencies';
  }

  Future<String?> audio() async {
    final r = await glasses.getAudioRoute();
    if (r == null) return 'no disponible';
    return '${r.output} (${r.outputName.isEmpty ? '—' : r.outputName}) · bluetooth: ${r.bluetooth}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F5F7),
    body: SafeArea(
      child: MetaGlassesBuilder(
        builder: (context, status, error) {
          final disabled = busy != null || !glasses.isSupported;
          VoidCallback? on(String label, Future<String?> Function() fn) =>
              disabled ? null : () => act(label, fn);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'meta_glasses',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              if (error != null)
                Text(
                  '${error.code.value}: ${error.message}',
                  style: const TextStyle(color: Color(0xFFB42318)),
                ),
              const SizedBox(height: 12),
              StatusCard(status: status),
              if (busy != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    children: [
                      const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 8),
                      Text('$busy…'),
                    ],
                  ),
                ),
              section('1 · Autorizar', [
                button(
                  'Conectar con Meta AI',
                  on(
                    'Registro',
                    () async => glasses.register().then((_) => null),
                  ),
                ),
                button(
                  'Permiso de cámara',
                  on(
                    'Permiso',
                    () async => await glasses.requestCameraPermission()
                        ? 'granted'
                        : 'denied',
                  ),
                ),
              ]),
              section('2 · Usar', [
                button(
                  'Tomar foto',
                  on('Tomar foto', takePhoto),
                  primary: true,
                ),
                button('Medir 5 fotos', on('5 fotos', benchmark)),
                button('Ruta de audio', on('Ruta de audio', audio)),
                button(
                  previewing ? 'Detener vista en vivo' : 'Vista en vivo',
                  on('Vista en vivo', togglePreview),
                ),
                if (previewing && frame != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    // gaplessPlayback keeps the previous frame until the next decodes.
                    child: Image.file(File(frame!.path), gaplessPlayback: true),
                  ),
                  Text(
                    '${frame!.width}×${frame!.height} · ${frame!.bytes ~/ 1024} KB · ${liveFps.toStringAsFixed(1)} fps · #${frame!.seq}',
                  ),
                ],
              ]),
              section('3 · Cerrar', [
                button(
                  'Cerrar cámara',
                  on('Cerrar cámara', () => closing(glasses.stopCamera)),
                ),
                button(
                  'Desconectar',
                  on('Desconectar', () => closing(glasses.disconnect)),
                ),
                button(
                  'Quitar autorización',
                  on(
                    'Quitar autorización',
                    () async => glasses.unregister().then((_) => null),
                  ),
                ),
              ]),
              section('Sin lentes (solo debug)', [
                status?.mock == true
                    ? button(
                        'Apagar lentes simulados',
                        on(
                          'Lentes simulados',
                          () async => glasses.disableMock().then((_) => null),
                        ),
                      )
                    : button(
                        'Usar lentes simulados',
                        on(
                          'Lentes simulados',
                          () async => glasses.enableMock().then((_) => null),
                        ),
                      ),
              ]),
              if (photo != null) PhotoCard(photo: photo!),
              section('Registro', [
                for (final l in log)
                  Text(
                    '${l.at.format(context)}  ${l.text}',
                    style: TextStyle(
                      fontFamily: 'Menlo',
                      fontSize: 12,
                      color: l.ok
                          ? const Color(0xFF111111)
                          : const Color(0xFFB42318),
                    ),
                  ),
              ]),
            ],
          );
        },
      ),
    ),
  );

  Widget section(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF666666),
          ),
        ),
        ...children,
      ],
    ),
  );

  Widget button(
    String label,
    VoidCallback? onPressed, {
    bool primary = false,
  }) => primary
      ? FilledButton(onPressed: onPressed, child: Text(label))
      : OutlinedButton(onPressed: onPressed, child: Text(label));
}

class StatusCard extends StatelessWidget {
  const StatusCard({super.key, required this.status});

  final GlassesStatus? status;

  @override
  Widget build(BuildContext context) {
    final s = status;
    if (s == null) return const Center(child: CircularProgressIndicator());
    final rows = <(String, String)>[
      ('Registro', s.registration.name),
      (
        'Lentes',
        '${s.devices} vinculados · ${s.activeDevice ? 'listos' : 'no listos'}',
      ),
      ('Permiso cámara', s.cameraPermission.name),
      ('Sesión', s.session.name),
      ('Cámara', s.camera.name),
      ('Actualización', s.updateRequired.name),
    ];
    return Card(
      color: Colors.white,
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: s.ready
                    ? const Color(0xFFD1FADF)
                    : const Color(0xFFFEF0C7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '${s.ready ? 'LISTO' : 'FALTA ALGO'}${s.mock ? ' · SIMULADOS' : ''}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: s.ready
                      ? const Color(0xFF05603A)
                      : const Color(0xFF93370D),
                ),
              ),
            ),
            for (final (k, v) in rows)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(k, style: const TextStyle(color: Color(0xFF555555))),
                  Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            Text(s.detail),
          ],
        ),
      ),
    );
  }
}

class PhotoCard extends StatelessWidget {
  const PhotoCard({super.key, required this.photo});

  final GlassesPhoto photo;

  @override
  Widget build(BuildContext context) => Card(
    color: Colors.white,
    elevation: 0,
    margin: const EdgeInsets.only(top: 16),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        spacing: 6,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            // A new file per photo, so the image cache never shows a stale one.
            child: Image.file(File(photo.path), key: ValueKey(photo.uri)),
          ),
          Text(
            '${photo.width}×${photo.height} (original ${photo.originalWidth}×${photo.originalHeight}) · ${photo.latencyMs} ms',
          ),
        ],
      ),
    ),
  );
}
