# Notas de Publicação Web — GamePix e CrazyGames (RogueRPG)

> **Fonte:** Análise dos podcasts *Como aprovar o Rogue RPG na GamePix* e *Como lançar o RogueRPG na CrazyGames*  
> **Projeto:** RogueRPG (`2.0 Alpha`, Godot 4.6, `GL Compatibility`)  
> **Data:** 07/12/2026

---

## 1. Requisitos Técnicos Comuns (Godot 4.6 → HTML5 / Web)

### 1.1. Single-Thread Obrigatório (Bloqueador Crítico)
- Na exportação Web da Godot 4.6, **desativar `Thread Support` (`false`)**.
- **Motivo:** Multi-threading em WebAssembly depende de `SharedArrayBuffer`, que exige cabeçalhos HTTP restritivos (`COOP` / `COEP`). Como os jogos rodam em `<iframe>` dentro de portais parceiros, esses cabeçalhos não podem ser garantidos — causando tela preta e erro `Failed to fetch`.

### 1.2. Tamanho da Build (Orçamento de Dados)
- **Limite rígido:** `< 50 MB` (pacote inicial descompactado).
- **Meta para destaque Mobile (alto tráfego):** `< 20 MB`.
- **Situação atual:** ~35 MB (passa no básico, mas precisa de otimização).
- **Como reduzir:**
  - Compilar um **perfil/export template customizado** da Godot 4.6 removendo módulos não utilizados (física 3D extra, VR/XR, renderizadores não usados).
  - Configurar compressão **Brotli** (reduz drasticamente o `.wasm`, podendo cortar o download real pela metade ou mais).

### 1.3. Limpeza de Interface e Isolamento Web
- **Botão "Sair do Jogo" (`get_tree().quit()`):** Rejeição automática. Ocultar via código quando estiver na Web (`OS.has_feature("web")`).
- **Botão customizado de Tela Cheia (Fullscreen):** Remover/ocultar na Web (exigência destacada para CrazyGames), pois o portal fornece seu próprio botão na moldura; manter dois causa conflito de interface e quebra anúncios/menus sobrepostos.
- **Links externos e Analytics de terceiros:** Remover completamente (obrigatório na GamePix, que opera como ecossistema fechado e fornece dashboard próprio de retenção, sessão e receita). Nada de botões para Discord/redes sociais ou Google Analytics.

### 1.4. Áudio no iOS / WebKit
- O navegador do iOS bloqueia qualquer áudio disparado antes de uma interação física do usuário.
- **Ação:** Garantir que o áudio/trilha sonora só inicialize após o **primeiro clique ou toque** na tela.

### 1.5. Pontos Fortes Técnicos Já Presentes no Projeto
- Uso de **`GL Compatibility`** e **`MultiMesh`** nos cenários 3D garante compatibilidade ampla com WebGL e boa performance até em laptops mais antigos.
- Suporte completo a **Mouse e Teclado** (essencial para o público de desktop).

---

## 2. Game Design, Retenção e Onboarding (*Instant Gameplay*)

### 2.1. Reduzir Atrito Inicial (Problema Crítico)
- **Fluxo atual:** Menu → Criar Perfil → Escolher Classe → Rolar Dados → Lobby 3D → Iniciar Expedição.
- **Problema na Web:** Jogadores de navegador não têm "custo irrecuperável" e abandonam a aba nos primeiros 30 segundos se houver muitos cliques antes da ação.
- **Solução (*Instant Gameplay* — ação em < 10 segundos / 1 clique):**
  - Colocar um botão principal de **"Play Now" / "Jogar Agora"** que leve o jogador diretamente para a **primeira batalha tutorial** (com uma classe pré-definida ou aleatória), explicando a rolagem de dados durante o combate.
  - Apresentar a criação de perfil, escolha completa de classe e o Lobby 3D **após** a primeira vitória.

### 2.2. Pontos Fortes de Retenção do RogueRPG
- **Combate enxuto de 4 golpes:** Interface limpa e fácil de ler no navegador.
- **Rolagem de dados (`d4`–`d20`):** Cria tensão e nostalgia de RPG de mesa, favorecendo sessões longas.
- **Permadeath balanceado por Metaprogressão + "Último Suspiro":** O sacrifício de item transforma frustração em decisão estratégica, e preservar moedas/baú/upgrades evita que o jogador feche a aba por raiva.

---

## 3. Localização e Aculturação (Inglês Obrigatório)

- O idioma **inglês é obrigatório** como padrão em ambas as plataformas.
- **Regra de ouro:** Fazer **aculturação** (traduzir a função narrativa, o humor e a utilidade tática), **não tradução literal** das referências brasileiras.

| Item Original (PT-BR) | O que evitar (Literal) | Sugestões de Adaptação (EN) |
| :--- | :--- | :--- |
| **Havaiana de Pau** *(100% precisão / ignora esquiva)* | *Wooden Flip-Flop* / *Wooden Havaiana* | *La Chancla*, *Disciplinary Sandal*, *Grandma's Homing Slipper* |
| **Pingente do Dog Caramelo** *(distrai / causa sangramento)* | *Caramel Dog* | *Street Mascot*, *Stray Mutt Pendant* |
| **Paçoquita** *(dobra cura no Último Suspiro)* | *Paçoquita* | *Peanut Butter Crumb* |

> Aplicar o mesmo princípio para itens como *Cafezin*, *Conserva de Pimenta*, *Filtro de Barro*, etc., garantindo que o jogador internacional entenda o efeito e o humor instantaneamente.

---

## 4. Requisitos Específicos por Plataforma

### 4.1. GamePix
- **Isolamento total:** Zero links externos e zero analytics externos (métricas via dashboard da GamePix).
- **SDK da GamePix:**
  - **Áudio em anúncios (2º maior motivo de rejeição):** Escutar o evento `AdStarted` para **pausar o jogo e mutar totalmente o áudio**; retomar ao fim do anúncio.
  - **`updateScore`:** Enviar atualizações de pontuação.
  - **`Happy Moment`:** Disparar em picos de dopamina (ex.: derrotar chefes Elite como *Lobisomem Alfa* ou *Górgona*), ajudando o algoritmo da plataforma a escolher o melhor momento para exibir anúncios de recompensa.

### 4.2. CrazyGames
- **Funil de Aprovação em 2 Etapas:**
  1. **Basic Launch (7 a 21 dias):** Lançamento sem anúncios/monetização com tráfego real controlado para validar KPIs:
     - **Tempo médio de sessão:** `> 10 minutos`.
     - **Retenção Dia 1 (D1):** `10% a 15%`.
  2. **Full Launch:** Lançamento global com monetização ativa (só após aprovação no Basic Launch).
- **SDK da CrazyGames:**
  - **Ciclo de Gameplay:**
    - `gameplayStart`: disparar **apenas** quando o controle do personagem é liberado na masmorra (nunca no menu).
    - `gameplayStop`: disparar ao pausar o jogo ou ao entrar na tela de sacrifício do *Último Suspiro*.
  - **Anúncios (`adStarted` / `adFinished`):**
    - Em `adStarted`: congelar a engine (`get_tree().paused = true`) **e** mutar o `AudioServer`.
    - Em `adFinished`: despausar e restaurar o áudio.
  - **Cloud Save (`CrazyGames.data`):**
    - Substituir dependência exclusiva de cache local do navegador.
    - **Limite rigoroso:** Máximo de **1 MB** em **JSON**.
    - Salvar **apenas a metaprogressão essencial** (desbloqueios/compêndio, moedas, upgrades de mochila/acampamento, baú, conquistas) — evitar salvar dados efêmeros pesados da partida em andamento.
    - **Debounce:** Não salvar a cada golpe/turno (risco de bloqueio por spam); salvar apenas em marcos (ex.: fim de batalha/andar ou retorno ao Lobby).
  - **Rewarded Ads (Monetização Orgânica):**
    - Conectar ao **"Último Suspiro"** como opção **"Resgate de Loot"**: ao sofrer dano fatal, permitir assistir a um anúncio de 30s para **preservar o item equipado** (sem sacrificá-lo) e retornar com **30% de HP**.

---

## 5. Roteiro Priorizado de Implementação

### Prioridade 1 — Bloqueadores Técnicos (Pré-requisito Web)
- [ ] Desativar `Thread Support` na exportação Web da Godot 4.6.
- [ ] Ocultar botão **Sair do Jogo** (`get_tree().quit()`) e botão customizado de **Fullscreen** quando `OS.has_feature("web")`.
- [ ] Remover links externos e scripts de analytics de terceiros na build Web.
- [ ] Inicializar áudio somente após o primeiro clique/toque (compatibilidade iOS/WebKit).

### Prioridade 2 — Retenção, Localização e Peso da Build (Aprovação / Basic Launch)
- [ ] Implementar **Instant Gameplay**: botão *Play Now* levando direto para a 1ª batalha tutorial (< 10s), deixando perfil/Lobby 3D para depois da 1ª vitória.
- [ ] Traduzir e **aculturar** textos e itens brasileiros para o inglês.
- [ ] Reduzir build para `< 20 MB` (compressão Brotli + export template customizado sem módulos extras).

### Prioridade 3 — Integração de SDKs e Monetização (GamePix / Full Launch CrazyGames)
- [ ] Criar adaptador de SDK Web (GamePix / CrazyGames) com pausa total (`get_tree().paused = true`) + mute no `AudioServer` em `adStarted` e retomada em `adFinished`.
- [ ] **GamePix:** Integrar `updateScore` e `Happy Moment` nas vitórias contra chefes Elite.
- [ ] **CrazyGames:** Integrar `gameplayStart`/`gameplayStop`, Cloud Save JSON enxuto (`< 1 MB`, com debounce) e Rewarded Ad no *Último Suspiro* ("Resgate de Loot").
