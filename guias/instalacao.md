# Guia de instalação

Este arquivo sozinho cobre a instalação do Conecta Creche no celular a partir do **APK de produção** compartilhado pela creche ou pelo lab.

Não é preciso conta Firebase Console. Você só precisa de uma conta Google e de um gestor liberar seu acesso no sistema.

---

## 1. Receber o APK

1. Receba o arquivo do APK de produção (ex.: `app-release.apk`) por o meio combinado com a creche (Drive, e-mail, pendrive, etc.).
2. Guarde o arquivo em Downloads ou em uma pasta fácil de achar no aparelho.
3. Só instale APK enviado pela equipe da creche ou do lab de confiança.

---

## 2. Desativar o bloqueador automático (se existir)

Em muitos Androids o **Play Protect** (ou aviso de “fonte desconhecida” / “app nocivo”) bloqueia ou assusta na instalação fora da Play Store. Isso é comum em sideload de lab.

1. Abra **Play Store -> foto do perfil -> Play Protect -> Configurações** (o caminho pode variar por marca).
2. Se a verificação automática estiver impedindo a instalação deste APK de confiança, desative temporariamente a varredura / bloqueio para apps externos, ou use a opção **Instalar mesmo assim** / **Verificar** quando o sistema oferecer.
3. Em **Configurações -> Segurança** (ou **Apps -> Acesso especial**), permita **instalar apps desconhecidos** para o app que vai abrir o APK (Arquivos, Chrome, Drive, etc.).
4. Depois de instalar, você pode religar o Play Protect.

Se o aparelho não mostrar bloqueio, pule esta etapa.

---

## 3. Verificar e instalar

1. Abra o arquivo APK no gerenciador de arquivos.
2. Se o sistema pedir para **verificar** o app, confirme a verificação ou **Instalar mesmo assim** quando for o build oficial da creche.
3. Toque em **Instalar** e aguarde concluir.
4. Se aparecer conflito de assinatura (“app existente com assinatura diferente”), **desinstale** a versão antiga do Conecta Creche e instale de novo.
5. Toque em **Abrir** (ou encontre o ícone na gaveta de apps).

---

## 4. Entrar com a conta Google

1. Na tela inicial, toque em **Entrar com Google**.
2. Escolha a conta Google que a creche deve reconhecer (em geral a pessoal ou institucional combinada).
3. Aceite as permissões pedidas pelo fluxo Google.
4. Na primeira vez o app cria sua conta no sistema com acesso **Convidado**.

---

## 5. Ser aceito por um gestor

1. Você verá a tela **Aguardando liberação**.
2. Avise a gestão da creche (nome e e-mail da conta Google usada).
3. Um **gestor** (ou admin) libera seu acesso em **Menu -> Usuários**, atribuindo o papel adequado (responsável, cuidador, gestão, etc.).
4. Saia e entre de novo, ou feche o app por completo e reabra.
5. Com o papel liberado, as abas do seu perfil aparecem e você pode usar o aplicativo.

Enquanto estiver convidado, dá para abrir **Meu perfil** e **Sair**, mas não a operação da creche.

---

## Checklist

- [ ] APK recebido da fonte correta
- [ ] Permissão para instalar apps externos / Play Protect tratado se necessário
- [ ] App instalado
- [ ] Login Google concluído
- [ ] Gestor avisado e acesso liberado

## Problemas comuns

| Sintoma | O que fazer |
| --- | --- |
| “App nocivo” / Play Protect | Verificar / instalar mesmo assim; em lab, o APK deve ser o de produção assinado |
| Não instala de fonte desconhecida | Liberar instalação para o app que abre o APK |
| Erro de assinatura | Desinstalar versão antiga e instalar de novo |
| Fica em “Aguardando liberação” | Pedir ao gestor para alterar seu papel; depois reabrir o app |
| Falha no login Google | Internet; outra conta; pedir à equipe se o app foi configurado para este ambiente |
