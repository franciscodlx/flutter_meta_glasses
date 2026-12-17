# Changelog

Cada paquete lleva su historial en `packages/*/CHANGELOG.md`; este archivo resume las versiones de la familia. El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones, [SemVer](https://semver.org/lang/es/).

## [0.1.0] - Sin publicar

Primera versión de `meta_glasses` y sus paquetes de plataforma.

### Agregado

- Paquetes federados sobre Meta Wearables DAT (iOS 1.1.0 por Swift Package Manager o CocoaPods, Android 1.1.1 por Maven Central), con Pigeon entre Dart y nativo.
- Registro con Meta AI, permiso de cámara y fotos JPEG con tamaño, calidad y base64 opcional.
- Estado en vivo (`statusChanges`, `MetaGlassesBuilder`) con un `detail` que explica qué falta.
- Recuperación de sesión y cámara, reintento acotado de la foto y tope de tiempo en cada llamada.
- Ruta de audio, lentes simulados en debug y logs de diagnóstico (Console.app / Logcat).
- Misma API y mismos códigos de error que rn-meta-glasses.

[0.1.0]: https://github.com/franciscodlx/flutter_meta_glasses/releases/tag/v0.1.0
