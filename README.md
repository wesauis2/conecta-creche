# Conecta Creche

Canal entre a rotina diária na creche e os pais de crianças de 1 a 5 anos: presença, avisos, relatórios e mais no produto completo.

Glossário de domínio: [`CONTEXT.md`](CONTEXT.md).

## Guias

| Guia | Para quem |
| --- | --- |
| [`guias/desenvolvimento.md`](guias/desenvolvimento.md) | Preparar ambiente (Windows/Linux) e desenvolver |
| [`guias/implantacao.md`](guias/implantacao.md) | Firebase, APK, admin/gestor e **worker FCM no PC da creche** |
| [`guias/instalacao.md`](guias/instalacao.md) | Instalar o APK no celular e pedir liberação |

## Comandos rápidos

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Wizards Firebase (detalhe em implantação):

```bash
./sh/firebase-setup.sh                          # Linux / macOS / WSL
# Windows: .\sh\firebase_conecta_creche_atualizado.ps1
```

APK de produção (exige keystore; ver implantação):

```bash
./sh/create-keystore.sh
./sh/make_apk.sh
```

Worker de push FCM (PC da creche / lab; ver implantação §9):

```bash
./sh/run-fcm-push-worker.sh --once --dry-run   # Linux
# Windows: .\sh\run-fcm-push-worker.ps1 -Once -DryRun
```

Requisitos: Flutter SDK compatível com `sdk: ^3.12.2` em `pubspec.yaml`.
