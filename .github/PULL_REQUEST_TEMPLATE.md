## Qué cambia

<!-- Una o dos líneas. Enlaza el issue si existe: "Cierra #123". -->

## Cómo lo probaste

- [ ] `dart format`, `dart analyze --fatal-infos` y `flutter test` en cada paquete
- [ ] App demo con lentes simulados (iOS Debug / Android debug)
- [ ] App demo con lentes reales (indica modelo y plataforma)

## Checklist

- [ ] Un cambio de comportamiento lleva su prueba.
- [ ] README del paquete actualizado si cambia la API o la configuración.
- [ ] Changesets: cada PR con cambios publicables lleva su `pnpm changeset`.
- [ ] Sin `MetaAppID`, `ClientToken` ni `.env` en el diff.
