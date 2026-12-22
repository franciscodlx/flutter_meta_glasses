import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';

/// Last-resort deadlines on top of the native timeouts: a call that never
/// completes would leave the app waiting forever (seen on an iPhone after
/// re-authorizing). register/permission wait for the person inside Meta AI.
@visibleForTesting
abstract final class Deadlines {
  static const configure = Duration(minutes: 2);
  static const metaAi = Duration(minutes: 3);
  static const quick = Duration(seconds: 15);
  static const overhead = Duration(seconds: 15);
}

const _frameRates = {2, 7, 15, 24, 30};

/// The Ray-Ban Meta glasses. Use [MetaGlasses.instance].
///
/// ```dart
/// await MetaGlasses.instance.configure();
/// await MetaGlasses.instance.register();               // opens Meta AI
/// await MetaGlasses.instance.requestCameraPermission();
/// final photo = await MetaGlasses.instance.capturePhoto();
/// ```
class MetaGlasses {
  MetaGlasses._(this._platform);

  /// For tests: wraps another platform implementation.
  @visibleForTesting
  factory MetaGlasses.withPlatform(MetaGlassesPlatform platform) =>
      MetaGlasses._(platform);

  static MetaGlasses? _instance;

  /// The glasses through the platform implementation in use.
  static MetaGlasses get instance =>
      _instance ??= MetaGlasses._(MetaGlassesPlatform.instance);

  final MetaGlassesPlatform _platform;
  Future<GlassesStatus>? _configured;

  /// Whether this platform has the native implementation (iOS and Android).
  bool get isSupported => _platform.isSupported;

  /// Every status change pushed by the native side.
  Stream<GlassesStatus> get statusChanges => _platform.statusChanges;

  /// Live preview frames: small JPEGs of what the person sees, while
  /// [startPreview] runs. Frames are dropped, never queued.
  Stream<GlassesFrame> get frames => _platform.frames;

  Future<T> _call<T>(
    String label,
    Duration deadline,
    Future<T> Function() fn,
  ) async {
    try {
      return await fn().timeout(
        deadline,
        onTimeout: () => throw MetaGlassesException(
          MetaGlassesErrorCode.timeout,
          '$label: los lentes no respondieron en ${deadline.inSeconds} s.',
        ),
      );
    } catch (e) {
      throw MetaGlassesException.from(e);
    }
  }

  /// Sets up the SDK once (Android asks for Bluetooth first) and returns the
  /// status. Safe to call more than once; after a failure (e.g. Bluetooth
  /// denied) the next call tries again.
  Future<GlassesStatus> configure() {
    if (!isSupported) return Future.value(GlassesStatus.unsupported);
    final pending = _configured;
    if (pending != null) return pending;
    final configuring = _call(
      'configure',
      Deadlines.configure,
      _platform.configure,
    );
    _configured = configuring;
    configuring.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_configured, configuring)) _configured = null;
      },
    );
    return configuring;
  }

  Future<GlassesStatus> getStatus() {
    if (!isSupported) return Future.value(GlassesStatus.unsupported);
    return _call('getStatus', Deadlines.quick, _platform.getStatus);
  }

  /// Opens Meta AI to authorize this app. Completes when Meta AI opens, not when it returns.
  Future<void> register() =>
      _call('register', Deadlines.metaAi, _platform.register);

  Future<void> unregister() =>
      _call('unregister', Deadlines.metaAi, _platform.unregister);

  /// true when the person grants the camera inside Meta AI.
  Future<bool> requestCameraPermission() => _call(
    'requestCameraPermission',
    Deadlines.metaAi,
    _platform.requestCameraPermission,
  );

  /// Starts the device session. [capturePhoto] does it for you; call it to warm up.
  Future<void> connect({Duration timeout = const Duration(seconds: 20)}) {
    _checkTimeout(timeout);
    return _call(
      'connect',
      timeout + Deadlines.overhead,
      () => _platform.connect(timeout.inMilliseconds),
    );
  }

  /// Opens the camera stream. [capturePhoto] does it for you; call it to warm up.
  Future<void> startCamera({
    VideoQuality quality = VideoQuality.medium,
    int frameRate = 15,
    Duration timeout = const Duration(seconds: 20),
  }) {
    _checkCamera(frameRate, timeout);
    // Native may need a session (timeout) and then the stream (timeout).
    return _call(
      'startCamera',
      timeout * 2 + Deadlines.overhead,
      () => _platform.startCamera(quality, frameRate, timeout.inMilliseconds),
    );
  }

  /// A JPEG of what the person sees. Opens session and camera if they are not
  /// open (they stay open until [stopCamera]/[disconnect]: opening costs a few
  /// seconds) and retries a dropped capture up to [retries] times.
  Future<GlassesPhoto> capturePhoto({
    int maxSide = 1024,
    double jpegQuality = 0.7,
    bool includeBase64 = false,
    int retries = 1,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (maxSide < 64) {
      _invalid(
        MetaGlassesErrorCode.captureFailed,
        'maxSide debe ser al menos 64 px.',
      );
    }
    if (!(jpegQuality > 0 && jpegQuality <= 1)) {
      _invalid(
        MetaGlassesErrorCode.captureFailed,
        'jpegQuality debe estar en (0, 1].',
      );
    }
    if (retries < 0 || retries > 5) {
      _invalid(MetaGlassesErrorCode.captureFailed, 'retries va de 0 a 5.');
    }
    _checkTimeout(timeout);
    for (var attempt = 1; ; attempt++) {
      try {
        // Per attempt: session + stream (2 × timeout) and the photo itself.
        final photo = await _call(
          'capturePhoto',
          timeout * 2 + Deadlines.overhead,
          () => _platform.capturePhoto(
            maxSide: maxSide,
            jpegQuality: jpegQuality,
            includeBase64: includeBase64,
            timeoutMs: timeout.inMilliseconds,
          ),
        );
        return photo.copyWith(attempts: attempt);
      } on MetaGlassesException catch (e) {
        if (attempt > retries || !e.retryable) rethrow;
      }
    }
  }

  /// Closes the camera (saves battery and heat on the glasses). The session stays.
  /// Live preview: opens session and camera if needed and sends [fps] small
  /// JPEG frames per second (1–15) to [frames] until [stopPreview],
  /// [stopCamera] or [disconnect]. It keeps going when the camera reopens, and
  /// photos can be taken while it runs.
  Future<void> startPreview({
    double fps = 5,
    int maxSide = 480,
    double jpegQuality = 0.5,
    bool includeBase64 = false,
    Duration timeout = const Duration(seconds: 20),
  }) {
    if (!(fps >= 1 && fps <= 15)) {
      _invalid(MetaGlassesErrorCode.cameraFailed, 'fps va de 1 a 15.');
    }
    if (maxSide < 64) {
      _invalid(
        MetaGlassesErrorCode.cameraFailed,
        'maxSide debe ser al menos 64 px.',
      );
    }
    if (!(jpegQuality > 0 && jpegQuality <= 1)) {
      _invalid(
        MetaGlassesErrorCode.cameraFailed,
        'jpegQuality va de 0 (sin incluir) a 1.',
      );
    }
    _checkTimeout(timeout);
    // Native may need a session (timeout) and then the stream (timeout).
    return _call(
      'startPreview',
      timeout * 2 + Deadlines.overhead,
      () => _platform.startPreview(
        fps: fps,
        maxSide: maxSide,
        jpegQuality: jpegQuality,
        includeBase64: includeBase64,
        timeoutMs: timeout.inMilliseconds,
      ),
    );
  }

  /// Stops the frames; the camera stays open ([stopCamera] closes it).
  Future<void> stopPreview() =>
      _call('stopPreview', Deadlines.quick, _platform.stopPreview);

  Future<void> stopCamera() =>
      _call('stopCamera', Deadlines.quick, _platform.stopCamera);

  /// Closes camera and session.
  Future<void> disconnect() =>
      _call('disconnect', Deadlines.quick, _platform.disconnect);

  /// Where the phone's audio goes; null on unsupported platforms.
  Future<AudioRoute?> getAudioRoute() async {
    if (!isSupported) return null;
    return _call('getAudioRoute', Deadlines.quick, _platform.getAudioRoute);
  }

  /// Debug builds only: simulated Ray-Ban Meta, registered and with camera
  /// permission. [imageUri] replaces the bundled sample photo.
  Future<void> enableMock({String? imageUri}) => _call(
    'enableMock',
    Deadlines.quick,
    () => _platform.enableMock(imageUri ?? ''),
  );

  Future<void> disableMock() =>
      _call('disableMock', Deadlines.quick, _platform.disableMock);

  void _checkCamera(int frameRate, Duration timeout) {
    if (!_frameRates.contains(frameRate)) {
      _invalid(
        MetaGlassesErrorCode.cameraFailed,
        'frameRate debe ser uno de ${_frameRates.join(', ')}.',
      );
    }
    _checkTimeout(timeout);
  }

  void _checkTimeout(Duration timeout) {
    if (timeout <= Duration.zero) {
      _invalid(
        MetaGlassesErrorCode.cameraFailed,
        'timeout debe ser mayor que 0.',
      );
    }
  }

  Never _invalid(MetaGlassesErrorCode code, String message) =>
      throw MetaGlassesException(code, message);
}
