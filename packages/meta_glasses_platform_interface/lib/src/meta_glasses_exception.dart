import 'package:flutter/services.dart';

/// Same codes as the React Native library (rn-meta-glasses).
enum MetaGlassesErrorCode {
  /// No native implementation on this platform.
  notSupported('NOT_SUPPORTED'),

  /// The SDK could not be set up (iOS: MWDAT block missing in Info.plist).
  notConfigured('NOT_CONFIGURED'),

  /// Android: the person denied Nearby devices (BLUETOOTH_CONNECT).
  bluetoothDenied('BLUETOOTH_DENIED'),

  /// The app is not authorized in Meta AI yet: call register().
  notRegistered('NOT_REGISTERED'),
  registrationFailed('REGISTRATION_FAILED'),

  /// Camera permission for the glasses denied in Meta AI.
  permissionDenied('PERMISSION_DENIED'),

  /// No glasses connected, powered on and unfolded.
  noDevice('NO_DEVICE'),

  /// Firmware, glasses app or SDK update required (see status.updateRequired).
  updateRequired('UPDATE_REQUIRED'),
  sessionFailed('SESSION_FAILED'),
  cameraFailed('CAMERA_FAILED'),
  captureFailed('CAPTURE_FAILED'),

  /// Another capture is in flight.
  busy('BUSY'),
  timeout('TIMEOUT'),

  /// The glasses refused because they are too hot or low on battery.
  deviceHealth('DEVICE_HEALTH'),

  /// Android: there is no foreground Activity to start the flow from.
  noActivity('NO_ACTIVITY'),

  /// enableMock() in a release build.
  mockUnavailable('MOCK_UNAVAILABLE'),
  unknown('UNKNOWN');

  const MetaGlassesErrorCode(this.value);

  /// The wire value, shared with the native side and the other platforms.
  final String value;

  static MetaGlassesErrorCode parse(String? value) => values.firstWhere(
    (c) => c.value == value,
    orElse: () => MetaGlassesErrorCode.unknown,
  );
}

class MetaGlassesException implements Exception {
  const MetaGlassesException(this.code, this.message);

  /// Converts a PlatformException from the native side; keeps any other error's text.
  factory MetaGlassesException.from(Object error) {
    if (error is MetaGlassesException) return error;
    if (error is PlatformException) {
      return MetaGlassesException(
        MetaGlassesErrorCode.parse(error.code),
        error.message ?? error.code,
      );
    }
    return MetaGlassesException(MetaGlassesErrorCode.unknown, error.toString());
  }

  final MetaGlassesErrorCode code;
  final String message;

  /// Failures a new attempt can fix: the glasses dropped the photo or answered late.
  bool get retryable =>
      code == MetaGlassesErrorCode.captureFailed ||
      code == MetaGlassesErrorCode.timeout;

  @override
  String toString() => 'MetaGlassesException(${code.value}): $message';
}
