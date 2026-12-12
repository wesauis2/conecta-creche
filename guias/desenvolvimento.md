# Guia de desenvolvimento

Este arquivo sozinho cobre como preparar o ambiente (Windows ou Linux) e chegar ao ponto em que você desenvolve com uma conta **admin** no Firebase.

Depois do ambiente pronto, siga [`implantacao.md`](implantacao.md) até ter o primeiro admin. A partir daí use Flutter normalmente neste repositório.

## O que você vai ter ao final

- Flutter + Android SDK + JDK funcionando
- Repositório clonado com dependências
- Projeto Firebase configurado (credenciais locais)
- APK ou `flutter run` com login Google
- Seu usuário como `admin` no Firestore

Glossário de domínio: [`CONTEXT.md`](../CONTEXT.md).

---

## 1. Pré-requisitos comuns

| Item | Observação |
| --- | --- |
| Conta Google | Mesma ideia da implantação: console Firebase + login no app |
| Git | Clonar e atualizar o repositório |
| Flutter SDK | Compatível com `sdk: ^3.12.2` em `pubspec.yaml` |
| JDK 17 | Usado pelo Android Gradle Plugin / `keytool` |
| Android SDK | Via Android Studio ou cmdline-tools |
| Dispositivo ou emulador | API recente; Google Play no emulador ajuda o Sign-In |

Aceite as licenças do Android SDK (`flutter doctor --android-licenses`).

---

## 2. Ambiente no Linux

### 2.1 Dependências do sistema

Exemplo (Debian/Ubuntu). Ajuste ao seu gerenciador de pacotes:

```bash
sudo apt update
sudo apt install -y git curl unzip xz-utils zip libglu1-mesa openjdk-17-jdk
```

### 2.2 Flutter

1. Baixe o SDK em [https://docs.flutter.dev/get-started/install/linux](https://docs.flutter.dev/get-started/install/linux).
2. Extraia em um diretório estável (ex.: `$HOME/flutter`).
3. Inclua no `PATH` (ex. `~/.bashrc`):

```bash
export PATH="$HOME/flutter/bin:$PATH"
```

4. Recarregue o shell e confira:

```bash
flutter --version
flutter doctor
```

### 2.3 Android Studio / SDK

1. Instale o [Android Studio](https://developer.android.com/studio).
2. No assistente, instale Android SDK, SDK Platform-Tools e um system image com Google Play.
3. Aceite licenças:

```bash
flutter doctor --android-licenses
```

4. Crie um AVD (Device Manager) ou conecte um celular com **depuração USB** e `adb devices` listando o aparelho.

### 2.4 Firebase CLI (para publicar regras)

```bash
npm install -g firebase-tools
# ou o instalador oficial da documentação Firebase
firebase login
```

Necessário na implantação para `firebase deploy --only firestore:rules`.

---

## 3. Ambiente no Windows

### 3.1 Base

1. Instale [Git for Windows](https://git-scm.com/download/win).
2. Instale [JDK 17](https://adoptium.net/) e confira `java -version` no PowerShell.
3. Instale o [Flutter](https://docs.flutter.dev/get-started/install/windows) e adicione `flutter\bin` ao PATH do usuário.
4. Instale o [Android Studio](https://developer.android.com/studio), SDK e um emulador com Google Play (ou use USB debugging no celular).
5. No PowerShell:

```powershell
flutter doctor
flutter doctor --android-licenses
```

### 3.2 Firebase CLI

```powershell
npm install -g firebase-tools
firebase login
```

### 3.3 Wizard de Firebase no Windows

Na raiz do repo, depois do clone:

```powershell
.\sh\firebase_conecta_creche_atualizado.ps1
```

No Linux/WSL use `./sh/firebase-setup.sh`. Os dois guiam o console; o detalhamento textual está em [`implantacao.md`](implantacao.md).

WSL: você pode desenvolver no Linux dentro do WSL2; para emulador Android nativo no Windows, muitas vezes é mais simples rodar Flutter no Windows host. Escolha um lado e mantenha SDK + `google-services.json` coerentes nesse ambiente.

---

## 4. Clonar o repositório e dependências

```bash
git clone <url-do-repositorio> conecta_creche.flutter
cd conecta_creche.flutter
flutter pub get
flutter analyze
```

Não commite credenciais. Confira se estes caminhos estão ignorados pelo git: `android/app/google-services.json`, `secrets/`, `android/key.properties`, `.env`.

---

## 5. Implantação até a conta admin

Com o ambiente ok, execute **todas** as etapas de [`implantacao.md`](implantacao.md):

1. Conta Google  
2. Projeto Firebase  
3. Configuração (wizard + regras)  
4. APK de produção (opcional no dia a dia; para debug use `flutter run`)  
5. Primeiro login  
6. Promover seu usuário a `admin` no Firestore  

Para o ciclo diário de código, depois do passo 3 (JSON + SHA debug + regras) basta:

```bash
flutter run
```

Use o APK de produção (`./sh/make_apk.sh`) quando for testar assinatura de release ou distribuir builds (ver [`instalacao.md`](instalacao.md)).

---

## 6. Fluxo diário de desenvolvimento

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

| Tarefa | Comando / nota |
| --- | --- |
| Rodar no device | `flutter run` |
| Testes | `flutter test` |
| APK release | `./sh/make_apk.sh` (exige keystore) |
| Conferir Sign-In JSON | `./sh/verify-google-sign-in.sh` |
| Seed de perguntas (lab) | `./sh/seed-form-questions.sh` (quando aplicável) |
| Worker FCM (lab) | ver seção 9 abaixo; implantação completa em [`implantacao.md`](implantacao.md) |

Previews sem Firebase (UI isolada):

```bash
flutter run -t lib/dev/preview_mural.dart
flutter run -t lib/dev/preview_responsaveis.dart
```

Código em inglês; textos de interface e comentários de contrato em pt-BR.

---

## 7. Worker FCM no lab (Windows e Linux)

O app só enfileira push (`notifications` com `fcmStatus=pending`). Para ver notificação no aparelho no lab, rode o worker na mesma máquina de desenvolvimento (ou no PC da creche - guia completo na [etapa 9 de implantação](implantacao.md#9-serviço-de-push-worker-fcm-no-pc-da-creche)).

Pré-requisitos locais: `.env` com `FIREBASE_PROJECT_ID`, JSON de service account em `GOOGLE_APPLICATION_CREDENTIALS`, e `gcloud` no PATH (ADC).

```bash
# Linux / macOS / WSL
cp .env.example .env   # se ainda não tiver .env
./sh/run-fcm-push-worker.sh --once --dry-run
./sh/run-fcm-push-worker.sh          # loop
./sh/run-fcm-push-worker.sh --once   # uma rodada
```

```powershell
# Windows PowerShell
Copy-Item .env.example .env   # se ainda não tiver .env
.\sh\run-fcm-push-worker.ps1 -Once -DryRun
.\sh\run-fcm-push-worker.ps1
.\sh\run-fcm-push-worker.ps1 -Once
```

Gerar binário nativo (opcional no lab; obrigatório na pasta estável do PC da creche):

```bash
# Linux
mkdir -p build/worker
dart compile exe tool/fcm_push_worker.dart -o build/worker/fcm_push_worker
```

```powershell
# Windows
New-Item -ItemType Directory -Force -Path build\worker | Out-Null
dart compile exe tool\fcm_push_worker.dart -o build\worker\fcm_push_worker.exe
```

Agendamento no PC da creche (Task Scheduler / systemd / cron): só em [`implantacao.md`](implantacao.md) seção 9.

---

## 8. Papéis úteis no lab

| Papel | Como obter | Para quê |
| --- | --- | --- |
| `admin` | Console: `user_roles/{uid}` | Bootstrap, corrigir presença, promover gestão |
| `gestao` | Admin em Menu -> Usuários | Operação da creche no dia a dia |
| `cuidador` / `responsavel` | Gestão promove | Testar fluxos de presença e família |

Primeiro admin: só pelo console (etapa 6 de implantação). Depois, prefira promover pelo app.

---

## 9. Checklist do ambiente

- [ ] `flutter doctor` sem erros bloqueantes (Android toolchain ok)
- [ ] Emulador/device visível (`flutter devices`)
- [ ] `firebase login` feito (para deploy de regras)
- [ ] `flutter pub get` ok
- [ ] Guia de implantação concluído até `admin`
- [ ] Login Google funciona no app
- [ ] (Opcional) Worker FCM: `.env` + dry-run ok

## Problemas comuns

| Sintoma | O que checar |
| --- | --- |
| `flutter doctor` marca Android | SDK path, `ANDROID_HOME`, licenças, cmdline-tools |
| Device não aparece | USB debugging, drivers Windows, `adb kill-server` |
| Sign-In falha só no release | SHA do upload keystore no Firebase |
| Sign-In falha só no debug | SHA do `debug.keystore` |
| Analyze/test falham após pull | `flutter pub get`; SDK alinhado ao `pubspec.yaml` |
| Worker FCM sem token | `gcloud` no PATH; `GOOGLE_APPLICATION_CREDENTIALS`; ver implantação §9 |
