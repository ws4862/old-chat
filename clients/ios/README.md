# Old.Chat para iOS antigo — ideia para o futuro

Por enquanto, isto é **só uma ideia para o futuro**: um protótipo em código
**Objective-C + UIKit**, no mesmo visual verde/amarelo-claro dos outros
clientes — aqui em versão **skeuomórfica estilo iOS 6** (botões com brilho,
barra em degradê verde, fundo de linho, bolhas de conversa com gradiente).
Usa o `logo.svg` do projeto como ícone e na tela de login.

Nada foi compilado, gerado ou testado em iPhone por enquanto. O código fica
guardado como base de estudo para, um dia, retomar um cliente leve para
iPhone antigo — sem promessa de prazo nem de suporte. Ele é só cliente:
conectaria no servidor atual (`server.py`, porta 8000), sem mudança no
servidor, usando o mesmo protocolo do Android, J2ME e macOS.

## Se um dia for retomado: compatibilidade pensada

**Deployment target: iOS 4.2.1.** Tudo que o protótipo usa existe desde o
4.2.1: `NSURLConnection` assíncrono, `UITableView`, `UISegmentedControl`,
blocos de animação clássicos (`beginAnimations`), memória manual (MRC, sem
ARC), sem storyboards e sem Auto Layout (frames + autoresizing). O parser
JSON é próprio (`OCJson`) porque `NSJSONSerialization` só existe no iOS 5+.

| iOS | Aparelhos | Arquitetura | Observações |
|---|---|---|---|
| 4.2.1 | iPhone 3G | **armv6** (fat) | só seria viável com toolchain bem antiga (SDK iOS 6.1 / Xcode 4.6.3); 128 MB de RAM, sem multitarefa |
| 4.3 – 5.1 | iPhone 3GS, 4, 4S | armv7 | pensado para funcionar direto |
| **6.x** | 3GS, 4, 4S, 5 | armv7 | **foco** — o visual skeuomórfico é nativo desta época |
| 7.x – 9.x | 4S, 5, 5s, 6… | armv7 | UIKit antigo seguiria funcionando |
| 10.x | 5 em diante | armv7 | última versão que executa apps de 32 bits |
| 11+ | — | — | **não rodaria**: o iOS 11 abandonou apps 32 bits (fora do escopo 4.2.1–10) |

iPad não seria alvo (`UIDeviceFamily=1`), embora um binário armv7 também
rode nele em modo compatibilidade.

## Fluxo (igual aos outros clientes)

1. **Servidor**: IP/host, porta (`8000`) e `http`/`https` (segmentado)
2. **Email** (sem senha) → **Entrar** (`POST /api/login`)
3. **Contatos online** atualizados a cada 3s (`GET /api/online`);
   heartbeat de 10s (`POST /api/heartbeat`, presença expira em 90s no servidor)
4. **Conversa**: bolhas MSN com hora; mensagens em tempo real por
   **long-polling** (`GET /api/messages?me=…&with=…&wait=1`, o servidor
   segura até 20s); Enter ou **Enviar** manda (`POST /api/message`)

Servidor, porta, protocolo e email ficariam salvos (`NSUserDefaults`).

## Arquivos do protótipo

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
Makefile                        montagem antiga do bundle (sem uso por enquanto)
```

## Estado atual

- **Só ideia/protótipo:** nenhuma compilação para iPhone por enquanto,
  nenhum artefato gerado ou publicado, nenhum teste em aparelho real.
- Toolchains antigas (como Xcode 5.1.1 / SDK iOS 7.1) ficam só como nota de
  estudo para uma retomada futura: na época, seria preciso decidir de novo
  como compilar, assinar e instalar em aparelho antigo.
- Sem suporte ativo: web, J2ME, Android e macOS seguem sendo os clientes
  mantidos do projeto.

## Limitações conhecidas (do protótipo)

- **iOS 11+ não executa** (32 bits removido pela Apple) — fora do escopo.
- **HTTPS antigo**: a pilha TLS do iOS 4/5 é limitada (TLS 1.0); servidores
  modernos podem recusar. Na rede local o desenho era usar **http**.
- **Sem push/background real**: no iPhone 3G (iOS 4.2) não há multitarefa;
  com a tela apagada o long-polling pausa e as mensagens chegam quando o
  app volta à frente (o servidor guarda o histórico da conversa).
- **Memória**: pensado para 128–512 MB de RAM — nada de imagens grandes em
  memória; a lista e as bolhas são leves de propósito.
- **Telas**: layouts para retrato 3,5" (iPhone 3G–4S) e 4" (5/5s/5c);
  em iPads rodaria ampliado em modo compatibilidade.
- **Ícone/launch**: PNGs clássicos 57/114 e `Default.png` 320×480/640×960
  (formato que o iOS 4–6 espera); retróspectiva, igual ao resto do projeto.

## Servidor

Sem mudanças: `python3 server.py` na raiz do repo (porta 8000, API JSON
`/api/login`, `/api/heartbeat`, `/api/online`, `/api/messages`,
`/api/message`). O protótipo iOS reutiliza exatamente essa API, como o
Android, o J2ME e o macOS.
