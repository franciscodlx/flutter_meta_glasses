# Contribuir

## Preparar el entorno

Requiere Flutter 3.50 (o 3.35+ para los paquetes), Xcode y Android SDK.

```sh
flutter pub get          # workspace de pub: todos los paquetes y el ejemplo
dart run melos run test  # pruebas de todos los paquetes
dart analyze --fatal-infos .
dart format --set-exit-if-changed .
```

| Paquete | Qué es |
| --- | --- |
| `packages/meta_glasses` | API pública (Dart): validación, reintentos, topes de tiempo, `MetaGlassesBuilder` |
| `packages/meta_glasses_platform_interface` | Modelos, errores y la interfaz que implementa cada plataforma |
| `packages/meta_glasses_ios` | Swift sobre Meta Wearables DAT 1.1.0 (SPM o CocoaPods) |
| `packages/meta_glasses_android` | Kotlin sobre Meta Wearables DAT 1.1.1 (Maven Central) |

El puente Dart ↔ nativo es Pigeon: tras editar `pigeon/messages.dart` de un paquete de plataforma, corre `dart run pigeon --input pigeon/messages.dart` en ese paquete.

El controlador nativo (`GlassesController.swift` / `.kt`) es el mismo de [rn-meta-glasses](https://github.com/franciscodlx/rn-meta-glasses), probado con lentes reales. Si lo cambias aquí, cámbialo también allá.

## Correr el ejemplo

```sh
cd packages/meta_glasses/example
flutter run
```

Sin lentes: toca «Usar lentes simulados» (solo debug). Con lentes reales: activa el modo desarrollador en Meta AI (Ajustes → tus lentes → Developer Mode; se apaga tras actualizar el firmware) y prueba en **release**: al transmitir, los lentes pasan el teléfono a su red Wi-Fi y un build debug pierde la conexión con la herramienta de Flutter.

```sh
cd packages/meta_glasses/example
flutter build ios --release --config-only
cd ios && xcodebuild -workspace Runner.xcworkspace -scheme Runner -configuration Release \
  -destination id=<UDID> -derivedDataPath build -allowProvisioningUpdates DEVELOPMENT_TEAM=<TEAM> build
xcrun devicectl device install app --device <UDID> build/Build/Products/Release-iphoneos/Runner.app
```

No subas tu `DEVELOPMENT_TEAM` en `Runner.xcodeproj`: Flutter lo escribe solo al compilar.

## Qué probar en dispositivo antes de abrir un PR

| Caso                                   | Resultado esperado                                       |
| -------------------------------------- | -------------------------------------------------------- |
| «Conectar con Meta AI»                 | Abre Meta AI y vuelve con `registration: registered`     |
| «Permiso de cámara»                    | `granted` (se concede dentro de Meta AI)                 |
| «Tomar foto»                           | Foto en pantalla (la primera tarda más: abre la red de los lentes) |
| «Cerrar cámara» y «Tomar foto»         | La cámara se abre de nuevo sola                          |
| Plegar los lentes y «Tomar foto»       | `noDevice` con un `detail` que dice qué hacer            |

## Antes de enviar

- Commits con [Conventional Commits](https://www.conventionalcommits.org/): `feat(meta_glasses): …`.
- Código y comentarios en inglés; documentación en español.
- Un cambio de comportamiento lleva su prueba.
- Cada paquete que cambia sube su versión y su `CHANGELOG.md` en el mismo PR.
