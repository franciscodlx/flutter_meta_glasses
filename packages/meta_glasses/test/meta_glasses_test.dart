import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart' show Directionality, Text, TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta_glasses/meta_glasses.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

GlassesStatus readyStatus({CameraState camera = CameraState.stopped}) =>
    GlassesStatus(
      configured: true,
      registration: RegistrationState.registered,
      devices: 1,
      activeDevice: true,
      session: SessionState.idle,
      camera: camera,
      cameraPermission: PermissionState.granted,
      updateRequired: UpdateRequired.none,
      detail: 'Lentes: listos.',
      mock: false,
    );

const photo = GlassesPhoto(
  uri: 'file:///tmp/p.jpg',
  width: 768,
  height: 1024,
  bytes: 1000,
  originalWidth: 1080,
  originalHeight: 1440,
  latencyMs: 480,
  timestamp: 1,
);

class FakePlatform extends MetaGlassesPlatform with MockPlatformInterfaceMixin {
  final status = StreamController<GlassesStatus>.broadcast();
  int configureCalls = 0;
  Future<GlassesStatus> Function() onConfigure = () async => readyStatus();
  final List<Future<GlassesPhoto> Function()> photos = [];
  Future<void> Function() onDisconnect = () async {};
  List<Object?>? lastCapture;
  String? mockImage;

  @override
  Stream<GlassesStatus> get statusChanges => status.stream;

  @override
  Future<GlassesStatus> configure() {
    configureCalls++;
    return onConfigure();
  }

  @override
  Future<GlassesStatus> getStatus() async => readyStatus();
  @override
  Future<void> register() async {}
  @override
  Future<void> unregister() async {}
  @override
  Future<bool> requestCameraPermission() async => true;
  @override
  Future<void> connect(int timeoutMs) async {}
  @override
  Future<void> startCamera(
    VideoQuality quality,
    int frameRate,
    int timeoutMs,
  ) async {}

  @override
  Future<GlassesPhoto> capturePhoto({
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) {
    lastCapture = [maxSide, jpegQuality, includeBase64, timeoutMs];
    return photos.isEmpty ? Future.value(photo) : photos.removeAt(0)();
  }

  final frameController = StreamController<GlassesFrame>.broadcast();
  List<Object?>? lastPreview;
  int stopPreviewCalls = 0;

  @override
  Stream<GlassesFrame> get frames => frameController.stream;

  @override
  Future<void> startPreview({
    required double fps,
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) async =>
      lastPreview = [fps, maxSide, jpegQuality, includeBase64, timeoutMs];

  @override
  Future<void> stopPreview() async => stopPreviewCalls++;

  @override
  Future<void> stopCamera() async {}
  @override
  Future<void> disconnect() => onDisconnect();
  @override
  Future<AudioRoute> getAudioRoute() async => const AudioRoute(
    output: 'BluetoothHFP',
    outputName: 'RB Meta',
    input: '',
    inputName: '',
    bluetooth: true,
  );
  @override
  Future<void> enableMock(String imageUri) async => mockImage = imageUri;
  @override
  Future<void> disableMock() async {}
}

PlatformException native(String code) =>
    PlatformException(code: code, message: code.toLowerCase());

void main() {
  late FakePlatform platform;
  late MetaGlasses glasses;

  setUp(() {
    platform = FakePlatform();
    glasses = MetaGlasses.withPlatform(platform);
  });

  group('configure', () {
    test('configures once', () async {
      await glasses.configure();
      await glasses.configure();
      expect(platform.configureCalls, 1);
    });

    test('lets the app try again after a failure (Bluetooth denied)', () async {
      platform.onConfigure = () async => throw native('BLUETOOTH_DENIED');
      await expectLater(
        glasses.configure(),
        throwsA(
          isA<MetaGlassesException>().having(
            (e) => e.code,
            'code',
            MetaGlassesErrorCode.bluetoothDenied,
          ),
        ),
      );
      platform.onConfigure = () async => readyStatus();
      expect((await glasses.configure()).ready, isTrue);
      expect(platform.configureCalls, 2);
    });
  });

  group('capturePhoto', () {
    test('passes the options and reports the attempts', () async {
      final result = await glasses.capturePhoto(
        maxSide: 512,
        jpegQuality: 0.5,
        timeout: const Duration(seconds: 5),
      );
      expect(platform.lastCapture, [512, 0.5, false, 5000]);
      expect(result.attempts, 1);
    });

    test('retries a dropped capture', () async {
      platform.photos.addAll([
        () async => throw native('CAPTURE_FAILED'),
        () async => photo,
      ]);
      expect((await glasses.capturePhoto()).attempts, 2);
    });

    test('gives up after 1 + retries attempts', () async {
      platform.photos.addAll([
        () async => throw native('TIMEOUT'),
        () async => throw native('TIMEOUT'),
      ]);
      await expectLater(
        glasses.capturePhoto(retries: 1),
        throwsA(
          isA<MetaGlassesException>().having(
            (e) => e.code,
            'code',
            MetaGlassesErrorCode.timeout,
          ),
        ),
      );
    });

    test('does not retry errors a new attempt cannot fix', () async {
      platform.photos.addAll([
        () async => throw native('PERMISSION_DENIED'),
        () async => photo,
      ]);
      await expectLater(
        glasses.capturePhoto(retries: 3),
        throwsA(
          isA<MetaGlassesException>().having(
            (e) => e.code,
            'code',
            MetaGlassesErrorCode.permissionDenied,
          ),
        ),
      );
      expect(platform.photos, hasLength(1));
    });

    test('rejects invalid options before reaching the glasses', () {
      expect(
        () => glasses.capturePhoto(maxSide: 10),
        throwsA(isA<MetaGlassesException>()),
      );
      expect(
        () => glasses.capturePhoto(jpegQuality: 0),
        throwsA(isA<MetaGlassesException>()),
      );
      expect(
        () => glasses.capturePhoto(retries: 9),
        throwsA(isA<MetaGlassesException>()),
      );
      expect(
        () => glasses.startCamera(frameRate: 60),
        throwsA(isA<MetaGlassesException>()),
      );
      expect(platform.lastCapture, isNull);
    });
  });

  group('deadlines', () {
    test(
      'a native call that never completes fails with TIMEOUT instead of hanging',
      () {
        fakeAsync((async) {
          platform.onDisconnect = () => Completer<void>().future;
          Object? error;
          glasses.disconnect().catchError((Object e) => error = e);
          async.elapse(const Duration(seconds: 16));
          expect(
            error,
            isA<MetaGlassesException>().having(
              (e) => e.code,
              'code',
              MetaGlassesErrorCode.timeout,
            ),
          );
        });
      },
    );

    test('a hung capture is retried, then fails with TIMEOUT', () {
      fakeAsync((async) {
        platform.photos.addAll([
          () => Completer<GlassesPhoto>().future,
          () => Completer<GlassesPhoto>().future,
        ]);
        Object? error;
        glasses.capturePhoto(timeout: const Duration(seconds: 1)).catchError((
          Object e,
        ) {
          error = e;
          return photo;
        });
        async.elapse(const Duration(seconds: 40));
        expect(
          error,
          isA<MetaGlassesException>().having(
            (e) => e.code,
            'code',
            MetaGlassesErrorCode.timeout,
          ),
        );
        expect(platform.photos, isEmpty);
      });
    });
  });

  test('passes the mock image or empty for the bundled one', () async {
    await glasses.enableMock();
    expect(platform.mockImage, '');
    await glasses.enableMock(imageUri: 'file:///x.jpg');
    expect(platform.mockImage, 'file:///x.jpg');
  });

  testWidgets('MetaGlassesBuilder configures and rebuilds on status changes', (
    tester,
  ) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MetaGlassesBuilder(
          glasses: glasses,
          builder: (context, status, error) =>
              Text(status?.camera.name ?? error?.code.value ?? 'cargando'),
        ),
      ),
    );
    expect(find.text('cargando'), findsOneWidget);
    await tester.pump();
    expect(find.text('stopped'), findsOneWidget);
    platform.status.add(readyStatus(camera: CameraState.streaming));
    await tester
        .pump(); // delivers the broadcast event (a microtask) → setState
    await tester.pump(); // rebuilds
    expect(find.text('streaming'), findsOneWidget);
  });

  group('live preview', () {
    test('starts with defaults, validates and stops', () async {
      await glasses.startPreview();
      expect(platform.lastPreview, [5.0, 480, 0.5, false, 20000]);
      await glasses.startPreview(fps: 10, maxSide: 320, includeBase64: true);
      expect(platform.lastPreview, [10.0, 320, 0.5, true, 20000]);
      expect(
        () => glasses.startPreview(fps: 30),
        throwsA(isA<MetaGlassesException>()),
      );
      await glasses.stopPreview();
      expect(platform.stopPreviewCalls, 1);
    });

    test('forwards frames from the platform', () async {
      final next = glasses.frames.first;
      platform.frameController.add(
        const GlassesFrame(
          uri: 'file:///tmp/meta-glasses-preview-1.jpg',
          width: 480,
          height: 360,
          bytes: 6000,
          seq: 1,
          timestamp: 1,
        ),
      );
      expect((await next).seq, 1);
    });
  });
}
