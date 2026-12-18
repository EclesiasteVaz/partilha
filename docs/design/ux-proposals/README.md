# Propostas Visuais de UI & UX — Partilha

> **Nota de contexto:** A pesquisa automática no browser (`moco.ao` e `Tidy`) foi interrompida pelo utilizador antes da conclusão; por isso, esta direção visual assenta em princípios gerais de design editorial e utilitário minimalista de alta precisão (respiro generoso, tipografia confiante, superfícies calmas, um acento principal disciplinado, cartões de cantos amplos e feedback claro de estado), sem replicar qualquer produto específico. Caso queira afinar algum detalhe com base em capturas específicas de `moco.ao` ou `Tidy`, podemos ajustar diretamente sobre estas pranchas.
>
> **Âmbito:** Este diretório contém **apenas propostas visuais e de fluxo em SVG** — nenhuma alteração foi feita ao código Dart, ao tema ou à arquitetura (`AGENTS.md §2.1`). Todas as alterações ao design system, rotas iniciais ou funcionalidades fora do MVP requerem aprovação explícita.

---

## 1. Diagnóstico do UX Atual

Da análise direta dos ecrãs e rotas atuais (`lib/core/routing/app_route.dart`, `lib/features/*/presentation/*_screen.dart` e `lib/core/theme/`), os principais problemas de experiência e interface são:

1. **Ecrã inicial invertido (`/` aponta para Definições):**
   - `SettingsScreen` (`AppRoute.settings = '/'`) é o ecrã de arranque. O utilizador abre uma app de partilha de ficheiros e vê um formulário de texto *"Device name"* com um botão *Save* e dois botões tonais secundários (*Send files* / *Receive files*) escondidos por baixo.
   - A ação principal de quem abre a app ("Quero enviar" ou "Quero receber") fica subordinada à edição do nome.

2. **Falta de hierarquia e clareza na entrada:**
   - Os botões *Send files* e *Receive files* usam o mesmo peso visual (`FilledButton.tonal` em `Wrap`), sem diferenciar intenções, sem estado de visibilidade do dispositivo e sem contexto visual imediato.

3. **Exposição prematura de detalhes técnicos (`IP:porta`):**
   - `DiscoveryScreen`, `ShowQrScreen` e `TransferScreen` mostram `${address}:${port}` (ex.: `192.168.1.42:54321`) logo abaixo do nome do dispositivo. Para a maioria das pessoas isto cria ruído visual e desconfiança ("o que são estes números?"), quando o código e o próprio comentário em `discovery_screen.dart` reconhecem que o endereço não é identidade. Deve ficar recolhido num detalhe técnico opcional ou apenas em diagnóstico.

4. **Fluxo de emparelhamento fragmentado no envio:**
   - Em `DiscoveryScreen`, o utilizador seleciona um dispositivo por mDNS e entra em `TransferScreen`, onde já pode escolher ficheiros — mas o botão *Send* permanece desativado até reparar no botão secundário *Scan QR Code to Pair* lá em baixo. A exigência de emparelhar por QR não é comunicada antes nem integrada de forma fluida no momento de ligação.

5. **Ecrã de transferência sobrecarregado (`TransferScreen`):**
   - Mistura no mesmo ecrã: cartão de destino, erro global, lista de ficheiros prontos a enviar, `Divider`, fila de transferências em curso, botão *Add more files*, botão *Send* e ainda *Scan QR Code to Pair*.
   - Não existe um **ecrã dedicado de resultado** (sucesso total ou parcial), obrigando o utilizador a interpretar chips individuais na fila.

6. **Ecrã de receção empilhado (`ShowQrScreen`):**
   - Empilha verticalmente: título, código QR numa caixa branca rígida (`Colors.white` em fundo escuro, alto contraste brusco), nome + IP:porta, badge de estado (com `Colors.green` hard-coded fora dos tokens), card de ficheiro a chegar (sem velocidade nem tempo restante) e lista de ficheiros já recebidos. Quando a receção começa, o QR gigante continua a ocupar o topo todo.

7. **Estados visuais pobres e inconsistência linguística:**
   - Estados como *à procura*, *vazio*, *erro* e *parado* usam layouts genéricos centrados com um `CircularProgressIndicator` ou ícone solto.
   - Os chips de estado na fila (`_StatusChip`) usam todos o mesmo fundo cinzento (`surfaceMuted`) sem distinção por forma/ícone/cor semântica (`AGENTS.md §84` exige que não dependa só da cor, mas hoje não tem nem ícone nem hierarquia).
   - Uso de `Colors.green` hard-coded em `ShowQrScreen` e `TransferScreen` em vez dos tokens `AppColors.success`.
   - Textos misturados em inglês com capitalização inconsistente (`"Receive Files"` vs `"Send files"`).

---

## 2. Princípios de Design Propostos

- **Intenção primeiro, configuração depois:** Abrir o Partilha coloca imediatamente duas decisões claras à frente: **Enviar** e **Receber**, com a identidade do dispositivo visível como um chip discreto e editável.
- **Um foco por momento:** Separar claramente *Preparar envio* (escolher destino + ficheiros), *Transferência em curso* (fila viva) e *Resultado* (resumo acionável). Na receção, quando os ficheiros começam a chegar, o foco passa do QR/radar para o progresso real dos ficheiros.
- **Calma técnica & confiança física:** Substituir a sensação "neon agressiva" por uma estética de instrumento de precisão — superfícies profundas e silenciosas, tipografia ampla para nomes de dispositivos e ficheiros, números tabulares alinhados para bytes, velocidade e tempo restante.
- **Acessibilidade sem concessões (`AGENTS.md §50, §84`):** Alvos mínimos de `48dp`, contraste WCAG AA+, e **todos os estados comunicados por ícone + texto + forma**, nunca apenas por cor ou brilho.
- **Fidelidade rigorosa ao MVP:** Sem histórico persistente, sem lista de dispositivos guardados, sem envio de pastas e sem execução em segundo plano. Ideias que ultrapassam o MVP estão isoladas na prancha `30-exploracao-alem-mvp.svg`.

---

## 3. Nova Linguagem Visual Proposta (Evolução do Design System)

A proposta evolui os tokens atuais de `AppColors`, `AppSpacing`, `AppRadii` e `AppTextStyles` mantendo a identidade escura/ciano-magenta do Partilha, mas refinando saturações, contrastes e proporções.

### Paleta — Modo Escuro ("Obsidiana Silenciosa", padrão)

| Token | Atual | Proposto | Função |
|---|---|---|---|
| `surface` | `#0B0B12` | `#0A0B10` | Fundo principal profundo, sem preto puro |
| `surfaceElevated` *(novo)* | — | `#12141D` | Cartões primários, barras e folhas |
| `surfaceMuted` | `#16161F` | `#1A1D28` | Chips, campos de texto, faixas de progresso |
| `outline` | `#2A2A38` | `#252836` | Contorno subtil de cartões |
| `outlineStrong` | `#6B6B85` | `#4E536B` | Bordas de foco e botões secundários |
| `onSurface` | `#F0F0F5` | `#F4F5F8` | Texto e ícones principais |
| `onSurfaceMuted` | `#A0A0B0` | `#9499B0` | Metadados, legendas e subtítulos |
| `primary` | `#22D3EE` | `#38BDF8` *(ou `#22D3EE` suavizado)* | Ação principal ("Enviar", ligado, progresso) |
| `onPrimary` | `#04141A` | `#04131C` | Conteúdo sobre `primary` |
| `secondary` | `#FF2D95` | `#F43F8E` | Acento editorial / modo Receber / destaque pontual |
| `success` | `#7CFFB2` | `#34D399` | Transferência concluída / emparelhado |
| `warning` | `#FFA300` | `#FBBF24` | A tentar novamente (retry 1–3) / atenção |
| `danger` | `#FF4D6D` | `#FB7185` | Erro / espaço insuficiente / cancelar |

### Paleta — Modo Claro ("Papel Técnico", alternativa)

- `surface`: `#F7F8FA` · `surfaceElevated`: `#FFFFFF` · `surfaceMuted`: `#ECEEF3`
- `onSurface`: `#11131B` · `onSurfaceMuted`: `#5A6075` · `outline`: `#DCE0EA`
- `primary`: `#0284C7` · `secondary`: `#DB2777` · `success`: `#059669` · `warning`: `#D97706` · `danger`: `#E11D48`

### Tipografia, Espaçamento, Raios e Movimento

- **Família base:** `Inter`, `SF Pro Display` (macOS), `system-ui`, `sans-serif` com `tabular-nums` para tamanhos, velocidades e percentagens.
- **Escala:** Display Hero `36/42` (Bold) · Título Ecrã `26/32` (SemiBold) · Secção `18/24` (SemiBold) · Cartão `16/22` (SemiBold) · Corpo `14/20` (Regular) · Meta `12/16` (Medium) · Mono `12/16`.
- **Raios mais generosos:** `8px` (chips/badges) · `14px` (botões/inputs) · `20px` (cartões de lista) · `28px` (cartões hero Enviar/Receber e caixas QR) · `999px` (pílulas).
- **Movimento (motion):**
  - *Radar de descoberta / receção:* anéis concêntricos com expansão lenta (`2.4s`, ease-out) que desaceleram e param assim que há ligação ou transferência ativa (respeitando `MediaQuery.disableAnimations`).
  - *Transições de estado:* cross-fade + deslize curto (`12px`, `220ms cubic-bezier(0.2, 0.8, 0.2, 1)`).
  - *Barras de progresso:* interpolação linear contínua ligada aos bytes reais transferidos.

---

## 4. Índice das Pranchas SVG

### Linguagem & Fundamentos
- [`00-design-language.svg`](00-design-language.svg) — Paletas claro/escuro, escala tipográfica, botões, cartão de dispositivo, itens de fila e chips de estado.

### Ecrãs Mobile (Android — `390×844`)
- [`01-inicio.svg`](01-inicio.svg) — Novo ecrã inicial: identidade do dispositivo no topo + duas ações hero **Enviar** e **Receber**.
- [`02-primeira-utilizacao-nome.svg`](02-primeira-utilizacao-nome.svg) — Primeira utilização para definir o nome do dispositivo.
- [`03-receber-visivel.svg`](03-receber-visivel.svg) — Modo Receber visível: radar ativo + QR integrado + "À espera de ficheiros…".
- [`04-receber-a-receber.svg`](04-receber-a-receber.svg) — Modo Receber durante a receção: ficheiro em curso (bytes, MB/s), lista recebida em `Transferências` e QR recolhido.
- [`05-enviar-procurar.svg`](05-enviar-procurar.svg) — Descoberta de dispositivos nos 4 estados: *a procurar*, *encontrados*, *vazio* e *erro*.
- [`06-ler-qr.svg`](06-ler-qr.svg) — Leitor de QR: moldura de leitura, estado *a validar ligação* e estado *falhou*.
- [`07-escolher-ficheiros.svg`](07-escolher-ficheiros.svg) — Destino confirmado + seleção de ficheiros individuais, total em bytes e CTA **Enviar agora**.
- [`08-transferencia-em-curso.svg`](08-transferencia-em-curso.svg) — Fila em curso: concluído, a transferir (%/MB/s/tempo), a tentar de novo (`2/3`), falhou e em fila + Cancelar.
- [`09-resultado.svg`](09-resultado.svg) — Ecrã de resultado final: sucesso total e sucesso parcial com falhas isoladas.
- [`10-erros.svg`](10-erros.svg) — Estados de erro críticos: espaço insuficiente no destino, permissão negada e ligação perdida (com ações claras).
- [`11-definicoes.svg`](11-definicoes.svg) — Definições focadas: nome do dispositivo, pasta de destino (só leitura no MVP) e identidade técnica recolhida.

### Desktop (macOS — `1280×800`)
- [`12-macos-enviar.svg`](12-macos-enviar.svg) — Janela macOS para o fluxo Enviar (barra lateral de dispositivos próximos + área de ficheiros e fila).
- [`13-macos-receber.svg`](13-macos-receber.svg) — Janela macOS para o fluxo Receber (painel esquerdo com visibilidade/QR + painel direito de receção em direto).

### Fluxos & Exploração
- [`20-fluxo-enviar.svg`](20-fluxo-enviar.svg) — Mapa completo do fluxo Enviar (incluindo ramo QR, validação de espaço, fila, retry e erros).
- [`21-fluxo-receber.svg`](21-fluxo-receber.svg) — Mapa completo do fluxo Receber (anúncio mDNS + QR, verificação de armazenamento, receção progressiva, conflitos de nome).
- [`30-exploracao-alem-mvp.svg`](30-exploracao-alem-mvp.svg) — **Exploração — requer aprovação:** ideias fora do MVP atual (arrastar e largar no macOS, envio para múltiplos destinos, janela rápida na barra de menus, partilha de pastas).

---

## 5. Estado de Implementação

### Implementado no código Flutter
- **Tokens e componentes (`lib/core/theme/`):** paleta `AppColors.neonDark` atualizada (`#0A0B10`, `#151824`, `#262A3A`, `#6B7190`, `#F4F5F8`, `#9AA0B8`, `#38BDF8`, `#04131C`, `#F43F8E`, `#1D0512`, `glow` `#38BDF8`), raios `AppRadii` (`14/20/28`), novos ícones em `AppIcons` (`wifi`, `radar`, `shield`, `camera`, `openExternal`) e widget partilhado `StatusBadge` (ícone + texto obrigatório).
- **Navegação e ecrã inicial (`lib/core/routing/`, `lib/features/home/`):** `AppRoute.home` (`/`) como rota raiz com `HomeScreen` (**Enviar** / **Receber**, identidade do dispositivo e acesso a **Definições** em `/settings`).
- **Ecrãs e fluxos em português:** `SettingsScreen`, `DiscoveryScreen` (tocar num dispositivo abre `ScanQrScreen` antes de escolher ficheiros), `ScanQrScreen` (moldura de cantos e `errorBuilder`), `ShowQrScreen` (QR colapsável durante receção e lista de ficheiros recebidos) e `TransferScreen` (vistas distintas de configuração, fila em curso e resultado final), sem exposição de `IP:porta` nem cores hard-coded fora dos tokens.

### Deferido / fora de âmbito desta entrega
- **Prancha `02-primeira-utilizacao-nome.svg`:** exigiria nova persistência de estado "nome já definido".
- **Seletor de tema claro/escuro nas Definições:** exigiria persistência da preferência de tema.
- **Botão «Tentar os que falharam» no ecrã de resultado:** exigiria um novo caso de uso/ação no controlador.
- **Layouts desktop macOS com barra lateral (`12-macos-enviar.svg`, `13-macos-receber.svg`):** mantido o layout responsivo com `ConstrainedBox(maxContentWidth)`.
- **Prancha `30-exploracao-alem-mvp.svg`:** fora do MVP atual.
- **Mensagens `Failure.userMessage` em `lib/core/errors/failure.dart`:** permanecem em inglês (follow-up separado).
