# Old.Chat

Mensageiro retrô estilo MSN (verde + amarelo claro) para celulares antigos:
navegador web simples (HTML4, sem JavaScript obrigatório) e app J2ME
(MIDP-2.0/CLDC-1.1) para BlackBerry e celulares antigos.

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
macos/               cliente macOS universal (Intel+ARM): fontes Swift, build.sh, build_pkg.sh, OldChat.pkg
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

Cliente nativo **universal (Intel x86_64 + Apple Silicon arm64)**, macOS 13+,
mesmo visual MSN verde/amarelo claro do Android/J2ME. **Nao e servidor**:
ele conecta no servidor Old.Chat (o `server.py` continua rodando onde voce
quiser — PC, Koyeb etc.).

Fluxo (igual ao Android): IP/host + porta + http/https -> email ->
contatos online (tempo real) -> conversa com baloes MSN.

```sh
# instalar: dois cliques em macos/OldChat.pkg (instala /Applications/OldChat.app)
# remover: sudo pkgutil --forget com.felipecarvalho.oldchat && rm -rf /Applications/OldChat.app
```

Rebuild (requer Swift/Xcode Command Line Tools):

```sh
cd macos && sh build.sh       # swiftc arm64 + x86_64 -> lipo universal -> OldChat.app assinado (ad-hoc)
cd macos && sh build_pkg.sh   # gera macos/OldChat.pkg
```

Notas: minimo macOS 13 (as libs de compatibilidade Swift do CLT sao arm64-only e
impedem cross-compile Intel para macOS <= 12); ATS liberado no app para
conectar em servidor http na rede local.

## Licença

Uso livre para estudo e testes em hardware antigo. Divirta-se conversando
como em 2005. 💬
