# Guia de implantação

Este arquivo sozinho cobre a implantação do Conecta Creche: conta Google, projeto Firebase, configuração, APK de produção, primeiro admin e o gestor da creche.

## Visão geral

| Etapa | Resultado |
| --- | --- |
| 1. Conta Google | Identidade para o console Firebase e para o login no app |
| 2. Projeto Firebase | Backend (Auth, Firestore, FCM) |
| 3. Configuração | `google-services.json`, SHA, regras publicadas |
| 4. APK de produção | Pacote assinado em `build/app/outputs/flutter-apk/` |
| 5. Primeiro login | Documento `users/{uid}` + `user_roles/{uid}` como `convidado` |
| 6. Promover a admin | Papel `admin` no Firestore Console |
| 7. Conta do gestor | Segundo usuário entra e fica pendente |
| 8. Elevar a gestor | Admin altera o papel para `gestao` no app |
| 9. Worker FCM | Push saindo do **PC da creche** (Windows ou Linux), não de um servidor |

Há wizards que guiam o console etapa a etapa:

- Linux / macOS / WSL: `./sh/firebase-setup.sh`
- Windows (PowerShell): `.\sh\firebase_conecta_creche_atualizado.ps1`

Os wizards **não** substituem este guia: eles abrem URLs, pedem valores e copiam arquivos. A publicação das regras Firestore e a promoção do primeiro admin continuam manuais (passos abaixo).

**Não versionar:** `android/app/google-services.json`, `android/key.properties`, `secrets/`, `.env`, `lib/firebase_options.dart`.

Package name (applicationId) do app Android: `br.univates.labmobile.conecta_creche`.

---

## 1. Criar conta Google

1. Acesse [https://accounts.google.com/signup](https://accounts.google.com/signup).
2. Crie uma conta (ou use uma já existente) que será a **conta técnica** da implantação (Firebase + primeiro login no app).
3. Confirme e-mail e recuperação de conta.
4. Use a mesma conta no navegador onde você abrir o [Firebase Console](https://console.firebase.google.com/).

Sugestão: uma conta institucional ou dedicada ao lab/creche, para não misturar com e-mail pessoal depois.

---

## 2. Criar projeto Firebase

1. Abra [https://console.firebase.google.com/](https://console.firebase.google.com/).
2. Entre com a conta Google da etapa 1.
3. Clique em **Adicionar projeto** (ou **Criar um projeto**).
4. Informe um nome legível (ex.: `conecta-creche-lab`) e avance.
5. Google Analytics: pode desativar no lab; se ativar, aceite os termos e escolha ou crie uma conta Analytics.
6. Aguarde a criação.
7. Em **⚙️ Configurações do projeto -> Geral**, anote o **ID do projeto** (não é só o nome amigável).

Cada máquina de desenvolvimento pode usar o **próprio** projeto Firebase. Credenciais ficam só na máquina local.

---

## 3. Configurar o que o app precisa

Você pode seguir **à mão** (subseções abaixo) ou rodar o wizard e voltar aqui para regras + admin.

```bash
# Linux / macOS / WSL (na raiz do repositório)
./sh/firebase-setup.sh
```

```powershell
# Windows PowerShell (na raiz do repositório)
.\sh\firebase_conecta_creche_atualizado.ps1
```

O wizard cobre: projeto, Authentication Google, Firestore, app Android + `google-services.json`, FCM, notas de canal/Spark e checagem de `.gitignore`. Ele **não** faz `firebase deploy`.

### 3.1 Authentication (Google Sign-In)

1. No console: **Build -> Authentication**.
2. Se for a primeira vez, clique em **Começar**.
3. Aba **Sign-in method** -> provedor **Google**.
4. Ative o provedor.
5. Escolha um e-mail de suporte do projeto (obrigatório) e salve.
6. Salvar cria o cliente OAuth **Web** (`client_type: 3`), exigido pelo `google_sign_in` 7+ no Android.

### 3.2 Firestore Database

1. **Build -> Firestore Database**.
2. **Criar banco de dados**.
3. Modo de produção (as regras do repositório entram no passo 3.6).
4. Região próxima (ex.: `southamerica-east1`, São Paulo).
5. Conclua a criação.

### 3.3 App Android e `google-services.json`

1. **⚙️ Configurações do projeto -> Geral -> Seus apps**.
2. **Adicionar app -> Android**.
3. **Nome do pacote Android:** `br.univates.labmobile.conecta_creche` (tem de bater com o `applicationId`).
4. Apelido opcional; registre o app.
5. Se ainda **não** houver app **Web** no projeto: **Adicionar app -> Web** (apelido livre) e registre. Isso reforça o OAuth Web no JSON.
6. Baixe o `google-services.json` e coloque em:

```text
android/app/google-services.json
```

7. Confira o JSON (tem de existir `oauth_client` Web):

```bash
./sh/verify-google-sign-in.sh
```

Se falhar: ative Google Sign-In, garanta app Web, baixe o JSON de novo e substitua o arquivo.

### 3.4 Impressões digitais SHA (debug e release)

Sem SHA cadastrado, o Google Sign-In no dispositivo falha.

**Debug** (para `flutter run`):

```bash
keytool -list -v \
  -keystore ~/.android/debug.keystore \
  -alias androiddebugkey \
  -storepass android -keypass android
```

No Windows o keystore debug costuma ficar em `%USERPROFILE%\.android\debug.keystore`.

**Release / upload** (APK de produção):

```bash
./sh/create-keystore.sh
```

No Windows: `.\sh\create-keystore.ps1`.

O script cria `secrets/upload-keystore.jks` e `android/key.properties` (gitignored) e imprime SHA-1 e SHA-256.

No console Firebase: app Android -> **Adicionar impressão digital** -> cole SHA-1 (e SHA-256 se pedido) do **debug** e do **upload**. Depois baixe o `google-services.json` de novo e substitua `android/app/google-services.json`.

### 3.5 Cloud Messaging (FCM)

1. **⚙️ Configurações do projeto -> Cloud Messaging**.
2. Confirme que a **Cloud Messaging API (V1)** está habilitada (ative se o console pedir).
3. O mesmo `google-services.json` do app Android basta para FCM no dispositivo.
4. Plano **Spark** (free) cobre FCM com cotas; não é obrigatório subir para Blaze só por push.
5. O app só grava docs em `notifications` com `fcmStatus=pending`. Quem envia o push é o **worker local** no PC da creche - configure na [etapa 9](#9-serviço-de-push-worker-fcm-no-pc-da-creche).

### 3.6 Publicar regras Firestore

Sem as regras do repositório, o app não opera com a matriz de papéis correta.

1. Instale a Firebase CLI se ainda não tiver (`npm install -g firebase-tools` ou o instalador oficial).
2. Na raiz do repositório:

```bash
firebase login
firebase use <ID_DO_PROJETO>
firebase deploy --only firestore:rules
```

3. O arquivo fonte é `firestore.rules` na raiz do repo.
4. Opcional: `firebase deploy --only firestore:indexes` se for usar os índices de `firestore.indexes.json`.

### 3.7 FlutterFire (opcional)

No Android atual, **só** o `google-services.json` já permite build e execução. Gerar `lib/firebase_options.dart` é opcional (útil depois para iOS/web) e exige `firebase login` + `flutterfire configure`.

---

## 4. Gerar o APK de produção

Pré-requisitos: Flutter SDK, JDK, Android SDK, `google-services.json` válido, keystore de upload (`./sh/create-keystore.sh`) e SHA de upload no Firebase.

```bash
./sh/make_apk.sh
```

O script:

1. Exige `android/key.properties` (senão orienta a criar o keystore).
2. Roda `./sh/verify-google-sign-in.sh`.
3. Executa `flutter build apk --release`.

APK gerado em:

```text
build/app/outputs/flutter-apk/
```

Arquivo típico: `app-release.apk`.

Se o celular já tinha o app com **outra** assinatura, desinstale a versão antiga antes de instalar a nova.

Distribuição do APK para usuários finais: ver [`instalacao.md`](instalacao.md).

---

## 5. Logar com o primeiro usuário

1. Instale o APK de produção no dispositivo (ou use `flutter run` em debug na máquina de lab).
2. Abra o app **Conecta Creche**.
3. Toque em **Entrar com Google** e escolha a conta da etapa 1 (ou a conta que será o admin).
4. Na primeira sincronização o app cria:
   - `users/{uid}` (perfil),
   - `user_roles/{uid}` com `role: convidado`.
5. A tela **Aguardando liberação** é esperada: convidado ainda não opera a creche.

Anote o **uid** (visível no perfil / documentos no Firestore Console -> coleção `users`).

---

## 6. Trocar o primeiro usuário para admin

O primeiro admin **não** pode se promover pelo app (convidado não gerencia usuários). Use o console:

1. Abra Firestore no projeto Firebase.
2. Coleção `user_roles` -> documento com o **mesmo id** do `uid` do usuário.
3. Campo `role` (string): altere de `convidado` para `admin`.
4. Salve.
5. No app: saia e entre de novo, ou mate o app e reabra, para recarregar o papel.

Papéis válidos (string exata): `admin`, `gestao`, `cuidador`, `responsavel`, `convidado`.

Com `admin`, o shell deixa de mostrar só a espera e libera Menu -> Usuários, etc.

---

## 7. Criar o usuário gestor da creche

1. Peça à pessoa gestora uma conta Google própria (não compartilhe a conta admin).
2. Envie o APK de produção (ou o mesmo link/arquivo da implantação).
3. Ela instala seguindo [`instalacao.md`](instalacao.md) e faz **Entrar com Google**.
4. O app cria `users/{uid}` e `user_roles/{uid}` como `convidado`.
5. Ela permanece em **Aguardando liberação** até a etapa 8.

---

## 8. Usar o admin para elevá-lo a gestor

1. No dispositivo (ou emulador) logado como **admin**, abra o app.
2. Vá em **Menu -> Usuários**.
3. Filtre por **Convidado** (ou busque pelo e-mail/nome).
4. Abra o usuário do gestor.
5. Altere o acesso para **Gestão** (`gestao`).
6. Confirme.

Regras do app: você só atribui papéis com rank **menor ou igual** ao seu. Admin pode atribuir `gestao`. Gestão depois libera cuidadores e responsáveis.

O gestor, ao reabrir o app, deixa a tela de espera e passa a operar (usuários, formulários, mural, presença agregada, etc.).

---

## 9. Serviço de push (worker FCM no PC da creche)

No plano Spark não usamos Cloud Functions. O envio FCM HTTP v1 fica a cargo de um **worker Dart** que roda em um **computador da creche** (desktop do usuário da gestão/lab), com internet, e não em um servidor dedicado.

Fluxo:

1. App grava `notifications/{id}` com `fcmStatus=pending`.
2. O worker consulta pendentes, lê tokens em `fcm_tokens`, chama FCM HTTP v1.
3. Atualiza o doc para `sent` / `failed` / `skipped`.

Código: `tool/fcm_push_worker.dart`. Wrappers:

| SO | Comando (na raiz do repo) |
| --- | --- |
| Linux / macOS / WSL | `./sh/run-fcm-push-worker.sh` |
| Windows (PowerShell) | `.\sh\run-fcm-push-worker.ps1` |

Opções úteis: `--once` (uma rodada e sai), `--dry-run` (lista sem enviar), `--interval N` (segundos entre polls no loop; default 5).

### 9.1 Conta de serviço e variáveis

1. No [Google Cloud Console](https://console.cloud.google.com/) do **mesmo** projeto Firebase: **IAM e administrador -> Contas de serviço -> Criar conta de serviço**.
2. Nome sugerido: `fcm-push-worker`.
3. Papéis mínimos (ou o papel amplo **Firebase Admin** no lab):
   - acesso de leitura/escrita ao Firestore do projeto,
   - permissão para enviar mensagens FCM (API Cloud Messaging).
4. **Chaves -> Adicionar chave -> JSON**. Guarde o arquivo **fora do git**, por exemplo em `secrets/fcm-worker.json` (pasta `secrets/` já é ignorada).
5. Na raiz do repositório (ou na pasta de implantação do PC da creche), crie `.env` a partir de `.env.example`:

```env
FIREBASE_PROJECT_ID=seu-projeto-firebase
GOOGLE_APPLICATION_CREDENTIALS=C:\caminho\absoluto\secrets\fcm-worker.json
```

No Linux use caminho absoluto POSIX, ex.: `/opt/conecta-creche/secrets/fcm-worker.json`.

6. Instale o [Google Cloud SDK (`gcloud`)](https://cloud.google.com/sdk/docs/install) no **mesmo** PC que vai rodar o worker. O worker obtém o access token via ADC (`gcloud auth application-default print-access-token`), usando o JSON apontado por `GOOGLE_APPLICATION_CREDENTIALS`.

Conferência rápida (lab):

```bash
# Linux
export $(grep -v '^#' .env | xargs)
./sh/run-fcm-push-worker.sh --once --dry-run
```

```powershell
# Windows
.\sh\run-fcm-push-worker.ps1 -Once -DryRun
```

Sem credencial válida o feed no app continua; o push fica `pending` até o worker conseguir autenticar.

### 9.2 Gerar o binário por plataforma

O PC da creche **não** precisa do Flutter SDK completo se você levar só o executável. Compile na máquina de build (ou no próprio PC) com Dart SDK compatível com o `pubspec.yaml`.

Na raiz do repositório, depois de `flutter pub get` (ou `dart pub get`):

**Linux (x64):**

```bash
mkdir -p build/worker
dart compile exe tool/fcm_push_worker.dart -o build/worker/fcm_push_worker
```

**Windows (x64, no host Windows):**

```powershell
New-Item -ItemType Directory -Force -Path build\worker | Out-Null
dart compile exe tool\fcm_push_worker.dart -o build\worker\fcm_push_worker.exe
```

Leve para o PC da creche, numa pasta estável (ex.: `C:\conecta-creche\worker\` ou `/opt/conecta-creche/worker/`):

- o executável (`fcm_push_worker` / `fcm_push_worker.exe`);
- o `.env` (ou defina as variáveis no agendador);
- o JSON da service account (caminho absoluto em `GOOGLE_APPLICATION_CREDENTIALS`);
- o `gcloud` no PATH (ver 9.1).

O binário é nativo da plataforma: compile no Windows para Windows; no Linux para Linux (cross-compile para Linux a partir de outro SO só com flags `--target-os=linux --target-arch=x64` do Dart recente; Windows exe exige host Windows).

### 9.3 Executar no PC da creche (não é servidor)

Requisitos do computador: ligado e com internet nos horários em que a creche opera; conta de usuário com permissão de logon; pasta do worker acessível só para quem administra o PC.

Dois modos:

| Modo | Quando usar | Como |
| --- | --- | --- |
| Loop contínuo | PC fica ligado o dia todo logado | Roda sem `--once`; poll a cada `--interval` |
| Disparo periódico | Preferível com Agendador / cron | `--once` a cada 1-5 minutos |

Em lab, sem binário, use o wrapper do repo (`run-fcm-push-worker.sh` / `.ps1`) com Dart no PATH.

#### Windows - Agendador de Tarefas

Exemplo com **`--once` a cada 2 minutos** (recomendado):

1. Abra **Agendador de Tarefas** -> **Criar tarefa…** (não o atalho simples).
2. **Geral:** nome `ConectaCreche-FcmWorker`; marque **Executar com os privilégios mais altos** só se necessário; configure para o usuário que permanece logado na creche; **Executar somente quando o usuário estiver conectado** (evita surpresa em sessão desconectada sem ADC).
3. **Disparadores -> Novo:** Diariamente (ou ao fazer logon) + **Repetir a cada** `2 minutos` durante `Indefinidamente` (ou o expediente).
4. **Ações -> Nova -> Iniciar um programa:**
   - **Programa/script:** `C:\conecta-creche\worker\fcm_push_worker.exe`
   - **Adicionar argumentos:** `--once`
   - **Iniciar em:** `C:\conecta-creche\worker`
5. **Ações** (variáveis de ambiente): o Agendador clássico não edita env com facilidade. Opções estáveis:
   - coloque um `.cmd`/`.ps1` wrapper na mesma pasta que carrega `.env` e chama o exe; aponte a ação para esse wrapper; ou
   - defina `FIREBASE_PROJECT_ID` e `GOOGLE_APPLICATION_CREDENTIALS` como variáveis de ambiente **do usuário** do Windows (Configurações -> Sistema -> Sobre -> Configurações avançadas -> Variáveis de ambiente) e reinicie a sessão.
6. **Condições:** desmarque “Iniciar a tarefa somente se o computador estiver conectado à energia CA” em notebooks, se fizer sentido; marque “Acordar o computador…” só se a creche quiser push fora do horário de tela ligada.
7. **Configurações:** “Se a tarefa falhar, reiniciar a cada…” conforme a política local; “Não iniciar nova instância” se a anterior ainda estiver rodando.

Wrapper PowerShell de exemplo (`C:\conecta-creche\worker\run-once.ps1`):

```powershell
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Get-Content .\.env -ErrorAction SilentlyContinue | ForEach-Object {
  if ($_ -match '^\s*#' -or $_ -notmatch '=') { return }
  $k, $v = $_.Split('=', 2)
  Set-Item -Path "Env:$($k.Trim())" -Value $v.Trim().Trim('"')
}
& "$PSScriptRoot\fcm_push_worker.exe" --once
```

(Ajuste a leitura do `.env` se o arquivo estiver em outro caminho.)

Modo loop ao logon: dispare uma vez **Ao fazer logon** sem `--once` (e sem repetição). Feche a janela de console só se quiser parar o push.

#### Linux - systemd (usuário) ou cron

**systemd --user** (loop contínuo enquanto a sessão do usuário existir):

`~/.config/systemd/user/conecta-fcm-worker.service`:

```ini
[Unit]
Description=Conecta Creche FCM push worker
After=network-online.target

[Service]
Type=simple
WorkingDirectory=/opt/conecta-creche/worker
EnvironmentFile=/opt/conecta-creche/worker/.env
ExecStart=/opt/conecta-creche/worker/fcm_push_worker --interval 5
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
```

```bash
systemctl --user daemon-reload
systemctl --user enable --now conecta-fcm-worker.service
# log: journalctl --user -u conecta-fcm-worker -f
```

Garanta que o `gcloud` esteja no PATH do serviço (use `Environment=PATH=...` se o unit não herdar o login shell).

**cron** (equivalente ao Agendador com `--once`):

```cron
*/2 * * * * cd /opt/conecta-creche/worker && set -a && . ./.env && set +a && ./fcm_push_worker --once >>/tmp/fcm-worker.log 2>&1
```

### 9.4 Operação e segurança

- O JSON da service account é **segredo**: não versionar, não compartilhar por e-mail aberto, restringir ACL da pasta no PC.
- Sem o worker ligado, mural/incidentes ainda aparecem no feed do app; só o **push** atrasa.
- Para testar pontualmente: `./sh/send-fcm-notification.sh` (Linux) ou `dart run tool/send_fcm_notification.dart` (qualquer SO com Dart).
- Atualizar o worker: recompile o binário, substitua o arquivo na pasta do PC, não é preciso reinstalar o app Android.

---

## Checklist rápido

- [ ] Conta Google da implantação
- [ ] Projeto Firebase criado (ID anotado)
- [ ] Google Sign-In ativo + app Android + app Web
- [ ] `android/app/google-services.json` no lugar e `./sh/verify-google-sign-in.sh` ok
- [ ] SHA debug e SHA upload no app Android
- [ ] `firebase deploy --only firestore:rules`
- [ ] Keystore + `./sh/make_apk.sh`
- [ ] Primeiro login -> `user_roles/{uid}` = `admin` no console
- [ ] Gestor entrou como convidado -> admin promoveu a `gestao` no app
- [ ] Service account + `.env` + `gcloud` no PC da creche
- [ ] Binário do worker gerado e agendado (Task Scheduler / systemd ou cron)
- [ ] `--once --dry-run` (ou rodada real) processa pendentes

## Problemas comuns

| Sintoma | O que checar |
| --- | --- |
| Falha no Google Sign-In | SHA no Firebase, JSON atualizado, package name, app Web / `client_type` 3 |
| `verify-google-sign-in.sh` falha | Ativar Google, registrar app Web, baixar JSON de novo |
| Play Protect / “app nocivo” | APK assinado com upload keystore (não debug); ver [`instalacao.md`](instalacao.md) |
| Permissão negada no Firestore | Regras publicadas? Papel em `user_roles` correto? |
| Tela de espera eterna | Ainda `convidado`; admin/gestão precisa alterar o papel |
| Instalação recusada após novo APK | Desinstalar build antigo (assinatura diferente) |
| Push não chega; feed ok | Worker rodando? `FIREBASE_PROJECT_ID`? JSON da SA? `gcloud` no PATH? |
| Worker: “Sem access token” | `GOOGLE_APPLICATION_CREDENTIALS` absoluto; `gcloud auth application-default print-access-token` |
| Tarefa Windows não inicia | “Iniciar em” correto; variáveis do usuário; teste o exe no Prompt |
