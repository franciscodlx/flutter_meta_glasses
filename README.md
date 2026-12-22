# flutter_meta_glasses

<p align="center">
  <img src=".github/assets/demo.gif" width="280" alt="Demo en Android: lentes simulados, estado LISTO y una foto">
</p>

<p align="center">

[![pub](https://img.shields.io/pub/v/meta_glasses?label=pub.dev&color=0175C2)](https://pub.dev/packages/meta_glasses) [![CI](https://github.com/franciscodlx/flutter_meta_glasses/actions/workflows/ci.yml/badge.svg)](https://github.com/franciscodlx/flutter_meta_glasses/actions/workflows/ci.yml) [![Licencia MIT](https://img.shields.io/badge/licencia-MIT-blue.svg)](LICENSE)

</p>

**Lentes Ray-Ban Meta en tu app de Flutter con una sola API tipada: autoriza con Meta AI, pide la cámara y toma fotos de lo que ve la persona, en iOS y Android.**

Envuelve el [Meta Wearables Device Access Toolkit](https://wearables.developer.meta.com/docs/develop/dat) de iOS y Android. Se encarga de lo que el SDK deja de tu lado: abrir y cerrar sesión y cámara en el orden correcto, recuperarse cuando los lentes se desconectan, se pliegan o se pausan, explicar qué falta en una frase que la persona entiende y no dejar ninguna llamada esperando para siempre.

## Instalación

```sh
flutter pub add meta_glasses
```

En iOS el SDK de Meta llega por Swift Package Manager (o CocoaPods); en Android, por Maven Central. Hay que agregar el bloque `MWDAT` y los permisos de Bluetooth y red local en el `Info.plist`, los entitlements de Wi-Fi, y `minSdk = 31` con dos `meta-data` en Android: todo está en [`packages/meta_glasses`](packages/meta_glasses).

## Ejemplo mínimo

```dart
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:meta_glasses/meta_glasses.dart';

class LookButton extends StatelessWidget {
  const LookButton({super.key});

  @override
  Widget build(BuildContext context) => MetaGlassesBuilder(
    builder: (context, status, error) {
      final glasses = MetaGlasses.instance;
      if (status?.registration != RegistrationState.registered) {
        return GestureDetector(onTap: glasses.register, child: const Text('Conectar mis lentes'));
      }
      if (status!.cameraPermission != PermissionState.granted) {
        return GestureDetector(onTap: glasses.requestCameraPermission, child: const Text('Permitir la cámara'));
      }
      return GestureDetector(
        onTap: () async {
          final photo = await glasses.capturePhoto();
          debugPrint('Foto en ${File(photo.path).path} (${photo.latencyMs} ms)');
        },
        child: Text(status.ready ? '¿Qué estoy viendo?' : status.detail),
      );
    },
  );
}
```

Sin lentes: `MetaGlasses.instance.enableMock()` empareja unos Ray-Ban Meta simulados en builds debug, en el simulador de iOS o el emulador de Android.

<sub>El GIF: `packages/meta_glasses/example` en el emulador de Android con lentes simulados. También probado con Ray-Ban Meta reales en un iPhone 17 Pro. Android con lentes reales aún sin probar.</sub>

## Paquetes

| Paquete | Qué es |
| --- | --- |
| [`meta_glasses`](packages/meta_glasses) | El que agregas a tu app |
| [`meta_glasses_platform_interface`](packages/meta_glasses_platform_interface) | Modelos, errores e interfaz común |
| [`meta_glasses_ios`](packages/meta_glasses_ios) | iOS: Swift sobre Meta Wearables DAT 1.1.0 |
| [`meta_glasses_android`](packages/meta_glasses_android) | Android: Kotlin sobre Meta Wearables DAT 1.1.1 |

El código nativo es el mismo de [rn-meta-glasses](https://github.com/franciscodlx/rn-meta-glasses), probado ahí con lentes reales.

## Desarrollo

```sh
flutter pub get
dart run melos run test
dart analyze --fatal-infos .
```

Correr el ejemplo y probar con lentes reales: [CONTRIBUTING.md](CONTRIBUTING.md). Vulnerabilidades: [SECURITY.md](SECURITY.md).

## La familia

La misma API y los mismos códigos de error en cada plataforma:

| Plataforma | Repositorio |
| ---------- | ----------- |
| React Native (y Expo) | [rn-meta-glasses](https://github.com/franciscodlx/rn-meta-glasses) |
| Flutter | **este repo** |
| Capacitor / Ionic | [capacitor-meta-glasses](https://github.com/franciscodlx/capacitor-meta-glasses) |
| NativeScript (Angular y Vue) | [nativescript-meta-glasses](https://github.com/franciscodlx/nativescript-meta-glasses) |
| NativePHP Mobile | [nativephp-meta-glasses](https://github.com/franciscodlx/nativephp-meta-glasses) |
| Vue Native (vue-native.dev) | [vue-native-meta-glasses](https://github.com/franciscodlx/vue-native-meta-glasses) |

## Licencia

MIT. El SDK de Meta tiene su propia licencia y no se redistribuye aquí.

Proyecto independiente: no está afiliado a Meta ni respaldado por Meta. "Ray-Ban Meta" y "Meta AI" son marcas de sus dueños.
