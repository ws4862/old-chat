# Old.Chat para iOS antigo (4.2.1 – 10.x)

Cliente nativo em **Objective-C + UIKit** para iPhones antigos, no mesmo
visual verde/amarelo-claro dos outros clientes — aqui em versão
**skeuomórfica estilo iOS 6** (botões com brilho, barra em degradê verde,
fundo de linho, bolhas de conversa com gradiente e rabinho). Usa o `logo.svg`
do projeto como ícone e na tela de login.

Ele é **só cliente**: conecta no servidor atual (`server.py`, porta 8000) —
neste Mac/PC da rede local ou no endereço público (Koyeb/Render). Nenhuma
mudança no servidor foi necessária: o protocolo é exatamente o mesmo do
Android, J2ME e macOS.

## Compatibilidade

**Deployment target: iOS 4.2.1.** Tudo que é usado existe desde o 4.2.1:
NSURLConnection assíncrono, `UITableView`, `UISegmentedControl`, blocos de
animação clássicos (`beginAnimations`), memória manual (MRC, sem ARC),
sem storyboards e sem Auto Layout (frames + autoresizing). O parser JSON é
próprio (`OCJson`) porque `NSJSONSerialization` só existe no iOS 5+.

| iOS | Aparelhos | Arquitetura | Observações |
|---|---|---|---|
| 4.2.1 | iPhone 3G | **armv6** (fat) | só com `make ipa ARMV6=1` e SDK iOS 6.1 (Xcode 4.6.3); 128 MB de RAM, sem multitarefa |
| 4.3 – 5.1 | iPhone 3GS, 4, 4S | armv7 | funciona direto |
| **6.x** | 3GS, 4, 4S, 5 | armv7 | **alvo principal** — o visual skeuomórfico é nativo desta época |
| 7.x – 9.x | 4S, 5, 5s, 6… | armv7 | roda; UIKit antigo segue funcionando |
| 10.x | 5 em diante | armv7 | última versão que executa apps de 32 bits |
| 11+ | — | — | **não roda**: o iOS 11 abandonou apps 32 bits (fora do escopo 4.2.1–10) |

iPad não é alvo (`UIDeviceFamily=1`), embora o binário armv7 também rode
nele em modo compatibilidade.

## Fluxo (igual aos outros clientes)

1. **Servidor**: IP/host, porta (`8000`) e `http`/`https` (segmentado)
2. **Email** (sem senha) → **Entrar** (`POST /api/login`)
3. **Contatos online** atualizados a cada 3s (`GET /api/online`);
   heartbeat de 10s (`POST /api/heartbeat`, presença expira em 90s no servidor)
4. **Conversa**: bolhas MSN com hora; mensagens chegam em tempo real por
   **long-polling** (`GET /api/messages?me=…&with=…&wait=1`, o servidor
   segura até 20s); Enter ou **Enviar** manda (`POST /api/message`)

Servidor, porta, protocolo e email ficam salvos (`NSUserDefaults`).

## Arquivos

```
src/main.m                      UIApplicationMain (pool manual, pre-ARC)
src/OCAppDelegate               janela, navegação, heartbeat global, logout
src/OCLoginViewController       servidor/porta/http-https/email + logo
src/OCContactsViewController    lista de online (grupo estilo iOS 6)
src/OCChatViewController        bolhas skeuomórficas + long-polling
src/OCApiClient                 NSURLConnection -> API JSON do servidor
src/OCJson                      parser/serializador JSON próprio (iOS 5-)
src/OCTheme                     tema skeuomórfico: gloss, linho, botões
Info.plist                      MinimumOSVersion 4.2.1, armv7, ícone
Resources/                      Icon.png/@2x, Default.png/@2x, logo.png
tools/make_icons.py             gera os PNGs do logo.svg (qlmanage+Pillow)
Makefile                        compila e gera o .ipa unsigned
```

## Gerar o `.ipa` SEM conta Apple Developer (unsigned)

### Qual Xcode usar?

O binário precisa ser **armv7** (e armv6 para o 3G). Os SDKs modernos só
têm bibliotecas arm64, então o Xcode for GUI atual **não** gera esse app.
As opções que funcionam:

- **Xcode 5.1.1** (OS X 10.9 Mavericks, SDK iOS 7.1) — **recomendado**:
  aceita deployment target 4.2.1, tem as libs armv7 e o clang da época.
  Ferramenta preferida para iPhone 3GS/4 (iOS 4.3–10). Roda numa VM (VMware/
  VirtualBox/QEMU) ou num Mac antigo.
- **Xcode 4.6.3** (OS X 10.8, SDK iOS 6.1) — necessário **somente** para a
  fat **armv6** do iPhone 3G (4.2.1).
- **Xcode 9.4.1** (último com libs armv7 no SDK) — funciona, mas o mínimo
  de deployment target dele é iOS 8.1; o `Makefile` força 4.2.1 no link,
  então prefira o 5.1.1 quando puder.

> Macs atuais (Apple Silicon/macOS recente) **não executam** esses Xcodes
> antigos diretamente. O caminho prático: VM com Mavericks (em Mac Intel)
> ou Mac antigo dedicado. O build em si é só `clang` + `lipo` + `zip`;
> a GUI do Xcode nunca é aberta.

### Compilar

```sh
cd clients/ios
make check-sdk        # mostra o SDK detectado (xcrun ou /Applications/Xcode*.app)
make ipa              # -> OldChat.ipa (armv7, unsigned)
make ipa ARMV6=1      # -> OldChat.ipa fat armv6+armv7 (iPhone 3G; SDK iOS 6.1)
make clean
```

Se houver vários Xcodes, force um SDK específico:

```sh
SDK_DIR=/Applications/Xcode511.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS7.1.sdk make ipa
```

O que o `Makefile` faz:

1. Compila cada `src/*.m` com
   `clang -arch armv7 -miphoneos-version-min=4.2.1 -isysroot <SDK>`
   (`-fno-objc-arc`: memória manual, compatível com o runtime antigo).
2. Linka com UIKit/Foundation/CoreGraphics/QuartzCore — **sem codesign**.
3. Monta `OldChat.app` (executável + `Info.plist` + PNGs + `PkgInfo`).
4. Zippa `Payload/OldChat.app` → **`OldChat.ipa` unsigned**: sem
   `_CodeSignature`, sem `embedded.mobileprovision`, sem certificado.
   É por isso que **não precisa de conta Apple Developer paga** — mas,
   em contrapartida, só instala em aparelho com jailbreak (abaixo).

### Regenerar ícones (se a logo mudar)

```sh
python3 tools/make_icons.py ../../logo.svg Resources
```

## Instalar no iPhone antigo (métodos para IPA unsigned)

Aparelhos em iOS 4.2.1–10 **não têm** AltStore/Sideloadly modernos
(exigem iOS 12+), e instalação sem jailbreak exige assinatura paga ou
perfil pessoal de 7 dias que os Xcodes antigos não geram. O caminho que
funciona para esta geração é **jailbreak + instalação local**:

1. **Jailbreak** do aparelho conforme o iOS:
   - iOS 4.2.1 (3G): greenpois0n/redsn0w (tethered conforme a versão da baseband)
   - iOS 5/6 (3GS/4/4S): redsn0w ou evasi0n
   - iOS 7–9: evasi0n7 / Pangu / Taig conforme o aparelho
   - iOS 10 (32 bits): h3lix/Yalu (tethered) no 5/5c
2. Pela loja do jailbreak (Cydia), instale o **AppSync** (pacote que
   permite instalar apps não assinados/LocalDev) e um instalador de
   `.ipa`, como **Filza** (navegador de arquivos) — ou transfira por USB/Wi-Fi.
3. **Instalar** (uma das formas):
   - **Filza**: copie `OldChat.ipa` para o aparelho e abra com Filza →
     instalar. Simples e funciona em todas as versões acima.
   - **USB (Mac/PC)**: `ideviceinstaller -i OldChat.ipa`
     (libimobiledevice; no jailbreak com AppSync ele aceita o unsigned).
   - **SSH**: `scp OldChat.ipa mobile@<IP>:/tmp/` e abra pelo Filza.
4. Abra o **Old.Chat**, coloque o IP do PC rodando `python3 server.py`
   na mesma rede Wi-Fi, porta `8000`, `http`, seu email e **Entrar**.

> Instalação OTA (`itms-services://`) **não** funciona com IPA unsigned,
> porque o iOS exige manifesto assinado para esse caminho. Use os métodos
> locais acima.

## Limitações conhecidas

- **iOS 11+ não executa** (32 bits removido pela Apple) — fora do escopo.
- **HTTPS antigo**: pilha TLS do iOS 4/5 é limitada (TLS 1.0); servidores
  modernos podem recusar. Na rede local use **http** (o padrão da tela).
  Não há ATS: apps ligados em SDKs antigos não são bloqueados em
  carregar http claro no iOS 9/10.
- **Sem push/background real**: no iPhone 3G (iOS 4.2) não há multitarefa;
  com a tela apagada o long-polling pausa e as mensagens chegam quando o
  app volta à frente (o servidor guarda o histórico da conversa).
- **Memória**: pensado para 128–512 MB de RAM — nada de imagens grandes
  em memória; a lista e as bolhas são leves de propósito.
- **Telas**: layouts para retrato 3,5" (iPhone 3G–4S) e 4" (5/5s/5c);
  em iPads o app roda ampliado em modo compatibilidade.
- **Ícone/launch**: PNGs clássicos 57/114 e `Default.png` 320×480/640×960
  (formato que o iOS 4–6 espera); retróspectiva, igual ao resto do projeto.

## Servidor

Sem mudanças: `python3 server.py` na raiz do repo (porta 8000, API JSON
`/api/login`, `/api/heartbeat`, `/api/online`, `/api/messages`,
`/api/message`). O cliente iOS reutiliza exatamente essa API, como o
Android, o J2ME e o macOS.
