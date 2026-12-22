# meta_glasses

<p align="center"><img src="https://raw.githubusercontent.com/franciscodlx/flutter_meta_glasses/main/.github/assets/demo.gif" width="260" alt="Demo: lentes simulados, estado LISTO y una foto"></p>

Lentes Ray-Ban Meta en Flutter (iOS y Android) con una sola API tipada sobre el [Meta Wearables Device Access Toolkit](https://wearables.developer.meta.com/docs/develop/dat): autorizar la app en Meta AI, permiso de cámara, fotos de lo que ve la persona, ruta de audio y lentes simulados para probar sin hardware.

```dart
final glasses = MetaGlasses.instance;
await glasses.configure();
await glasses.register();                 // abre Meta AI y vuelve a tu app
await glasses.requestCameraPermission();  // se concede dentro de Meta AI
final photo = await glasses.capturePhoto(maxSide: 1024);
Image.file(File(photo.path));
```

`capturePhoto()` abre la sesión y la cámara si no lo están, las deja abiertas para la siguiente foto y se recupera sola si los lentes se desconectan, se pliegan o se pausan.

## Compatibilidad

| Paquete | Flutter | iOS | Android |
| ------- | ------- | --- | ------- |
| 0.1.x | ≥ 3.35 (ejemplo probado con 3.50) | ≥ 17.2 | ≥ 12 (API 31) |

SDK de Meta: iOS 1.1.0 y Android 1.1.1. Necesitas la app **Meta AI** con los lentes vinculados.

Probado:

- **iOS**: iPhone 17 Pro con Ray-Ban Meta reales (build release; mismo código nativo que [rn-meta-glasses](https://github.com/franciscodlx/rn-meta-glasses), donde se midieron 916 ms de promedio por foto).
- **Android**: emulador con Android 16 y lentes simulados. Aún no se ha probado con lentes reales en Android.

## Instalación

```sh
flutter pub add meta_glasses
```

**iOS**: con Swift Package Manager (lo predeterminado en Flutter reciente) el SDK de Meta llega como paquete de Swift, sin pasos extra. Con CocoaPods, `pod install` descarga los frameworks de Meta del [repo oficial](https://github.com/meta/meta-wearables-dat-ios) la primera vez. En ambos casos los frameworks quedan embebidos en la app. **Android**: el SDK llega por Maven Central (`com.meta.wearable`), sin configuración.

### iOS

`ios/Runner/Info.plist`:

```xml
<key>MWDAT</key>
<dict>
  <key>AppLinkURLScheme</key><string>miapp://</string>
  <key>MetaAppID</key><string></string>     <!-- vacío = modo desarrollador -->
  <key>ClientToken</key><string></string>
  <key>TeamID</key><string>$(DEVELOPMENT_TEAM)</string>
</dict>
<key>CFBundleURLTypes</key>
<array><dict><key>CFBundleURLSchemes</key><array><string>miapp</string></array></dict></array>
<key>NSBluetoothAlwaysUsageDescription</key><string>Para conectar con tus lentes.</string>
<key>NSBluetoothPeripheralUsageDescription</key><string>Para conectar con tus lentes.</string>
<!-- El video de los lentes viaja por Wi-Fi local: sin estas dos, la cámara falla -->
<key>NSLocalNetworkUsageDescription</key><string>Para recibir la cámara de tus lentes por Wi-Fi.</string>
<key>NSBonjourServices</key><array><string>_bonjour._tcp</string></array>
<key>UIBackgroundModes</key><array><string>bluetooth-central</string><string>bluetooth-peripheral</string></array>
```

`ios/Runner/Runner.entitlements` (y `CODE_SIGN_ENTITLEMENTS` en el target; requieren un App ID explícito, así que compila con firma automática):

```xml
<key>com.apple.developer.networking.HotspotConfiguration</key><true/>
<key>com.apple.developer.networking.wifi-info</key><true/>
```

Deployment target 17.2 en el proyecto de Xcode (y `platform :ios, '17.2'` en el Podfile si usas CocoaPods).

Meta AI regresa a tu app por `miapp://`. El plugin recibe esa URL solo (como delegado de escena o de la app): no hace falta código en `AppDelegate`.

### Android

`android/app/build.gradle.kts`:

```kotlin
android {
    defaultConfig {
        minSdk = 31
        manifestPlaceholders["mwdat_application_id"] = "0"  // "0" = modo desarrollador
        manifestPlaceholders["mwdat_client_token"] = "0"
    }
}
```

`android/app/src/main/AndroidManifest.xml`, dentro de `<application>` y de la actividad principal:

```xml
<meta-data android:name="com.meta.wearable.mwdat.APPLICATION_ID" android:value="${mwdat_application_id}" />
<meta-data android:name="com.meta.wearable.mwdat.CLIENT_TOKEN" android:value="${mwdat_client_token}" />

<activity android:name=".MainActivity" …>
  <intent-filter>
    <action android:name="android.intent.action.VIEW" />
    <category android:name="android.intent.category.DEFAULT" />
    <category android:name="android.intent.category.BROWSABLE" />
    <data android:scheme="miapp" />
  </intent-filter>
</activity>
```

Los permisos `BLUETOOTH`, `BLUETOOTH_CONNECT` e `INTERNET` los agrega el plugin. `configure()` pide **Dispositivos cercanos** antes de iniciar el SDK, como exige Meta. Funciona con `FlutterActivity` (no hace falta `FlutterFragmentActivity`).

### Modo desarrollador y producción

Para desarrollar basta el **modo desarrollador**: Meta AI → Ajustes → tus lentes → Developer Mode. Se activa por cada par de lentes y se apaga solo cuando los lentes actualizan su firmware. Para publicar, registra la app en el [Wearables Developer Center](https://wearables.developer.meta.com/) y usa su `MetaAppID` y `ClientToken`.

## API

| Método | Qué hace |
| --- | --- |
| `configure()` | Inicia el SDK una vez y devuelve el estado. En Android pide Bluetooth primero. |
| `getStatus()` / `statusChanges` | Estado actual / `Stream` con cada cambio. |
| `register()` / `unregister()` | Abre Meta AI para autorizar (o quitar la autorización de) tu app. |
| `requestCameraPermission()` | `true` si la persona concede la cámara en Meta AI. |
| `capturePhoto(...)` | JPEG de lo que ve la persona. Abre sesión y cámara si hace falta. |
| `connect()` / `startCamera(...)` | Abrir antes de tiempo (la primera foto tarda menos). Opcional. |
| `startPreview(...)` / `stopPreview()` | Vista en vivo: JPEG pequeños del stream en `frames` (ver abajo). |
| `frames` | `Stream<GlassesFrame>` con cada frame de la vista en vivo. |
| `stopCamera()` / `disconnect()` | Cerrar la cámara (ahorra batería y calor en los lentes) / la sesión. También detienen la vista en vivo. |
| `getAudioRoute()` | Por dónde suena y escucha el teléfono. |
| `enableMock(...)` / `disableMock()` | Lentes simulados, solo en builds debug. |
| `MetaGlassesBuilder` | Widget: configura al montarse y se reconstruye con cada cambio de estado. |

```dart
MetaGlassesBuilder(
  builder: (context, status, error) {
    if (error != null) return Text('${error.code.value}: ${error.message}');
    if (status == null) return const CircularProgressIndicator();
    return Text(status.ready ? 'Listo' : status.detail);
  },
)
```

Parámetros de `capturePhoto` (todos opcionales):

| Parámetro | Por defecto | |
| --- | --- | --- |
| `maxSide` | `1024` | Lado mayor del JPEG devuelto en px; los lentes entregan 1080×1440. |
| `jpegQuality` | `0.7` | 0–1. |
| `includeBase64` | `false` | Devuelve también `base64` (para mandarlo a un modelo de visión). |
| `retries` | `1` | Reintentos si los lentes pierden la foto. |
| `timeout` | `20 s` | Por paso (sesión, cámara). |

`GlassesPhoto` trae `uri`, `path`, `width`, `height`, `bytes`, `originalWidth`, `originalHeight`, `latencyMs` (medido en nativo, incluye abrir la cámara), `timestamp` y `attempts`.

`GlassesStatus` trae `ready` (registrada + permiso + lentes listos + sin actualizaciones), `registration`, `devices`, `activeDevice`, `session`, `camera`, `cameraPermission`, `updateRequired` y `detail`: qué falta, en una frase que la persona puede resolver.

`getAudioRoute()` solo informa: con los lentes conectados verás `BluetoothA2DPOutput` (sonido por las bocinas de los lentes) o `BluetoothHFP` en una llamada o app de voz, cuando también se usa su micrófono.

### Vista en vivo

```dart
final sub = glasses.frames.listen((f) => setState(() => frame = f));
await glasses.startPreview(fps: 8);
// Image.file(File(frame.path), gaplessPlayback: true)
await glasses.stopPreview();
```

Los frames se descartan, nunca se encolan: si tu app no alcanza a pintarlos, recibes menos, no con retraso. Puedes tomar fotos sin detenerla, y si la cámara se reabre (por ejemplo, tras reconectar) sigue sola. Cada frame trae `uri` (archivo temporal; se conservan los últimos 30), `width`, `height`, `bytes`, `seq` y `timestamp` (y `base64` si lo pediste). Con lentes reales en un iPhone 17 Pro, 8 fps pedidos llegan como 6.5–7 fps de 270×480 y ~15–17 KB. Es una vista previa en JPEG, no video: para grabar o mostrar video a 30 fps hace falta decodificar el stream nativo.

Opciones: `fps` (1–15, por defecto 5), `maxSide` (480), `jpegQuality` (0.5), `includeBase64` (false), y las del stream de `capturePhoto` (`quality`, `frameRate`, `timeout`).

### Errores

Todo lanza `MetaGlassesException` con un `code` (`MetaGlassesErrorCode`; `code.value` es el mismo texto que en React Native):

| Código | Cuándo | Qué hacer |
| --- | --- | --- |
| `notSupported` | Plataforma sin implementación (web, escritorio) | Solo iOS y Android |
| `notConfigured` | Falta el bloque `MWDAT` | Revisa la configuración |
| `bluetoothDenied` | Android: negaron Dispositivos cercanos | Vuelve a llamar `configure()` |
| `notRegistered` / `registrationFailed` | La app no está autorizada en Meta AI | `register()` |
| `permissionDenied` | Sin permiso de cámara | `requestCameraPermission()` |
| `noDevice` | Lentes apagados, plegados, sin enlace o usados por otra app | Muestra `status.detail` |
| `updateRequired` | Firmware, app de los lentes o SDK desactualizado | Ver `status.updateRequired` |
| `deviceHealth` | Lentes calientes o sin batería | Espera y reintenta |
| `sessionFailed` / `cameraFailed` / `captureFailed` | El SDK no pudo abrir o entregar | Reintenta; `message` trae el detalle del SDK |
| `timeout` | No hubo respuesta a tiempo | Reintenta |
| `busy` | Ya hay una foto o una solicitud de permiso en curso | Espera |
| `noActivity` | Android sin pantalla en primer plano | Llama desde la UI |
| `mockUnavailable` | `enableMock()` fuera de debug | Solo en debug |

Ninguna llamada se queda esperando para siempre: además de los límites nativos, cada una tiene un tope en Dart que lanza `timeout`.

## Lentes simulados

En builds debug, `enableMock()` empareja unos Ray-Ban Meta virtuales del MockDeviceKit de Meta, ya registrados y con permiso de cámara. La foto es una imagen de muestra (o la tuya: `enableMock(imageUri: 'file:///…')`). Funciona en el simulador de iOS y en el emulador de Android. En profile y release, `enableMock()` lanza `mockUnavailable`.

## Cosas que conviene saber

Lo aprendido al probar con lentes reales:

- **Una sola app a la vez.** Solo una app que use el toolkit puede usar los lentes ([documentado por Meta](https://github.com/meta/meta-wearables-dat-ios/tree/main/samples/BirdSpotter)). Si otra está autorizada o abierta, la tuya verá 0 lentes y el permiso no se podrá pedir: `requestCameraPermission()` espera hasta 5 s a que aparezcan y, si no, falla con `noDevice` y `detail` lo explica. Cierra la otra app o quítale la autorización.
- **La cámara usa la red Wi-Fi de los lentes.** Al transmitir, el teléfono se cambia a esa red: un build debug pierde la conexión con `flutter run`. Prueba con lentes reales en **release** (o con lentes simulados en debug).
- **La primera foto tarda**: abre sesión, cámara y la red de los lentes. Llama `startCamera()` antes si sabes que vas a necesitar fotos.
- **Cierra la cámara** cuando no la uses (`stopCamera()`): mantenerla abierta gasta batería y calienta los lentes.
- **Quitar la autorización también quita el permiso de cámara**: tras `register()` hay que volver a `requestCameraPermission()`.
- **Si algo no cuadra, mira la consola.** El plugin registra cada error (con el detalle del SDK) y cada cambio de registro, sesión y cámara: en iOS con el subsistema `dev.franciscodlx.meta-glasses` (Console.app, o `xcrun devicectl device process launch --console` con `DEVICECTL_CHILD_OS_ACTIVITY_DT_MODE=YES`), en Android con la etiqueta `MetaGlasses` de Logcat.

## Licencia

MIT. Los frameworks y artefactos de Meta Wearables DAT tienen su propia licencia ([iOS](https://github.com/meta/meta-wearables-dat-ios/blob/main/LICENSE), [Android](https://github.com/meta/meta-wearables-dat-android/blob/main/LICENSE)); este paquete no los redistribuye.

Proyecto independiente: no está afiliado a Meta ni respaldado por Meta. "Ray-Ban Meta" y "Meta AI" son marcas de sus dueños.
