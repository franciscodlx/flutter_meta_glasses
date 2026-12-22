import 'package:flutter/foundation.dart';

/// unavailable · available · registering · registered · unregistering
enum RegistrationState {
  unavailable,
  available,
  registering,
  registered,
  unregistering,
}

/// idle · starting · started · paused · stopping · stopped
enum SessionState { idle, starting, started, paused, stopping, stopped }

/// stopped · waitingForDevice · starting · streaming · paused · stopping
enum CameraState {
  stopped,
  waitingForDevice,
  starting,
  streaming,
  paused,
  stopping,
}

enum PermissionState { granted, denied, unknown }

/// Pending update that blocks the glasses.
enum UpdateRequired { none, firmware, glassesApp, sdk }

/// Stream quality: low 360×640 · medium 504×896 · high 720×1280.
enum VideoQuality { low, medium, high }

T _pick<T extends Enum>(List<T> values, String name, T fallback) {
  for (final value in values) {
    if (value.name == name) return value;
  }
  return fallback;
}

/// Everything the app needs to know before using the glasses.
@immutable
class GlassesStatus {
  const GlassesStatus({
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

  /// Narrows the native strings; unknown values fall back to the safe one.
  factory GlassesStatus.fromNative({
    required bool configured,
    required String registration,
    required int devices,
    required bool activeDevice,
    required String session,
    required String camera,
    required String cameraPermission,
    required String updateRequired,
    required String detail,
    required bool mock,
  }) => GlassesStatus(
    configured: configured,
    registration: _pick(
      RegistrationState.values,
      registration,
      RegistrationState.unavailable,
    ),
    devices: devices,
    activeDevice: activeDevice,
    session: _pick(SessionState.values, session, SessionState.idle),
    camera: _pick(CameraState.values, camera, CameraState.stopped),
    cameraPermission: _pick(
      PermissionState.values,
      cameraPermission,
      PermissionState.unknown,
    ),
    updateRequired: _pick(
      UpdateRequired.values,
      updateRequired,
      UpdateRequired.none,
    ),
    detail: detail,
    mock: mock,
  );

  /// Status for platforms without the native implementation.
  static const unsupported = GlassesStatus(
    configured: false,
    registration: RegistrationState.unavailable,
    devices: 0,
    activeDevice: false,
    session: SessionState.idle,
    camera: CameraState.stopped,
    cameraPermission: PermissionState.unknown,
    updateRequired: UpdateRequired.none,
    detail:
        'Esta plataforma no tiene la integración nativa con los lentes Meta.',
    mock: false,
  );

  /// The SDK is set up (iOS: MWDAT block in Info.plist; Android: initialized).
  final bool configured;
  final RegistrationState registration;

  /// Glasses Meta AI knows about.
  final int devices;

  /// A pair is connected, powered on, unfolded and selectable for a session.
  final bool activeDevice;
  final SessionState session;
  final CameraState camera;
  final PermissionState cameraPermission;
  final UpdateRequired updateRequired;

  /// What is missing, in a sentence the person can act on (Spanish).
  final String detail;

  /// Simulated glasses from MockDeviceKit (debug builds only).
  final bool mock;

  /// Registered, camera granted, glasses ready and no update pending.
  bool get ready =>
      configured &&
      registration == RegistrationState.registered &&
      cameraPermission == PermissionState.granted &&
      activeDevice &&
      updateRequired == UpdateRequired.none;

  @override
  bool operator ==(Object other) =>
      other is GlassesStatus &&
      other.configured == configured &&
      other.registration == registration &&
      other.devices == devices &&
      other.activeDevice == activeDevice &&
      other.session == session &&
      other.camera == camera &&
      other.cameraPermission == cameraPermission &&
      other.updateRequired == updateRequired &&
      other.detail == detail &&
      other.mock == mock;

  @override
  int get hashCode => Object.hash(
    configured,
    registration,
    devices,
    activeDevice,
    session,
    camera,
    cameraPermission,
    updateRequired,
    detail,
    mock,
  );

  @override
  String toString() =>
      'GlassesStatus(${registration.name}, devices: $devices, active: $activeDevice, '
      'session: ${session.name}, camera: ${camera.name}, permission: ${cameraPermission.name}, '
      'update: ${updateRequired.name}, mock: $mock)';
}

/// A JPEG of what the person sees.
@immutable
class GlassesPhoto {
  const GlassesPhoto({
    required this.uri,
    required this.width,
    required this.height,
    required this.bytes,
    required this.originalWidth,
    required this.originalHeight,
    required this.latencyMs,
    required this.timestamp,
    this.base64,
    this.attempts = 1,
  });

  /// file:// JPEG in the app's temporary directory.
  final String uri;

  /// Path of [uri], ready for `File(photo.path)`.
  String get path => Uri.parse(uri).toFilePath();

  /// Only when `includeBase64` was requested.
  final String? base64;
  final int width;
  final int height;
  final int bytes;
  final int originalWidth;
  final int originalHeight;

  /// capturePhoto call → photo received, measured natively (includes opening the camera).
  final int latencyMs;

  /// Epoch milliseconds when the photo arrived.
  final int timestamp;

  /// Captures it took (1 = first try).
  final int attempts;

  GlassesPhoto copyWith({
    String? base64,
    bool clearBase64 = false,
    int? attempts,
  }) => GlassesPhoto(
    uri: uri,
    width: width,
    height: height,
    bytes: bytes,
    originalWidth: originalWidth,
    originalHeight: originalHeight,
    latencyMs: latencyMs,
    timestamp: timestamp,
    base64: clearBase64 ? null : (base64 ?? this.base64),
    attempts: attempts ?? this.attempts,
  );
}

/// One frame of the live preview: a small JPEG of what the person sees.
@immutable
class GlassesFrame {
  const GlassesFrame({
    required this.uri,
    required this.width,
    required this.height,
    required this.bytes,
    required this.seq,
    required this.timestamp,
    this.base64,
  });

  /// file:// JPEG in the app's temporary directory; the last 30 frames are kept.
  final String uri;

  /// Path of [uri], ready for `File(frame.path)`.
  String get path => Uri.parse(uri).toFilePath();

  /// Only when `includeBase64` was requested.
  final String? base64;
  final int width;
  final int height;
  final int bytes;

  /// Increases with every frame sent (frames are dropped, never queued).
  final int seq;

  /// Epoch milliseconds when the frame was encoded.
  final int timestamp;
}

/// Where the phone's audio goes. With the glasses as headset: Bluetooth + their name.
@immutable
class AudioRoute {
  const AudioRoute({
    required this.output,
    required this.outputName,
    required this.input,
    required this.inputName,
    required this.bluetooth,
  });

  /// BluetoothHFP / BluetoothA2DPOutput / Speaker… (iOS) · bluetooth_sco / speaker… (Android).
  final String output;
  final String outputName;
  final String input;
  final String inputName;
  final bool bluetooth;
}
