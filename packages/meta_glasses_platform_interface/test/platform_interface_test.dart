import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';

GlassesStatus status({
  String registration = 'registered',
  String permission = 'granted',
  bool active = true,
  String update = 'none',
}) => GlassesStatus.fromNative(
  configured: true,
  registration: registration,
  devices: 1,
  activeDevice: active,
  session: 'idle',
  camera: 'stopped',
  cameraPermission: permission,
  updateRequired: update,
  detail: 'Lentes: listos.',
  mock: false,
);

void main() {
  group('GlassesStatus', () {
    test(
      'is ready when registered, permitted, with glasses and no update pending',
      () {
        expect(status().ready, isTrue);
      },
    );

    test('is not ready when something is missing', () {
      expect(status(registration: 'available').ready, isFalse);
      expect(status(permission: 'denied').ready, isFalse);
      expect(status(active: false).ready, isFalse);
      expect(status(update: 'firmware').ready, isFalse);
    });

    test('falls back to safe values for states it does not know', () {
      final s = GlassesStatus.fromNative(
        configured: true,
        registration: 'weird',
        devices: 0,
        activeDevice: false,
        session: '???',
        camera: 'x',
        cameraPermission: 'maybe',
        updateRequired: 'y',
        detail: '',
        mock: false,
      );
      expect(s.registration, RegistrationState.unavailable);
      expect(s.session, SessionState.idle);
      expect(s.camera, CameraState.stopped);
      expect(s.cameraPermission, PermissionState.unknown);
      expect(s.updateRequired, UpdateRequired.none);
    });
  });

  group('MetaGlassesException', () {
    test('maps a PlatformException code', () {
      final e = MetaGlassesException.from(
        PlatformException(code: 'NO_DEVICE', message: 'plegados'),
      );
      expect(e.code, MetaGlassesErrorCode.noDevice);
      expect(e.message, 'plegados');
      expect(e.retryable, isFalse);
    });

    test('unknown codes become unknown', () {
      expect(
        MetaGlassesException.from(PlatformException(code: 'E_X')).code,
        MetaGlassesErrorCode.unknown,
      );
      expect(
        MetaGlassesException.from(StateError('boom')).code,
        MetaGlassesErrorCode.unknown,
      );
    });

    test('only dropped or late captures are retryable', () {
      expect(
        const MetaGlassesException(
          MetaGlassesErrorCode.captureFailed,
          '',
        ).retryable,
        isTrue,
      );
      expect(
        const MetaGlassesException(MetaGlassesErrorCode.timeout, '').retryable,
        isTrue,
      );
      expect(
        const MetaGlassesException(
          MetaGlassesErrorCode.permissionDenied,
          '',
        ).retryable,
        isFalse,
      );
    });
  });

  test(
    'the default implementation reports unsupported instead of crashing',
    () async {
      final platform = MetaGlassesPlatform.instance;
      expect(platform.isSupported, isFalse);
      expect(await platform.configure(), GlassesStatus.unsupported);
      expect(
        () => platform.capturePhoto(
          maxSide: 512,
          jpegQuality: 0.7,
          includeBase64: false,
          timeoutMs: 1000,
        ),
        throwsA(
          isA<MetaGlassesException>().having(
            (e) => e.code,
            'code',
            MetaGlassesErrorCode.notSupported,
          ),
        ),
      );
    },
  );
}
