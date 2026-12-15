# meta_glasses

Lentes Ray-Ban Meta en Flutter (iOS y Android) sobre el [Meta Wearables Device Access Toolkit](https://wearables.developer.meta.com/docs/develop/dat): autorizar la app en Meta AI, permiso de cámara, fotos de lo que ve la persona con recuperación automática, estado en vivo, ruta de audio y lentes simulados para probar sin hardware.

```dart
final glasses = MetaGlasses.instance;
await glasses.configure();
await glasses.register();                 // abre Meta AI y vuelve a tu app
await glasses.requestCameraPermission();  // se concede dentro de Meta AI
final photo = await glasses.capturePhoto(maxSide: 1024);
Image.file(File(photo.path));
```

Documentación completa en construcción; la configuración de iOS y Android es la misma que la de [rn-meta-glasses](https://github.com/franciscodlx/rn-meta-glasses/tree/main/packages/meta-glasses).

Proyecto independiente: no está afiliado a Meta ni respaldado por Meta.
