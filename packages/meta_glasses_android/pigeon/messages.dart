import 'package:pigeon/pigeon.dart';

// The interface between Dart and the host platform; the same contract as the
// React Native TurboModule (rn-meta-glasses). After editing, run
//   dart run pigeon --input pigeon/messages.dart
@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'meta_glasses_android',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/dev/franciscodlx/meta_glasses_android/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'dev.franciscodlx.meta_glasses_android',
    ),
  ),
)
class StatusMessage {
  StatusMessage({
    required this.configured,
    required this.registration,
    required this.devices,
    required this.activeDevice,
    required this.session,
    required this.camera,
    required this.cameraPermission,
    required this.updateRequired,
    required this.detail,
    required this.mock,
  });

  bool configured;
  String registration;
  int devices;
  bool activeDevice;
  String session;
  String camera;
  String cameraPermission;
  String updateRequired;
  String detail;
  bool mock;
}

class PhotoMessage {
  PhotoMessage({
    required this.uri,
    required this.base64,
    required this.width,
    required this.height,
    required this.bytes,
    required this.originalWidth,
    required this.originalHeight,
    required this.latencyMs,
    required this.timestamp,
  });

  String uri;
  String base64;
  int width;
  int height;
  int bytes;
  int originalWidth;
  int originalHeight;
  int latencyMs;
  int timestamp;
}

class FrameMessage {
  FrameMessage({
    required this.uri,
    required this.base64,
    required this.width,
    required this.height,
    required this.bytes,
    required this.seq,
    required this.timestamp,
  });

  String uri;
  String base64;
  int width;
  int height;
  int bytes;
  int seq;
  int timestamp;
}

class AudioRouteMessage {
  AudioRouteMessage({
    required this.output,
    required this.outputName,
    required this.input,
    required this.inputName,
    required this.bluetooth,
  });

  String output;
  String outputName;
  String input;
  String inputName;
  bool bluetooth;
}

/// Calls from Dart into the native controller. Failures come back as
/// PlatformException with the same codes as the React Native library.
@HostApi()
abstract class MetaGlassesHostApi {
  @async
  StatusMessage configure();

  @async
  StatusMessage getStatus();

  @async
  void register();

  @async
  void unregister();

  /// granted · denied
  @async
  String requestCameraPermission();

  @async
  void connect(int timeoutMs);

  @async
  void startCamera(String quality, int frameRate, int timeoutMs);

  @async
  PhotoMessage capturePhoto(
    int maxSide,
    double jpegQuality,
    bool includeBase64,
    int timeoutMs,
  );

  @async
  void startPreview(
    double fps,
    int maxSide,
    double jpegQuality,
    bool includeBase64,
    int timeoutMs,
  );

  @async
  void stopPreview();

  @async
  void stopCamera();

  @async
  void disconnect();

  @async
  AudioRouteMessage getAudioRoute();

  @async
  void enableMock(String imageUri);

  @async
  void disableMock();
}

/// Status pushed from the native controller on every change.
@FlutterApi()
abstract class MetaGlassesFlutterApi {
  void onStatusChange(StatusMessage status);

  /// One frame of the live preview (startPreview).
  void onFrame(FrameMessage frame);
}
