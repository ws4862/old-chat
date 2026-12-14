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
macos/               instalador macOS (.pkg) + scripts de build (PyInstaller arm64)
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

## App macOS (`.pkg`)

Instalador nativo para macOS Apple Silicon (arm64) — o `.pkg` instala
`OldChat.app` em `/Applications`. Ao abrir, o servidor sobe na porta 8000;
basta abrir o navegador em `http://localhost:8000`.

```sh
# baixar macos/OldChat.pkg e dar dois cliques (instalação normal)
# remover: sudo pkgutil --forget com.felipecarvalho.oldchat && rm -rf /Applications/OldChat.app
```

Rebuild:

```sh
cd macos && sh build.sh    # gera dist/OldChat.app via PyInstaller
cd .. && sh macos/build_pkg.sh   # gera macos/OldChat.pkg
```

> Build atual é arm64 (Apple Silicon). Para Intel seria necessário um
> runner x86-64 separado — o `.pkg` segue a mesma estrutura, basta
> recompilar em máquina Intel.

## Licença

Uso livre para estudo e testes em hardware antigo. Divirta-se conversando
como em 2005. 💬
