# Proposta de Localização e Aculturação — Fase 4 (EN / PT-BR)

> **Status:** Aprovado e implementado (Opção A para todos os itens culturais, Opção B para `pacoquita` / *Sweet Peanut Treat*)  
> **Objetivo:** Preparar o RogueRPG para GamePix e CrazyGames com suporte completo a **Inglês (`en`)** e **Português (`pt_BR`)**, preservando o humor e a clareza tática para o público internacional.

---

## 1. Arquitetura Técnica Proposta (i18n na Godot 4.6)

- **Tabela centralizada:** `Assets/Localization/translations.csv` (colunas `keys`, `en`, `pt_BR`) registrada em `project.godot` (`[internationalization]`).
- **Idioma automático no boot:**
  - Na **Web** (`OS.has_feature("web")`): se `OS.get_locale()` começar com `pt`, inicia em `pt_BR`; caso contrário, inicia em `en` (padrão obrigatório dos portais internacionais).
  - No **Desktop**: respeita o idioma salvo em `user://visual_settings.cfg` (ou idioma do sistema).
- **Seletor de idioma:** Botão/dropdown **Idioma / Language (`English` / `Português`)** em `SettingsScene.tscn` (`settings_scene.gd`), com limpeza automática do cache de `ItemCatalog` ao alternar.
- **Escopo de cobertura:** UI completa (TitleMenu, Lobby 3D, Batalha, Loja, Baú, Conquistas, Configurações, Onboarding *Play Now*), 29 itens do `ItemCatalog`, 3 classes, 12 inimigos/elites, 5 conquistas e golpes.

---

## 2. Itens de Cultura Brasileira e Piadas (Para Aprovação)

Abaixo estão os **8 itens especiais de cultura brasileira** em `Scripts/resources/item_catalog.gd`, com duas opções de aculturação para cada um (evitando traduções literais que perdem a graça fora do Brasil):

### 1) `havaiana_de_pau` — **Havaiana de Pau**
- **PT-BR atual:** *"Acerto Teleguiado (100% precisão) e +X Ataque. Em ataque à distância ou crítico, -2 Def e +1dY."*
- **Opção A (Meme universal — Recomendada):** **La Chancla**
  - *"Heat-Seeking Strike (100% accuracy) & +X ATK. On ranged or crit hits, -2 DEF & +1dY."*
- **Opção B (Humor familiar global):** **Grandma's Homing Slipper**
  - *"Guided Strike (100% accuracy) & +X ATK. On ranged or crit hits, -2 DEF & +1dY."*

### 2) `dog_caramelo` — **Pingente do Dog caramelo**
- **PT-BR atual:** *"Todo turno X% de chance do Caramelo morder a canela: +1dY de dano e -1 Ataque inimigo."*
- **Opção A (Recomendada):** **Stray Mutt Pendant**
  - *"Every turn, X% chance the good boy bites their ankle: +1dY DMG & -1 enemy ATK."*
- **Opção B:** **Street Mascot Charm**
  - *"Every turn, X% chance the neighborhood stray nips their shins: +1dY DMG & -1 enemy ATK."*

### 3) `pacoquita` — **Paçoquita**
- **PT-BR atual:** *"+X HP Máx e começa com 1dY Escudo. Se sacrificada como Traço, recupera o DOBRO do dado!"*
- **Opção A (Recomendada):** **Peanut Butter Crumb**
  - *"+X Max HP & starts with 1dY Shield. If sacrificed on Last Breath, heals DOUBLE the dice roll!"*
- **Opção B:** **Sweet Peanut Treat**
  - *"+X Max HP & starts with 1dY Shield. Too good to waste: heals DOUBLE if sacrificed on Last Breath!"*

### 4) `cafezin` — **Cafezin**
- **PT-BR atual:** *"+X Agilidade e +Y% dano no 1º turno. Ao iniciar luta, rola 1dZ: metade alta dá golpe rápido!"*
- **Opção A (Recomendada):** **Espresso Shot**
  - *"+X Agility & +Y% 1st-turn DMG. At battle start, roll 1dZ: high roll triggers a quick strike!"*
- **Opção B:** **Double Espresso**
  - *"+X Agility & +Y% 1st-turn DMG. Pure caffeine rush: roll high on 1dZ at start for a free quick strike!"*

### 5) `conserva_pimenta` — **Conserva de pimenta**
- **PT-BR atual:** *"+X Dano. 1º golpe aplica Ardência (1dY fogo por 2 turnos) e te dá +2 Ataque."*
- **Opção A (Recomendada):** **Fiery Pepper Jar**
  - *"+X DMG. 1st hit inflicts Spice Burn (1dY fire for 2 turns) & grants +2 ATK."*
- **Opção B:** **Grandpa's Hot Sauce**
  - *"+X DMG. 1st hit inflicts Heartburn (1dY fire for 2 turns) & grants +2 ATK."*

### 6) `filtro_barro` — **Filtro de Barro**
- **PT-BR atual:** *"X% de chance de ignorar debuffs inimigos. Água fresquinha cura 1dY HP ao vencer."*
- **Opção A (Recomendada):** **Clay Water Filter**
  - *"X% chance to shrug off enemy debuffs. Crisp cold water heals 1dY HP after victory."*
- **Opção B:** **Terracotta Purifier**
  - *"X% chance to resist enemy debuffs. Refreshing sip heals 1dY HP after victory."*

### 7) `geladinho` — **Geladinho**
- **PT-BR atual:** *"Refresca no início da luta (+1dX HP). Y% de causar +1dX de gelo e -15% precisão inimiga."*
- **Opção A (Recomendada):** **Frosty Ice Pop**
  - *"Refreshes at battle start (+1dX HP). Y% chance for +1dX frost DMG & -15% enemy accuracy."*
- **Opção B:** **Brain-Freeze Pop**
  - *"Cools you down at battle start (+1dX HP). Y% chance for +1dX frost DMG & -15% enemy accuracy."*

### 8) `guarana` — **Guaraná**
- **PT-BR atual:** *"Abaixo de 50% HP: +X Ataque e seus golpes somam +1dY de gás extra!"*
- **Opção A (Recomendada — mantém o nome icônico):** **Guarana Fizz**
  - *"Below 50% HP: +X ATK & your attacks burst with +1dY extra fizz!"*
- **Opção B:** **Amazon Energy Berry**
  - *"Below 50% HP: +X ATK & your attacks surge with +1dY bonus DMG!"*

---

## 3. Termos-Chave de Gameplay, Classes, Elites e Conquistas

### Termos centrais de UI e Mecânicas
| PT-BR | Inglês (EN) |
| :--- | :--- |
| **JOGAR AGORA** | **PLAY NOW** |
| **Último Suspiro** | **Last Breath** |
| **Traços Equipados** | **Equipped Traits** |
| **Acampamento Seguro** | **Safe Camp** |
| **Baú / Estoque** | **Stash** |
| **Mochila** | **Backpack** |
| **Comum / Raro / Épico / Lendário** | **Common / Rare / Epic / Legendary** |

### Classes
| PT-BR | Inglês (EN) |
| :--- | :--- |
| Guerreiro | **Warrior** |
| Mago | **Mage** |
| Yonkai | **Yonkai** *(mantém identidade)* |

### Inimigos Elite e Epítetos
| PT-BR | Inglês (EN) |
| :--- | :--- |
| Lobisomem Alfa — *Besta da Lua Sangrenta* | **Alpha Werewolf** — *Beast of the Blood Moon* |
| Górgona — *Olhar da Petrificação* | **Gorgon** — *Gaze of Petrification* |
| Yamabushi Tengu — *Guardião das Montanhas* | **Yamabushi Tengu** — *Guardian of the Mountains* |
| Karasu Tengu — *Sombra das Asas Negras* | **Karasu Tengu** — *Shadow of the Black Wings* |

### Conquistas (5)
| PT-BR | Inglês (EN) |
| :--- | :--- |
| Caçador da Lua Sangrenta | **Blood Moon Hunter** |
| Olhar Inquebrável | **Unbreakable Gaze** |
| Mestre da Montanha | **Master of the Mountain** |
| Lâmina das Sombras | **Blade of Shadows** |
| Lenda dos Elites | **Legend of the Elites** |

---

## 4. Demais Itens do Catálogo (Tradução Direta)

| Categoria | PT-BR | Inglês (EN) |
| :--- | :--- | :--- |
| Consumíveis | Poção / Elixir (Comum..Lendário) | **Common..Legendary Potion / Elixir** |
| Defesa | Gibão de Couro Reforçado | **Reinforced Leather Jerkin** |
| Defesa | Cota de Malha do Guarda | **Guard's Chainmail** |
| Defesa | Manto das Runas Antigas | **Cloak of Ancient Runes** |
| Defesa | Capa do Viajante Sombrio | **Shadow Traveler's Cape** |
| Defesa | Peitoral do Colosso | **Colossus Breastplate** |
| Defesa | Escudo do Bastião Sagrado | **Sacred Bastion Shield** |
| Defesa | Veste da Neblina Arcana | **Arcane Mist Robe** |
| Ataque | Espada Longa do Veterano | **Veteran's Longsword** |
| Ataque | Machado Quebra-Escudos | **Shieldbreaker Axe** |
| Ataque | Arco Longo de Caça | **Hunter's Longbow** |
| Ataque | Cajado das Brasas Arcanas | **Staff of Arcane Embers** |
| Ataque | Cetro da Fé Luminosa | **Scepter of Radiant Faith** |
| Ataque | Adaga da Víbora | **Viper's Dagger** |
| Ataque | Lâmina do Equilíbrio | **Blade of Balance** |
| Especial | Anel das Brasas | **Ring of Embers** |
| Especial | Colar do Inverno Eterno | **Necklace of Eternal Winter** |
| Especial | Amuleto do Vampiro | **Vampire Amulet** |
| Especial | Orbe da Tempestade | **Storm Orb** |
| Especial | Talismã do Trevo Negro | **Black Clover Talisman** |

---

## Como aprovar
Responda indicando:
1. Se aprova as **Opções A** para os 8 itens culturais ou prefere trocar algum pela **Opção B** (ou sugerir outro nome/piada).
2. Se aprova o restante das traduções de classes, elites e termos-chave.

Assim que aprovado, implemento o `translations.csv`, o seletor de idioma nas Configurações e a migração de todos os textos do projeto.
