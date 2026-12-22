import 'dart:async';

import 'package:meta/meta.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';

import 'src/messages.g.dart';

/// Android implementation of meta_glasses over Meta Wearables DAT.
class MetaGlassesAndroid extends MetaGlassesPlatform
    implements MetaGlassesFlutterApi {
  MetaGlassesAndroid({@visibleForTesting MetaGlassesHostApi? api})
    : _api = api ?? MetaGlassesHostApi();

  final MetaGlassesHostApi _api;
  late final _status = StreamController<GlassesStatus>.broadcast(
    onListen: _listenToNative,
  );
  late final _frames = StreamController<GlassesFrame>.broadcast(
    onListen: _listenToNative,
  );
  var _listening = false;

  /// Starts receiving native status pushes. Not in the constructor: Flutter
  /// calls [registerWith] before runApp, when the binding (and its binary
  /// messenger) does not exist yet.
  void _listenToNative() {
    if (_listening) return;
    _listening = true;
    MetaGlassesFlutterApi.setUp(this);
  }

  /// Called by the plugin registrant.
  static void registerWith() {
    MetaGlassesPlatform.instance = MetaGlassesAndroid();
  }

  @override
  Stream<GlassesStatus> get statusChanges => _status.stream;

  @override
  void onStatusChange(StatusMessage status) => _status.add(toStatus(status));

  @override
  Stream<GlassesFrame> get frames => _frames.stream;

  @override
  void onFrame(FrameMessage frame) => _frames.add(
    GlassesFrame(
      uri: frame.uri,
      base64: frame.base64.isEmpty ? null : frame.base64,
      width: frame.width,
      height: frame.height,
      bytes: frame.bytes,
      seq: frame.seq,
      timestamp: frame.timestamp,
    ),
  );

  @override
  Future<GlassesStatus> configure() async {
    _listenToNative();
    return toStatus(await _api.configure());
  }

  @override
  Future<GlassesStatus> getStatus() async => toStatus(await _api.getStatus());

  @override
  Future<void> register() => _api.register();

  @override
  Future<void> unregister() => _api.unregister();

  @override
  Future<bool> requestCameraPermission() async =>
      await _api.requestCameraPermission() == 'granted';

  @override
  Future<void> connect(int timeoutMs) => _api.connect(timeoutMs);

  @override
  Future<void> startCamera(
    VideoQuality quality,
    int frameRate,
    int timeoutMs,
  ) => _api.startCamera(quality.name, frameRate, timeoutMs);

  @override
  Future<GlassesPhoto> capturePhoto({
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) async {
    final p = await _api.capturePhoto(
      maxSide,
      jpegQuality,
      includeBase64,
      timeoutMs,
    );
    return GlassesPhoto(
      uri: p.uri,
      base64: includeBase64 ? p.base64 : null,
      width: p.width,
      height: p.height,
      bytes: p.bytes,
      originalWidth: p.originalWidth,
      originalHeight: p.originalHeight,
      latencyMs: p.latencyMs,
      timestamp: p.timestamp,
    );
  }

  @override
  Future<void> startPreview({
    required double fps,
    required int maxSide,
    required double jpegQuality,
    required bool includeBase64,
    required int timeoutMs,
  }) => _api.startPreview(fps, maxSide, jpegQuality, includeBase64, timeoutMs);

  @override
  Future<void> stopPreview() => _api.stopPreview();

  @override
  Future<void> stopCamera() => _api.stopCamera();

  @override
  Future<void> disconnect() => _api.disconnect();

  @override
  Future<AudioRoute> getAudioRoute() async {
    final r = await _api.getAudioRoute();
    return AudioRoute(
      output: r.output,
      outputName: r.outputName,
      input: r.input,
      inputName: r.inputName,
      bluetooth: r.bluetooth,
    );
  }

  @override
  Future<void> enableMock(String imageUri) => _api.enableMock(imageUri);

  @override
  Future<void> disableMock() => _api.disableMock();
}

@visibleForTesting
GlassesStatus toStatus(StatusMessage s) => GlassesStatus.fromNative(
  configured: s.configured,
  registration: s.registration,
  devices: s.devices,
  activeDevice: s.activeDevice,
  session: s.session,
  camera: s.camera,
  cameraPermission: s.cameraPermission,
  updateRequired: s.updateRequired,
  detail: s.detail,
  mock: s.mock,
);
