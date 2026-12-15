import 'package:flutter_test/flutter_test.dart';
import 'package:meta_glasses_platform_interface/meta_glasses_platform_interface.dart';
import 'package:meta_glasses_android/meta_glasses_android.dart';

// No TestWidgetsFlutterBinding here on purpose: Flutter calls registerWith()
// before runApp, when there is no binding yet. Touching the binary messenger
// there threw "Binding has not yet been initialized" and left the app on the
// unsupported implementation (found on the Android emulator).
void main() {
  test('registerWith works before the Flutter binding exists', () {
    expect(MetaGlassesAndroid.registerWith, returnsNormally);
    expect(MetaGlassesPlatform.instance, isA<MetaGlassesAndroid>());
  });
}
