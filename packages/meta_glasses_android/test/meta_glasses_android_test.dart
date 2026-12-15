import 'package:flutter_test/flutter_test.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';
import 'package:meta_glasses_android/meta_glasses_android.dart';
import 'package:meta_glasses_android/src/messages.g.dart';

class _FakeApi extends MetaGlassesHostApi {
  List<Object?>? captureArgs;
  String? cameraQuality;

  @override
  Future<PhotoMessage> capturePhoto(
    int maxSide,
    double jpegQuality,
    bool includeBase64,
    int timeoutMs,
  ) async {
    captureArgs = [maxSide, jpegQuality, includeBase64, timeoutMs];
    return PhotoMessage(
      uri: 'file:///tmp/p.jpg',
      base64: 'AAA',
      width: 768,
      height: 1024,
      bytes: 1000,
      originalWidth: 1080,
      originalHeight: 1440,
      latencyMs: 480,
      timestamp: 1,
    );
  }

  @override
  Future<void> startCamera(
    String quality,
    int frameRate,
    int timeoutMs,
  ) async => cameraQuality = quality;

  @override
  Future<String> requestCameraPermission() async => 'denied';
}

StatusMessage message() => StatusMessage(
  configured: true,
  registration: 'registered',
  devices: 1,
  activeDevice: true,
  session: 'started',
  camera: 'streaming',
  cameraPermission: 'granted',
  updateRequired: 'none',
  detail: 'listos',
  mock: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registers itself as the platform implementation', () {
    MetaGlassesAndroid.registerWith();
    expect(MetaGlassesPlatform.instance, isA<MetaGlassesAndroid>());
  });

  test('maps photos and drops base64 unless asked', () async {
    final api = _FakeApi();
    final platform = MetaGlassesAndroid(api: api);
    final photo = await platform.capturePhoto(
      maxSide: 512,
      jpegQuality: 0.5,
      includeBase64: false,
      timeoutMs: 9000,
    );
    expect(api.captureArgs, [512, 0.5, false, 9000]);
    expect(photo.base64, isNull);
    expect(photo.path, '/tmp/p.jpg');
    final withBase64 = await platform.capturePhoto(
      maxSide: 512,
      jpegQuality: 0.5,
      includeBase64: true,
      timeoutMs: 9000,
    );
    expect(withBase64.base64, 'AAA');
  });

  test('sends the stream quality by name and maps the permission', () async {
    final api = _FakeApi();
    final platform = MetaGlassesAndroid(api: api);
    await platform.startCamera(VideoQuality.high, 24, 1000);
    expect(api.cameraQuality, 'high');
    expect(await platform.requestCameraPermission(), isFalse);
  });

  test('forwards native status pushes to statusChanges', () async {
    final platform = MetaGlassesAndroid(api: _FakeApi());
    final next = platform.statusChanges.first;
    platform.onStatusChange(message());
    final status = await next;
    expect(status.camera, CameraState.streaming);
    expect(status.ready, isTrue);
    expect(status.mock, isTrue);
  });
}
