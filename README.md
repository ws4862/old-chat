# Old.Chat

Mensageiro retrô estilo MSN (verde + amarelo claro): servidor web leve
(HTML4, sem JavaScript obrigatório) para navegadores antigos, app J2ME
(MIDP-2.0/CLDC-1.1) para BlackBerry/celulares antigos, app Android 4.0+ e
cliente nativo para macOS — todos com o mesmo visual e o mesmo logo. Para
iPhone antigo (iOS 4.2.1–10) há apenas uma ideia/protótipo guardado em
`clients/ios/` para o futuro (nada compilado/publicado por enquanto).

Sem cadastro e sem senha: você digita seu email, vê quem está online
e clica para conversar. As mensagens chegam em tempo real via
**long-polling** (servidor segura a requisição e responde na hora em
que chega mensagem nova).

![Old.Chat](logo.svg)

## Rodar o servidor web

Requer apenas **Python 3** (sem dependências — só a biblioteca padrão):

```sh
python3 server.py
# http://localhost:8000
```

Na mesma rede Wi-Fi, o celular acessa `http://<IP-deste-PC>:8000`.

| Rota | Descrição |
|---|---|
| `/` | Tela de entrar com o email |
| `/chat?email=...` | Lista de pessoas online |
| `/conv?email=...&with=...` | Conversa com um contato |
| `/api/login`, `/api/heartbeat`, `/api/online` | API JSON de presença |
| `/api/messages?me=...&with=...&wait=1` | Mensagens (long-polling) |
| `/api/message` | Enviar mensagem (`from`, `to`, `text`) |
| `/OldChat.jar` / `/OldChat.jad` | App J2ME para instalação OTA |

Funciona sem JavaScript (formulários clássicos) e fica rápido com
JavaScript quando o navegador antigo suporta.

## App J2ME (BlackBerry/celular antigo)

No aparelho, abra o `OldChat.jar` (ou instale pelo navegador em
`http://<IP-do-PC>:8000/OldChat.jad`):

1. Digite **IP/host**, **porta** (`8000`) e escolha **http ou https**
2. Digite seu **email** e entre
3. Selecione um contato: balões estilo MSN, **Escrever** abre o campo
   de texto, setas rolam a conversa, atualiza em tempo real

IP, porta, protocolo e email ficam salvos no aparelho (RMS).

### Recompilar o `.jar`

```sh
cd j2me && sh build.sh   # usa um JDK 8 (bytecode Java 6) + stubs MIDP
```

Gera `j2me/OldChat.jar` + `j2me/OldChat.jad` (MIDP-2.0 / CLDC-1.1).

## Estrutura

```
server.py            servidor web + API (porta 8000, stdlib apenas)
logo.svg             logo (bolha verde, "Old.Chat")
j2me/
  OldChatMidlet.java telas de servidor/login/contatos + rede JSON
  ChatCanvas.java    tela de conversa (balões MSN, polling)
  stubs/             stubs MIDP só para compilar sem o Wireless Toolkit
  build.sh           build reprodutível do .jar/.jad
Android/             app Android 4.0+ (API 14): fontes, manifest, build.sh, Old.Chat.apk
macos/               cliente macOS universal (Intel+ARM): src/ (Swift + make_icon.py), build.sh, build_pkg.sh, OldChat.pkg
clients/ios/         ideia futura/protótipo iOS 4.2.1–10 (Obj-C/UIKit, armv7): src/, Resources/, Makefile, README.md
data/                criado em runtime (online.json, messages.json) — ignorado pelo git
```

## Notas de compatibilidade

- Feito para telas minúsculas, redes lentas e navegadores antigos:
  página única em coluna, CSS/JS embutidos, alvos de toque grandes.
- O servidor usa threads + timeout por conexão: um celular pendurado
  não trava os outros.
- Presença expira sozinha: quem fica 90s sem heartbeat sai da lista.

## App Android (`.apk`, Android 4.0+)

App nativo em Java (sem dependências), mesmo fluxo do J2ME:
IP/host + porta + http/https → email → contatos online → conversa MSN
em tempo real (long-polling). Requer **Android 4.0 (API 14) ou posterior**.

```sh
cd Android && sh build.sh   # gera Old.Chat.apk assinado (debug)
```

## App macOS (cliente, `.pkg`)

Cliente nativo em Swift/AppKit, **universal (Intel x86_64 + Apple Silicon arm64)**
para **macOS 13 ou posterior**, com o mesmo visual MSN verde/amarelo-claro do
Android e do J2ME. O app usa a logo atual do projeto (`logo.svg`) como
**ícone** (Dock/Finder) e como imagem na tela inicial.

> **Não é servidor:** o app para Mac é só o cliente. Ele conecta no servidor
> Old.Chat (`server.py`) rodando onde você quiser — neste Mac, em outro PC
> da rede local ou num provedor (Koyeb/Render). Sem servidor no ar, não há
> com quem conversar.

Fluxo (igual ao Android/J2ME):

1. Digite **servidor (IP/host)**, **porta** (`8000`) e escolha **http ou https**
2. Digite seu **email** e clique **Entrar** (sem senha)
3. Veja quem está **online** (a lista atualiza sozinha) e clique num contato
4. Converse em tempo real (balões estilo MSN, long-polling); Enter envia

Servidor, porta, protocolo e email ficam salvos e são reaproveitados
na próxima abertura.

### Instalar / abrir / remover

```sh
# instalar: dois cliques em macos/OldChat.pkg (instala /Applications/OldChat.app)
open /Applications/OldChat.app

# remover:
sudo pkgutil --forget com.felipecarvalho.oldchat
sudo rm -rf /Applications/OldChat.app
```

### Recompilar

Requer **Xcode Command Line Tools** (Swift) e **Python 3 com Pillow**
(só para gerar o ícone a partir do `logo.svg`):

```sh
cd macos && sh build.sh       # compila arm64 + x86_64, monta binário universal e o ícone
cd macos && sh build_pkg.sh   # gera macos/OldChat.pkg
```

O `build.sh` rasteriza `../logo.svg` com `qlmanage`, apara o fundo branco
com `src/make_icon.py`, monta `AppIcon.icns` via `iconutil` e copia
`logo.png` para dentro do app (tela inicial). O binário é **universal**
(`lipo` x86_64+arm64) e assinado de forma **ad-hoc** (sem certificado pago —
o Gatekeeper pode pedir “Abrir mesmo assim” na primeira vez).

Notas:

- Mínimo **macOS 13**: as libs de compatibilidade Swift do CLT são arm64-only
  e impedem gerar o binário Intel para macOS ≤ 12 nesta toolchain.
- O `Info.plist` libera **ATS** (rede local/carregamentos arbitrários) para
  o cliente poder falar **http** com o servidor na sua rede.

## Ideia futura: cliente iOS (iPhone antigo, iOS 4.2.1–10)

Por enquanto, o suporte para iPhone antigo é **só uma ideia para o futuro**:
há um protótipo em código-fonte em `clients/ios/` (Objective-C + UIKit,
visual **skeuomórfico estilo iOS 6**, logo do projeto, mesmo fluxo contra o
mesmo servidor), mas **nada foi compilado ou publicado para iPhone por
enquanto** — sem build, sem instalação e sem suporte ativo.

Se um dia for retomado, a ideia é um cliente leve de **iOS 4.2.1 (iPhone 3G)
até o iOS 10**, armv7 (com armv6 opcional para o 3G), sem ARC, sem
storyboards e sem Auto Layout. Detalhes do protótipo e das limitações em
[`clients/ios/README.md`](clients/ios/README.md). O iOS 11+ abandonou apps de
32 bits, então qualquer retomada seguiria até o iOS 10.

## Licença

Esse software **foi criado pela WatServices para uso te todos** caso de interesse sobre a Wat: **<https://watsite.loca.lt>**
> se falhar: <https://watsite.neocities.org/status>
