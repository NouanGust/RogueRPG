# Plano de Adequação Web — GamePix e CrazyGames (RogueRPG)

> **Baseado em:** [NOTAS_PUBLICACAO_WEB_GAMEPIX_CRAZYGAMES.md](NOTAS_PUBLICACAO_WEB_GAMEPIX_CRAZYGAMES.md) + auditoria direta do repositório  
> **Versão alvo:** `2.0 Alpha` → `2.0 Web Release`  
> **Data:** 07/12/2026

---

## 0. Diagnóstico Atual do Repositório (Auditoria)

### O que já está em conformidade
- **`variant/thread_support=false`** já está desativado no preset Web em `export_presets.cfg`.
- **Renderizador `GL Compatibility`** e **`MultiMesh`** (`Scenes/3D/Scripts/foliage_batcher.gd`) já estão ativos.
- **Sem botões customizados de Fullscreen** e **sem links externos (`OS.shell_open`)** nos scripts atuais.

### Problemas reais identificados no código/build
1. **Tamanho crítico da build Web (`~112 MB` descompactado):**
   - `build/web/index.pck`: **77,94 MB** (causado por `export_filter="all_resources"` empacotando GIFs não usados como `Free Part 1-5.gif` [~8,7 MB], pastas `16x16`/`32x32` de ícones, `battleTheme.wav` sem compressão, sprites grandes em `Assets/Images` e `Docs/`).
   - `build/web/index.wasm`: **34,10 MB**.
   - `vram_texture_compression/for_mobile=false` no preset Web.
2. **Botões "Sair do Jogo" (`get_tree().quit()`) ativos na Web:**
   - `Scenes/3D/Scripts/title_menu_ui.gd` (linha 12 — `QuitButton`).
   - `settings_scene.gd` (linhas 18, 44, 99 — `QuitGame`).
3. **Áudio disparado antes da interação do usuário (bloqueio iOS/WebKit):**
   - `Scenes/3D/Scripts/lobby_3d.gd` (linha 53) chama `AudioManager.play_menu_music()` no `_ready()`.
4. **Onboarding longo (alto atrito inicial):**
   - Fluxo atual exige 5+ telas/etapas até o primeiro turno de combate.
5. **Ausência de internacionalização (i18n / Inglês):**
   - `project.godot` não possui traduções configuradas; textos e itens culturais (`Scripts/resources/item_catalog.gd`) estão hardcoded em PT-BR.
6. **Ausência de integração com SDKs Web, Cloud Save JSON e Rewarded Ads:**
   - `SaveManager` usa `FileAccess.store_var` binário local (`user://saves/*.save`), sem serialização JSON ou debounce para `CrazyGames.data`.
   - Não existe camada de SDK (`JavaScriptBridge`) para pausa/mute em anúncios, `gameplayStart`/`gameplayStop`, `Happy Moment` ou "Resgate de Loot" no *Último Suspiro*.

---

## Fase 1 — Bloqueadores Técnicos e Conformidade Web (Prioridade Crítica)

**Objetivo:** Eliminar qualquer motivo de rejeição automática na triagem técnica.

1. **Ocultar botões de saída na Web**
   - `Scenes/3D/Scripts/title_menu_ui.gd`: ocultar `$MarginContainer/ButtonsVBox/QuitButton` quando `OS.has_feature("web")`.
   - `settings_scene.gd`: ocultar `quit_button` (`QuitGame`) quando `OS.has_feature("web")`.
2. **Desbloqueio seguro de áudio para iOS / WebKit**
   - `Scripts/globals/audio_manager.gd`: adicionar flag `_web_audio_unlocked := not OS.has_feature("web")`.
   - Se `play_menu_music()` for chamado antes do desbloqueio, armazenar a intenção (`_pending_menu_music = true`) e iniciar a música no `_input(event)` assim que ocorrer o primeiro clique, toque (`InputEventMouseButton` / `InputEventScreenTouch`) ou tecla (`InputEventKey`).
3. **Ajustes imediatos em `export_presets.cfg`**
   - Manter `variant/thread_support=false`.
   - Ativar `vram_texture_compression/for_mobile=true`.
   - Definir `progressive_web_app/ensure_cross_origin_isolation_headers=false` (evita conflitos de cabeçalho em `<iframe>`).

---

## Fase 2 — Dieta da Build Web (`112 MB` → `< 20 MB`)

**Objetivo:** Passar com folga do limite de 50 MB e atingir a meta `< 20 MB` para destaque mobile.

1. **Limpeza do `index.pck` (alvo: de `77,94 MB` para `< 8–10 MB`)**
   - Em `export_presets.cfg` (preset Web), expandir `exclude_filter` para remover tudo que não vai a jogo:
     - `Docs/*`, `*.gif`, `Assets/2D/Itens/Separated Files/16x16/*`, `Assets/2D/Itens/Separated Files/32x32/*`, `export_templates/*`, `combat_debug.*`, `preview_ui.*`, `Gargon.tres` (se não usado).
   - Avaliar migração para `export_filter="scenes"` com `include_filter` explícito para os `.tres` carregados dinamicamente (`Scripts/resources/*.tres`, `Scripts/resources/Attacks/*.tres`).
   - **Compressão de assets pesados:**
     - Converter `Assets/Music/battleTheme.wav` (1,48 MB) e `Assets/Music/UI_choose.wav` (0,60 MB) para `.ogg` ou `.mp3`.
     - Redimensionar e importar com compressão Lossy/VRAM os maiores PNGs (`golem_pedra.png`, `esqueleto.png`, `sombra.png`, `Painterly Sky BGs (191).png`, `Painterly Sky BGs (158).png`).
     - Limpar arquivos não referenciados dentro de `Assets/2D/` (hoje `21,99 MB`).
2. **Redução do `index.wasm` (alvo: `< 10 MB` transferido)**
   - Configurar compressão **Brotli** (`.wasm.br` / `.pck.br`) no pacote final / servidor.
   - *(Opcional/Recomendado)* Compilar **export template Web customizado** da Godot 4.6 desativando módulos não usados (XR/OpenXR, física 2D/3D excedente, navegação, multiplayer, etc.) usando um `.gdbuild` profile.

---

## Fase 3 — Onboarding *Instant Gameplay* (Retenção e Basic Launch)

**Objetivo:** Levar o jogador ao primeiro turno de combate em **1 clique / < 10 segundos** para bater os KPIs da CrazyGames (`> 10 min` de sessão e `10–15%` D1) e melhorar retenção na GamePix.

1. **Botão principal "Jogar Agora / Play Now"**
   - `Scenes/3D/Scripts/title_menu_ui.gd` + cena do `TitleMenuUI`: adicionar botão primário destacado (`PlayNowButton`) no topo.
   - Se já existir um perfil com run ativa, continua direto; se for primeira visita, inicia o modo *Quick Start*.
2. **Fluxo *Quick Start* sem atrito**
   - `Scenes/3D/Scripts/lobby_3d.gd` + `Scripts/controllers/game_state.gd` + `Scripts/globals/save_manager.gd`:
     - Criar automaticamente um perfil padrão (ex.: `"Hero"` / `"Aventureiro"`) sem pedir digitação inicial.
     - Pré-selecionar uma classe inicial equilibrada (ex.: Guerreiro) com atributos rolados automaticamente e entrar direto na **1ª batalha tutorial** (um encontro introdutório curto que ensina os 4 golpes e a rolagem de dados durante o combate).
     - Após vencer a 1ª batalha, levar ao Lobby 3D apresentando Baú, Loja, troca/criação de personagem e escolha de classe completa.
   - Manter os botões de **Novo Jogo / Carregar Perfil** acessíveis para quem quiser personalizar desde o início.

---

## Fase 4 — Localização (i18n) e Aculturação para Inglês

**Objetivo:** Atender à obrigatoriedade do inglês em ambas as plataformas preservando o humor do jogo.

1. **Infraestrutura de tradução na Godot**
   - Criar `Assets/Localization/translations.csv` (colunas `keys`, `en`, `pt_BR`) e registrar em `project.godot` (`[internationalization]`).
   - Definir idioma automático no boot: na Web, priorizar `en` (ou detectar `OS.get_locale()` com fallback `en`); adicionar seletor de idioma (`English` / `Português`) em `settings_scene.gd`.
2. **Extração de strings de UI e combate**
   - Substituir textos fixos por `tr("CHAVE")` em: `title_menu_ui.gd`, `lobby_3d.gd`, `settings_scene.gd`, `Scenes/battle/battle_ui.gd`, `Scenes/3D/battle_controller_3d.gd`, `Scenes/run/shop.gd`, `save_ui.gd`, `achievements_panel`.
3. **Aculturação do catálogo de itens (`Scripts/resources/item_catalog.gd`)**
   - Adaptar os 8 itens de cultura brasileira pelo conceito universal + função tática:
     - `havaiana_de_pau` → *"Grandma's Homing Slipper"* ou *"La Chancla"*
     - `dog_caramelo` → *"Stray Mutt Pendant"*
     - `pacoquita` → *"Peanut Butter Crumb"*
     - `cafezin` → *"Espresso Shot"*
     - `conserva_pimenta` → *"Fiery Pepper Jar"*
     - `filtro_barro` → *"Clay Water Filter"*
     - `geladinho` → *"Frosty Ice Pop"*
     - `guarana` → *"Amazon Energy Berry"*
   - Traduzir nomes e descrições de `ClassData`, `AttackData`, `EnemyData` e `AchievementData`.

---

## Fase 5 — Integração de SDKs (GamePix & CrazyGames), Cloud Save e Monetização

**Objetivo:** Preparar o jogo para monetização limpa, sem rejeições de áudio/pausa, com progresso seguro na nuvem.

1. **Autoload unificado `WebPlatformSDK` (`Scripts/globals/web_platform_sdk.gd`)**
   - Registrar em `project.godot` como Autoload.
   - Detectar plataforma via `JavaScriptBridge` (quando `OS.has_feature("web")`):
     - Provedor `gamepix` (via `window.GamePix`).
     - Provedor `crazygames` (via `window.CrazyGames.SDK`).
     - Provedor `none` (fallback seguro para Desktop, Itch.io e testes automatizados).
   - Criar **dois presets Web** em `export_presets.cfg` (`Web - GamePix` e `Web - CrazyGames`), cada um com seu `html/head_include` carregando o script oficial da respectiva plataforma.
2. **Congelamento total e mute durante anúncios (Obrigatório em ambos)**
   - Nos callbacks `adStarted` / `adFinished` (e `adError`):
     - Ao iniciar anúncio: guardar estado atual de `get_tree().paused` e mute do bus `Master`, aplicar `get_tree().paused = true` e `AudioServer.set_bus_mute(master_bus, true)`.
     - Ao finalizar anúncio: restaurar estado anterior.
   - Garantir que `WebPlatformSDK` tenha `process_mode = PROCESS_MODE_ALWAYS` para continuar recebendo callbacks mesmo com a árvore pausada.
3. **Eventos de ciclo de vida e engajamento**
   - `Scenes/3D/battle_controller_3d.gd`:
     - Chamar `WebPlatformSDK.gameplay_start()` ao liberar o controle do jogador na batalha.
     - Chamar `WebPlatformSDK.gameplay_stop()` ao pausar, entrar em `Phase.SACRIFICE`, terminar batalha ou voltar ao Lobby.
     - Ao derrotar um inimigo Elite: chamar `WebPlatformSDK.happy_moment()` (GamePix) e `WebPlatformSDK.update_score(score)`.
   - `Scenes/3D/Scripts/lobby_3d.gd` / `settings_scene.gd`: garantir `gameplay_stop()` no menu e telas de configuração.
4. **Cloud Save JSON com Debounce (`Scripts/globals/save_manager.gd`)**
   - Adicionar métodos `export_profile_json() -> String` e `import_profile_json(json_str: String) -> bool` reaproveitando `_valid_profile_data()`.
   - Garantir payload enxuto (`< 1 MB` — o dicionário atual ocupa apenas alguns KB) contendo a metaprogressão essencial.
   - Quando `WebPlatformSDK` suportar Cloud Save (`CrazyGames.data`), sincronizar com **debounce** (ex.: intervalo mínimo de 5 segundos e disparo apenas em marcos: fim de batalha, compra/baú no Lobby, desbloqueio de conquista).
5. **Rewarded Ad orgânico no *Último Suspiro* ("Resgate de Loot")**
   - `Scenes/battle/battle_ui.gd` (`show_sacrifice_modal`) + `Scenes/3D/battle_controller_3d.gd`:
     - Quando `WebPlatformSDK.has_rewarded_ads()` for verdadeiro, exibir um botão extra no modal de sacrifício: **"Resgate de Loot (Assistir Anúncio)"**.
     - Ao clicar: chamar `WebPlatformSDK.show_rewarded_ad()` → em caso de recompensa confirmada, encerrar `Phase.SACRIFICE` **sem destruir nenhum item equipado** e curar **30% do HP máximo** do jogador.

---

## Fase 6 — Testes e Checklist de Validação Pré-Envio

1. **Testes automatizados (`Tests/run_tests.gd`)**
   - Adicionar testes para:
     - Serialização/desserialização JSON no `SaveManager` + validação de tamanho `< 1 MB`.
     - `WebPlatformSDK` em modo fallback (não quebra Desktop nem testes headless) e comportamento de pausa/mute ao simular `adStarted`/`adFinished`.
     - Resgate de Loot no `Phase.SACRIFICE` (recupera 30% HP preservando equipamentos).
     - Presença das traduções `en` para todos os IDs de `ItemCatalog.get_all_base_ids()`.
2. **Validação prática no navegador**
   - Exportar build Web e medir tamanho final (`index.pck` + `index.wasm` descompactado e em Brotli).
   - Testar rodando dentro de um `<iframe>` local **sem** cabeçalhos `COOP`/`COEP` (simulando portais parceiros).
   - Verificar console do navegador (zero erros de `Failed to fetch`, zero erros de áudio bloqueado no carregamento, zero botões mortos).
   - Testar tempo do clique inicial até o 1º turno de combate (`< 10 segundos`).
