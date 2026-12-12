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
5. No lab, o app grava notificações no Firestore; o envio HTTP v1 pode ser feito depois com `./sh/run-fcm-push-worker.sh` (fora do caminho mínimo de implantação).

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

## Problemas comuns

| Sintoma | O que checar |
| --- | --- |
| Falha no Google Sign-In | SHA no Firebase, JSON atualizado, package name, app Web / `client_type` 3 |
| `verify-google-sign-in.sh` falha | Ativar Google, registrar app Web, baixar JSON de novo |
| Play Protect / “app nocivo” | APK assinado com upload keystore (não debug); ver [`instalacao.md`](instalacao.md) |
| Permissão negada no Firestore | Regras publicadas? Papel em `user_roles` correto? |
| Tela de espera eterna | Ainda `convidado`; admin/gestão precisa alterar o papel |
| Instalação recusada após novo APK | Desinstalar build antigo (assinatura diferente) |
