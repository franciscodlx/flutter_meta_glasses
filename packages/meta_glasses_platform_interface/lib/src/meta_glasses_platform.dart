import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'meta_glasses_exception.dart';
import 'models.dart';

/// What each platform implements. Arguments are already validated by the
/// app-facing package; implementations throw PlatformException with the codes
/// of [MetaGlassesErrorCode].
abstract class MetaGlassesPlatform extends PlatformInterface {
  MetaGlassesPlatform() : super(token: _token);

  static final Object _token = Object();

  static MetaGlassesPlatform _instance = _UnsupportedMetaGlasses();

  /// The implementation in use. Platform packages set it in `registerWith`.
  static MetaGlassesPlatform get instance => _instance;

  static set instance(MetaGlassesPlatform instance) {
    PlatformInterface.verify(instance, _token);
    _instance = instance;
  }

  /// Whether this platform has a native implementation.
  bool get isSupported => true;

  /// Status pushed by the native side on every change.
  Stream<GlassesStatus> get statusChanges;

  /// Live preview frames pushed by the native side (see [startPreview]).
  Stream<GlassesFrame> get frames;

  Future<GlassesStatus> configure();
  Future<GlassesStatus> getStatus();
  Future<void> register();
  Future<void> unregister();

  /// true when granted.
  Future<bool> requestCameraPermission();
  Future<void> connect(int timeoutMs);
  Future<void> startCamera(VideoQuality quality, int frameRate, int timeoutMs);
  Future<GlassesPhoto> capturePhoto({
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  });
  Future<void> startPreview({
    required double fps,
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  });
  Future<void> stopPreview();
  Future<void> stopCamera();
  Future<void> disconnect();
  Future<AudioRoute> getAudioRoute();
  Future<void> enableMock(String imageUri);
  Future<void> disableMock();
}

class _UnsupportedMetaGlasses extends MetaGlassesPlatform {
  Never _fail() => throw const MetaGlassesException(
    MetaGlassesErrorCode.notSupported,
    'meta_glasses solo tiene implementación para iOS y Android.',
  );

  @override
  bool get isSupported => false;

  @override
  Stream<GlassesStatus> get statusChanges => const Stream.empty();

  @override
  Stream<GlassesFrame> get frames => const Stream.empty();

  @override
  Future<GlassesStatus> configure() async => GlassesStatus.unsupported;

  @override
  Future<GlassesStatus> getStatus() async => GlassesStatus.unsupported;

  @override
  Future<void> register() async => _fail();

  @override
  Future<void> unregister() async => _fail();

  @override
  Future<bool> requestCameraPermission() async => _fail();

  @override
  Future<void> connect(int timeoutMs) async => _fail();

  @override
  Future<void> startCamera(
    VideoQuality quality,
    int frameRate,
    int timeoutMs,
  ) async => _fail();

  @override
  Future<GlassesPhoto> capturePhoto({
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) async => _fail();

  @override
  Future<void> startPreview({
    required double fps,
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) async => _fail();

  @override
  Future<void> stopPreview() async => _fail();

  @override
  Future<void> stopCamera() async => _fail();

  @override
  Future<void> disconnect() async => _fail();

  @override
  Future<AudioRoute> getAudioRoute() async => _fail();

  @override
  Future<void> enableMock(String imageUri) async => _fail();

  @override
  Future<void> disableMock() async => _fail();
}
