# Relatório Completo do Projeto — RogueRPG (Base de Contexto para NotebookLM)

> **Versão documentada:** `2.0 Alpha` (branch `v2.0`)  
> **Engine:** Godot 4.6 (`4.6.3`, renderer `GL Compatibility`, física `Jolt Physics`)  
> **Gênero:** RPG Tático Roguelite por Turnos em 2.5D  
> **Data de referência:** 04/12/2026

---

## 1. Visão Geral e Identidade do Jogo

**RogueRPG** é um RPG tático roguelite por turnos em **2.5D** — combinando personagens em **pixel art / sprites 2D** dentro de **cenários tridimensionais (3D)** com câmera dinâmica, iluminação atmosférica, efeitos visuais (projéteis, cortes, auras de status) e entrada cinematográfica de chefes.

### Proposta Central (Tagline)
> *"Um RPG tático roguelite por turnos em 2.5D com rolagem de dados, 4 golpes estratégicos, inimigos Elite cinematográficos e morte permanente."*

### Pilares de Design
1. **Identidade de RPG de Mesa com Dados:** Atributos iniciais, evolução de nível, fuga em combate e o poder de itens/raridades utilizam rolagens de dados (`d4`, `d6`, `d10`, `d12`, `d20`).
2. **Combate Tático Enxuto (Estilo Pokémon — 4 Golpes):** Cada herói gerencia até 4 habilidades com usos limitados, equilibrando dano físico/mágico, buffs, debuffs, drenagem de vida e cura.
3. **Risco vs. Recompensa com Permadeath e "Último Suspiro":** Morrer apaga o personagem da expedição atual (nível, XP, mochila e equipamentos), mas o jogador pode **sacrificar itens equipados** ao chegar a 0 HP para sobreviver — e tudo que estiver guardado no **Baú (Estoque)**, além de moedas, expansões de mochila e conquistas, permanece salvo no perfil.
4. **Personalidade e Humor (Cultura Brasileira):** Além de itens clássicos de fantasia medieval, o catálogo de relíquias especiais traz referências icônicas da cultura brasileira (*Havaiana de Pau*, *Cafezin*, *Filtro de Barro*, *Pingente do Dog caramelo*, *Paçoquita*, *Guaraná*, *Geladinho* e *Conserva de pimenta*).
5. **Acessibilidade de Controle:** Jogável integralmente com **Mouse** ou **Teclado**, com detecção automática de entrada e ícones contextuais.

---

## 2. Ciclo Completo de Gameplay (Core Loop)

```text
Menu Inicial (Lobby 3D)
   └─► Criar ou Carregar Perfil (user://saves/)
        └─► Seleção de Classe (Guerreiro, Mago ou Yonkai)
             └─► Rolagem de Atributos nos Dados (com 1 rerrolagem geral)
                  └─► Lobby 3D (Cura total, Loja, Baú/Estoque, Equipamentos, Conquistas)
                       └─► Iniciar Expedição (Batalha 3D por Turnos)
                            ├─► Vitória ──► Moedas + XP (Level Up / Novo Golpe a cada 3 níveis) + Loot
                            │                  ├─► A cada 5 vitórias: Acampamento Seguro
                            │                  │     (Restaura usos de golpes; permite Avançar ou
                            │                  │      Retornar ao Lobby 100% seguro; avisa se há Elite à frente)
                            │                  └─► Próximo Encontro (Normal ou Inimigo Elite)
                            ├─► Fuga (d20 ≥ 10; custa 30% das moedas e 1 item da mochila) ──► Lobby 3D
                            └─► HP chega a 0
                                 ├─► Tem item equipado? ──► Modal "Último Suspiro" (Sacrifício)
                                 │     └─► Sacrifica 1 item ──► Recupera HP e continua lutando
                                 └─► Sem itens ou desiste ──► PERMADEATH
                                       (Perde herói, nível, XP, mochila e equipados;
                                        mantém moedas, Baú/Estoque, expansões e Conquistas)
                                       └─► Retorna à Seleção de Classe
```

---

## 3. Classes Jogáveis e Habilidades

O jogo possui **3 classes jogáveis**, cada uma com **4 golpes iniciais** e **5 golpes desbloqueáveis** (oferecidos a cada 3 níveis: níveis `3, 6, 9, 12, 15`, permitindo substituir um dos 4 slots ativos).

### Resumo das Classes

| Classe | ID | Atributo Principal | Estilo | HP Base | ATQ Base | DEF Base | Dados de Atributos |
| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :--- |
| **Guerreiro** | `Warrior` | Força (`strength`) | Corpo a corpo (Físico) | 8 | 2 | 1 | FOR `d10`, INT `d4`, FÉ `d4` |
| **Mago** | `Mage` | Inteligência (`intelligence`) | Longo alcance (Mágico / Fogo) | 6 | 2 | 0 | FOR `d4`, INT `d10` |
| **Yonkai** *(Clérigo / Kitsune)* | `Yonkai` | Fé (`faith`) | Longo alcance (Mágico / Espiritual) | 8 | 3 | 2 | FOR `d4`, FÉ `d10` |

### Golpes por Classe

#### Guerreiro (`Warrior`)
- **Iniciais (4):**
  - *Corte Rápido*: dano `1.0x`, precisão `100%`, usos ilimitados.
  - *Golpe Pesado*: dano `1.5x + 1`, precisão `80%`, `4` usos.
  - *Postura Firme*: buff de Defesa, precisão `100%`, `4` usos.
  - *Grito de Guerra*: buff de Força, precisão `100%`, `3` usos.
- **Desbloqueáveis (5):**
  - *Quebra-Escudo*: dano `0.9x` + debuff de Defesa, precisão `95%`, `4` usos.
  - *Golpe Giratório*: dano `1.25x + 1`, precisão `90%`, `4` usos.
  - *Investida Brutal*: dano `1.35x`, precisão `85%`, `3` usos.
  - *Fôlego de Combate*: cura (`0.35x + 4`) + buff de Defesa, precisão `100%`, `2` usos.
  - *Lâmina Executora*: dano `2.0x + 2`, precisão `75%`, `2` usos.

#### Mago (`Mage`)
- **Iniciais (4):**
  - *Raio de Fogo*: dano `1.0x`, precisão `100%`, usos ilimitados.
  - *Bola de Fogo*: dano `1.55x + 1`, precisão `80%`, `4` usos.
  - *Foco Arcano*: buff de Inteligência, precisão `100%`, `3` usos.
  - *Chama Rápida*: dano `0.85x + 2`, `5` usos.
- **Desbloqueáveis (5):**
  - *Centelha Ofuscante*: dano `0.8x` + debuff de Ataque, precisão `95%`, `4` usos.
  - *Lança Incandescente*: dano `1.3x + 1`, precisão `90%`, `4` usos.
  - *Sobrecarga Ígnea*: buff de Inteligência, precisão `100%`, `2` usos.
  - *Rajada de Brasas*: dano `1.15x + 3`, precisão `90%`, `3` usos.
  - *Meteoro Arcano*: dano `2.1x + 2`, precisão `75%`, `2` usos.

#### Yonkai / Clérigo (`Cleric.tres` / `Yonkai`)
- **Iniciais (4):**
  - *Orbe Espiritual*: ataque mágico base, usos ilimitados.
  - *Chama Sagrada*: dano `1.45x + 1`, precisão `85%`, `4` usos.
  - *Luz Curativa*: cura (`0.5x + 4`), precisão `100%`, `3` usos.
  - *Bênção Espiritual*: buff de Fé, precisão `100%`, `3` usos.
- **Desbloqueáveis (5):**
  - *Maldição da Raposa*: debuff de Ataque, precisão `95%`, `4` usos.
  - *Fogo Fátuo*: drenagem de vida (`drain`), precisão `95%`, `3` usos.
  - *Véu Protetor*: buff de Defesa, precisão `100%`, `3` usos.
  - *Julgamento Celeste*: dano `1.5x + 2`, precisão `90%`, `3` usos.
  - *Despertar Espiritual*: cura forte (`0.8x + 6`) + buff de Fé, precisão `100%`, `1` uso.

---

## 4. Regras e Mecânicas de Combate

### Fórmulas de Atributos
- **Atributos Primários:** Força (`strength`), Inteligência (`intelligence`), Fé (`faith`) e Agilidade (`agility`).
- **Ataque:** `base_attack + atributo_principal + bônus de equipamentos/buffs`.
- **Defesa Física:** `base_defense + floor(agility / 2) + bônus`.
- **Defesa Mágica (`magic_defense`):** reduz dano de ataques mágicos (Mago, Yonkai e ataques mágicos/à distância de certos inimigos).
- **HP Máximo:** `base_hp + strength + bônus de equipamentos`.

### Cálculo de Dano e Crítico (Marble Bag)
- **Dano Base:** `max(1, round((ataque + bônus_tipo) * multiplicador) + bônus_fixo - defesa_efetiva)`.
- **Penetração de Defesa:** Habilidades e equipamentos (como o *Machado Quebra-Escudos*) podem ignorar parte da defesa alvo (até 85% via equipamentos / 100% combinado com habilidades).
- **Crítico por "Marble Bag" (`CombatComponent`):**
  - Em vez de RNG puro, o jogo usa um saco embaralhado de **20 bolinhas** (`crit_bag_size = 20`), contendo por padrão **4 bolinhas críticas** (`20%`).
  - Agilidade adiciona até `+3` bolinhas (`floor(agility / 5)`), e equipamentos podem somar mais bolinhas.
  - Quando a bolinha crítica é sorteada, o dano recebe multiplicador **`1.5x`** (com garantia mínima de ganho real sobre o dano base). Quando o saco esvazia, ele é reabastecido e embaralhado.
- **Auras de Status:** Buffs exibem contorno luminoso contínuo ao redor do personagem; Debuffs exibem contorno fissurado/descendente, com cor indicando o atributo afetado.
- **Fuga em Combate:** Exige rolagem de **`d20 ≥ 10`**. Em caso de sucesso, retorna ao Lobby perdendo **30% das moedas** (arredondado para baixo) e **1 item aleatório da mochila**. Em caso de falha, perde o turno. No **Acampamento Seguro**, retornar ao Lobby é 100% gratuito e sem risco.

---

## 5. Sistema de Itens, Raridades com Dados e Traços (Sacrifício)

### 5.1. Raridades e Dados Atrelados (`ItemCatalog`)
Todos os consumíveis e equipamentos possuem uma raridade que define cor na UI, poder, preço, chance de aparição e o **dado atrelado**:

| Raridade | Dado Atrelado | Peso na Loja / Loot | Faixa de Preço (Moedas) |
| :--- | :---: | :---: | :---: |
| **Comum** | `1d4` | 55% | 4 – 8 |
| **Raro** | `1d6` | 28% | 10 – 16 |
| **Épico** | `1d12` | 13% | 20 – 30 |
| **Lendário** | `1d20` | 4% | 38 – 55 |

- **Proporção de Drops em Combate (Loot):** **65%** consumíveis (poções/elixires) e **35%** equipamentos. Inimigos Elite garantem raridade mínima **Rara**.
- **Proporção na Loja:** **35%** consumíveis e **65%** equipamentos.
- **Mochila:** Capacidade inicial de `3` espaços (`2 + backpack_level`), expansível via drops raros/melhorias de perfil. Poções não são desperdiçadas se o jogador estiver com vida cheia.

### 5.2. Consumíveis
- **Poções de Vida:** Curam valor base da raridade + rolagem do dado (`Comum: 1–3 + 1d4`, `Raro: 3–7 + 1d6`, `Épico: 8–10 + 1d12`, `Lendário: 10–20 + 1d20`).
- **Elixires:** Aplicam buff temporário de atributo (principal ou Agilidade) por 2–4 turnos + bônus pontual com o dado atrelado (`+1dX` de dano no próximo ataque ou escudo).

### 5.3. Equipamentos (3 Slots Fixos: 1 Defesa, 1 Ataque, 1 Especial)
O catálogo atual conta com **27 itens equipáveis**, todos com bônus passivos escalados por raridade e efeito ativo/reativo com o dado atrelado:

- **Defesa (7 itens):** *Gibão de Couro Reforçado*, *Cota de Malha do Guarda*, *Manto das Runas Antigas*, *Capa do Viajante Sombrio*, *Peitoral do Colosso*, *Escudo do Bastião Sagrado*, *Veste da Neblina Arcana*.
- **Ataque (7 itens):** *Espada Longa do Veterano*, *Machado Quebra-Escudos*, *Arco Longo de Caça*, *Cajado das Brasas Arcanas*, *Cetro da Fé Luminosa*, *Adaga da Víbora*, *Lâmina do Equilíbrio*.
- **Especial — Clássicos de RPG (5 itens):** *Anel das Brasas* (Queimadura), *Colar do Inverno Eterno* (Frio), *Amuleto do Vampiro* (Roubo de Vida), *Orbe da Tempestade* (Raio que ignora defesa), *Talismã do Trevo Negro* (Crítico + Moedas).
- **Especial — Cultura Brasileira (8 itens):**
  - *Geladinho* (dano de Gelo, debuff de precisão e cura refrescante no início da luta)
  - *Havaiana de Pau* (**Precisão 100% garantida** + debuff de defesa e impacto)
  - *Conserva de pimenta* (Queimadura garantida no 1º golpe + buff de ataque)
  - *Cafezin* (Agilidade, dano extra no 1º turno e chance de ataque bônus rápido)
  - *Filtro de Barro* (chance de imunidade a debuffs + cura ao vencer combate)
  - *Pingente do Dog caramelo* (chance por turno de morder a canela do inimigo e distraí-lo)
  - *Paçoquita* (+HP Máximo, escudo inicial e **dobra o dado de cura se sacrificada no Último Suspiro**)
  - *Guaraná* (+Ataque e dano bônus quando abaixo de 50% de HP)

### 5.4. Mecânica de "Traços" (Último Suspiro / Sacrifício)
Quando o jogador sofre dano fatal (HP chega a `0`) e possui **1 a 3 itens equipados**:
1. O combate entra imediatamente em `Phase.SACRIFICE` (pausando turnos, ataques duplos, dano refletido e atalhos).
2. O jogador escolhe **1 item equipado para sacrificar (deletar permanentemente)** e sobreviver, ou pode optar por desistir (Permadeath).
3. O dano excedente (overkill) é anulado e o herói recupera HP conforme a raridade do item sacrificado:
   - **Comum:** `20% HP Máx + 1d4`
   - **Raro:** `30% HP Máx + 1d6`
   - **Épico:** `40% HP Máx + 1d12`
   - **Lendário:** `50% HP Máx + 1d20` *(dobrado no dado se for Paçoquita)*

---

## 6. Bestiário: Inimigos Normais e Chefes Elite

Os inimigos escalam com o nível do jogador (`rolled_value = (level - 1) * 2`, com bônus adicional para Elites). A fórmula de vida usa `hp_scale = 2` para inimigos normais e `hp_scale = 4` para Elites.

### Inimigos Normais (Pool Ativo da Floresta)
| Inimigo | Variantes | HP Base | ATQ Base | DEF Base | Estilo / Golpes |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Minotauro** | 2 (`Minotaur`, `Minotaur3`) | 28 | 7 | 3 | *Machadada*, *Investida de Chifres*, *Esmagar Armadura* (-DEF), *Rugido Bestial* (+ATQ) |
| **Sátiro** | 3 (`Satyr`, `Satyr2`, `Satyr3`) | 20 | 7 | 4 | *Estocada Ágil*, *Corte Traiçoeiro*, *Canção Perturbadora* (debuff), *Passo da Floresta* (+AGI) |
| **Esqueleto Arqueiro** | 1 (`skeleton_archer`) | 18 | 8 | 3 | *Flecha Comum*, *Tiro Carregado*, *Flecha Enfraquecedora* (-DEF), *Olho Firme* (+ATQ) |

*(Existem recursos legados de Esqueleto, Sombra Sombria e Golem de Pedra no repositório, mas o pool ativo da Batalha 3D usa as criaturas acima.)*

### Inimigos Elite (Encontros Cinematográficos)
Após o primeiro acampamento seguro, encontros Elite são sorteados periodicamente (`ELITE_SPAWN_CHANCE = 0.38`, respeitando intervalo mínimo de respiro), sempre precedidos por um **Acampamento Seguro com aviso do Elite à frente** e apresentados com câmera/animação cinematográfica exclusiva:

| Elite | HP Base | ATQ Base | DEF Base | XP | Mecânica Exclusiva (Traço Elite) |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Lobisomem Alfa** (`elite_werewolf`) | 88 | 9 | 4 | 32 | **Lua Sangrenta:** entra em fúria abaixo de 50% HP e desfere **ataques duplos** periódicos. Possui mordida com drenagem de vida. |
| **Górgona** (`elite_gorgon`) | 96 | 8 | 6 | 35 | **Olhar Petrificante:** acumula cargas de Petrificação no jogador (ao atingir `3/3`, paralisa e faz perder turno). **Contra-jogada:** usar Cura, Buff ou Poção limpa 1 carga. |
| **Yamabushi Tengu** (`elite_yamabushi_tengu`) | 92 | 9 | 5 | 34 | **Posturas da Montanha:** alterna entre **Tempestade** (`+25%` dano) e **Guarda** (`-50%` dano recebido e **reflete 30%** do dano de volta ao jogador). |
| **Karasu Tengu** (`elite_karasu_tengu`) | 82 | 10 | 4 | 36 | **Sombra das Asas Negras:** entra nas sombras preparando emboscada (*Investida Sombria*). **Contra-jogada:** usar Buff/Cura para antecipar a emboscada (deixando-o exposto) ou golpe de `100%` precisão / debuff para tirá-lo das sombras. |

---

## 7. Progressão, Persistência e Conquistas

### Progressão da Run
- **XP para subir de nível:** `30 + 15 × (nível_atual - 1)` (excedente de XP é preservado).
- **Ao subir de nível:** acrescenta `+1d4` em todos os 4 atributos; nos níveis múltiplos de 3 (`3, 6, 9, 12, 15`), oferece escolha de um novo golpe desbloqueável.
- **Moedas por vitória:** `2 a 4` + bônus de nível (`até +3`).

### Permadeath vs. Meta-Progressão de Perfil
| Dado | Sobrevive ao Permadeath? | Onde é salvo |
| :--- | :---: | :--- |
| Personagem ativo, Classe, Atributos, Nível, XP | **Não** (apagado imediatamente) | Run ativa no perfil |
| Itens Equipados (3 slots) e Itens da Mochila | **Não** (perdidos na morte) | Run ativa no perfil |
| **Moedas** | **Sim** | Perfil (`profile_data`) |
| **Baú / Estoque (`stash_items`)** | **Sim** | Perfil (`profile_data`) |
| **Expansão de Mochila (`backpack_level`)** | **Sim** | Perfil (`profile_data`) |
| **Conquistas e Elites Derrotados** | **Sim** | Perfil (`profile_data`) |

### Sistema de Conquistas (`AchievementManager`)
- **5 conquistas implementadas:** 1 para cada um dos 4 Inimigos Elite derrotados + a conquista meta **Lenda dos Elites** (derrotar todos).
- **Feedback:** Toast animado com som no canto superior direito durante a batalha + registro no histórico + consulta no **Painel de Conquistas** no Lobby (`CONQUISTAS (X / Y)`).
- **Arquitetura extensível:** Baseada em `AchievementData` (`.tres`) + lista explícita `ACHIEVEMENT_PATHS` (compatível com `.pck` exportados).

### Sistema de Salvamento (`SaveManager`)
- Perfis armazenados em `user://saves/` (fora do repositório Git).
- Validação rigorosa antes de carregar, migração automática de chaves antigas (`backpack` → `backpack_level`, `stash` → `stash_items`) e **gravação atômica** (escreve em arquivo temporário e renomeia) para evitar corrupção.
- A morte do personagem é salva **antes** da animação de morte.

---

## 8. Controles, Interface e Configurações

O jogo suporta **Mouse** e **Teclado** de forma nativa (`KeyboardNav` global):
- **Navegação geral:** Setas (`↑ ↓ ← →`), `Enter` / `Espaço` (confirmar/avançar intro de Elite), `Esc` (voltar / abrir menu de pausa e configurações durante a batalha).
- **Atalhos no Lobby:** `R` (Iniciar Batalha), `E` (Estoque/Loja), `C` (Conquistas), `G` (Configurações).
- **Atalhos em Batalha:** `A` (Ataques / Avançar no Acampamento), `1`–`4` (usar golpes diretamente), `I` (Mochila/Itens), `F` (Fugir / Retornar ao Lobby), `H` (Histórico de combate).
- **Diagnóstico:** `F7` alterna um contador global de **FPS** (overlay na camada `128`) em qualquer cena.
- **Configurações Visuais (`user://visual_settings.cfg`):** Ajuste de Gamma, Contraste, Saturação, Brilho, Vinheta, além de toggles de desempenho para **Movimento das árvores** (`foliage_sway_enabled`) e **Pós-processamento (cores)**, e botão **"Sair do jogo"** acessível via `ESC`.

---

## 9. Arquitetura Técnica, Qualidade e Performance (Godot 4.6)

### Autoloads (Singletons Globais)
1. `GameState` — estado da run em memória, configurações visuais e overlay de FPS (`F7`).
2. `SaveManager` — gerenciamento, validação, migração e persistência atômica de perfis.
3. `AchievementManager` — catálogo e avaliação de conquistas permanentes.
4. `AudioManager` — controle de trilhas sonoras e efeitos sonoros.
5. `SceneTransition` — transições suaves entre Lobby e Batalha.
6. `KeyboardNav` — navegação unificada por teclado e exibição dinâmica de dicas de tecla.

### Organização de Pastas Principais
- `Scenes/3D/`: Fluxo principal atual (`lobby_3d.tscn`, `battle_scene_3d.tscn`, `battle_controller_3d.gd`, atores 3D, VFX de projétil/slash, props e `foliage_batcher.gd`).
- `Scenes/battle/`: Interface compartilhada de batalha (`battle_ui.gd`, `level_up_panel.gd`). *(Cenas 2D antigas em `Scenes/run/` e `BattleScene.tscn` são legadas.)*
- `Scripts/Components/`: `stats_component.gd`, `combat_component.gd`, `health_component.gd`, `equipment_effects.gd`, `dice_roller.gd`.
- `Scripts/resources/`: `ClassData`, `EnemyData`, `AttackData`, `ItemData`, `ItemCatalog`, `AchievementData`, `ProgressionRules` e arquivos `.tres`.
- `Scripts/ui/`: `achievements_panel.gd`, `inventory_panel.gd`, `item_card.gd`, `class_card.gd`, `post_process_sync.gd`.
- `Tests/`: Suíte de testes automatizados headless (`res://Tests/run_tests.tscn`).

### Otimizações de Desempenho (v2.0 Alpha)
Para rodar com fluidez em hardware modesto (notebooks Linux e Web):
- **Renderer `GL Compatibility`** configurado em Windows, Linux e Mobile.
- **MultiMesh Batching (`foliage_batcher.gd`):** Agrupa ~300 `Sprite3D` de árvores, copas e arbustos da cena de batalha em poucos `MultiMeshInstance3D`.
- **Sombras Otimizadas:** `cast_shadow = 0` na vegetação 2D, `directional_shadow_mode = 0` (Orthogonal, 1 único passe) e mapa de sombra `1024px`.
- **Material do Chão:** Remoção de `heightmap_enabled` para reduzir custo de fragment shader.
- **Toggles de Shaders:** Possibilidade de desligar vento nas árvores e pós-processamento nas Configurações.

### Testes e Builds
- **Qualidade:** Suíte headless (`res://Tests/run_tests.tscn`) passando com **`98 checks, 0 failures`** (cobrindo regras de combate, saves, migração, conquistas, sacrifício, loot e fluxos de cena).
- **Plataformas Exportadas:**
  - **Web** (publicada no itch.io).
  - **Windows**.
  - **Linux (`x86_64`)** em `build/linux/` (`TurnTatics.x86_64`, `TurnTatics.pck`, script `.sh` e atalho `.desktop`), com atualização simplificada via substituição do `.pck`.

---

## 10. Estado Atual e Roadmap (Próximos Passos)

1. **Validação em Campo da v2.0 Alpha:** Testar o novo `TurnTatics.pck` no Linux (medindo ganho de FPS via `F7`) e validar em runs reais o balanceamento dos inimigos buffados, a proporção `65%/35%` de loot e os novos ícones 64×64 de itens.
2. **Economia e Expansão de Mochila:** Implementar compra direta de espaços extras de mochila (`backpack_level`) com moedas na loja, definindo preço e limite máximo.
3. **Objetivo de Expedição e Condição de Vitória:** Definir um arco final / meta de vitória para a expedição além da sobrevivência infinita e caça aos Elites.
4. **Expansão de Conquistas e Recompensas:** Adicionar novas categorias (nível atingido, moedas, vitórias consecutivas) e possíveis recompensas em moedas/itens ao desbloquear conquistas.
5. **Adaptação Futura para Android:** Botão touch para menu de pausa, suporte a *safe area*, ocultação automática de hints de teclado no mobile, trava em orientação *landscape*, compressão de texturas `ETC2/ASTC` e preset de exportação Android.
