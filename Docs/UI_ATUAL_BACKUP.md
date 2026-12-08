# Backup da UI Atual — RogueRPG (Pré-Migração Kenney Fantasy UI Borders)

> **Data:** 2026-12-08  
> **Objetivo:** Registrar integralmente o tema, StyleBoxes, paleta, fontes e estruturas de UI atuais para que possam ser recriadas com exatidão caso seja necessário reverter ou comparar.

---

## 1. Fontes Principais (`Assets/Fonts/`)

| Papel | Arquivo | UID |
| :--- | :--- | :--- |
| Fonte padrão (`default_font`, tamanho `21`) | `res://Assets/Fonts/GlassAntiqua-Regular.ttf` | `uid://ccw386rtix7lv` |
| Títulos / Subtítulos | `res://Assets/Fonts/Amarante-Regular.ttf` | `uid://dr7j1qoxbp4co` |
| Título principal (`TitleLabel`) | `res://Assets/Fonts/FrederickatheGreat-Regular.ttf` | `uid://pd37cqq1ph6j` |

---

## 2. Tema Global (`Scenes/ui/adventure_theme.tres` — `uid://dog2thwrjj5pg`)

- `default_font = GlassAntiqua-Regular.ttf`
- `default_font_size = 21`
- Textura referenciada: `res://Assets/UI/GUI_4x.png` (`uid://cnnibj3taycqu`)

### Cores de Texto
- `Button/colors/font_color = Color(0.96, 0.95, 0.91, 1)`
- `Button/colors/font_disabled_color = Color(0.65, 0.68, 0.7, 1)`
- `Label/colors/font_color = Color(0.96, 0.95, 0.91, 1)`
- `RichTextLabel/colors/default_color = Color(0.96, 0.95, 0.91, 1)`
- `HSeparator/colors/separator = Color(0.55, 0.43, 0.25, 0.6)`
- `TooltipLabel/colors/font_color = Color(0.97, 0.94, 0.86, 1)` (shadow `Color(0.05, 0.06, 0.1, 0.8)`, offset `1x1`, font_size `17`)

### SubResources do Tema
- **`Panel` / `PanelContainer`** (`StyleBoxFlat`):
  - `bg_color = Color(0.07, 0.09, 0.15, 0.88)`
  - `border_width = 2` (todos os lados), `border_color = Color(0.86, 0.78, 0.56, 0.75)`
  - `corner_radius = 12` (todos os cantos)
  - `content_margin`: `left/right = 20.0`, `top/bottom = 18.0`
- **`TooltipPanel`** (`StyleBoxFlat`):
  - `bg_color = Color(0.06, 0.08, 0.14, 0.96)`
  - `border_width = 2`, `border_color = Color(0.88, 0.78, 0.52, 0.85)`
  - `corner_radius = 10`
  - `content_margin`: `left/right = 14.0`, `top/bottom = 10.0`
- **`Focus`** (`StyleBoxFlat`):
  - `bg_color = Color(1, 0.92, 0.55, 0.14)`
  - `border_width = 3`, `border_color = Color(1, 0.88, 0.42, 1)`
  - `corner_radius = 12`, `expand_margin = 2.0`
- **`HSlider` Track (`Track`)** (`StyleBoxFlat`):
  - `bg_color = Color(0.18, 0.22, 0.31, 1)`, `corner_radius = 6`, `content_margin_top/bottom = 4.0`
- **`HSlider` Fill (`Fill`)** (`StyleBoxFlat`):
  - `bg_color = Color(0.32156864, 0.5411765, 0.3254902, 1)`, `corner_radius = 6`, `content_margin_top/bottom = 4.0`

---

## 3. StyleBoxes de Botões (`Assets/Themes/*.tres`)

Todos compartilham `StyleBoxFlat` com:
- `content_margin_left/right = 14.0`, `content_margin_top/bottom = 8.0`
- `corner_radius = 12` (todos os cantos)
- `expand_margin = 2.0` (todos os lados)

| Arquivo | UID | `bg_color` |
| :--- | :--- | :--- |
| `chose_button.tres` | `uid://jwjs7u0sndse` | `Color(0.21344721, 0.5066878, 0.7054301, 0.5686275)` (azul translúcido) |
| `chose_button_hover.tres` | `uid://b4mai6yv25014` | `Color(0.21176471, 0.5058824, 0.7058824, 1.0)` |
| `confirm_button.tres` | `uid://b5lmuvviual4` | `Color(0.32156864, 0.5411765, 0.3254902, 0.5686275)` (verde translúcido) |
| `confirm_button_hover.tres` | `uid://chx4w0kb4pgjc` | `Color(0.32156864, 0.5411765, 0.3254902, 1.0)` |
| `confirm_button_disable.tres` | `uid://deqy0stw5v850` | `Color(0.0981672, 0.19201359, 0.10007214, 1.0)` |
| `quit_button.tres` | `uid://ct4x5o58daw7h` | `Color(0.5769942, 0.061634086, 0.24343956, 0.5686275)` (vinho translúcido) |
| `quit_button_hover.tres` | `uid://dtcbonbkcydbn` | `Color(0.5764706, 0.0627451, 0.24313726, 1.0)` |

---

## 4. Paleta de Atributos (`Scripts/ui/stat_theme.gd`)

- **Força (`strength`)**: `Color(0.95, 0.32, 0.30, 1.0)` (`#f2524d`) — `fc601.png`
- **Defesa (`defense`)**: `Color(1.0, 0.67, 0.18, 1.0)` (`#ffab2e`) — `fc854.png`
- **Inteligência (`intelligence`)**: `Color(0.30, 0.68, 1.0, 1.0)` (`#4dadff`) — `fc602.png`
- **Agilidade (`agility`)**: `Color(0.36, 0.85, 0.45, 1.0)` (`#5cd973`) — `fc615.png`
- **Fé (`faith`)**: `Color(0.22, 0.88, 0.94, 1.0)` (`#38e0f0`) — `fc604.png`
- **Ataque (`attack`)**: `Color(0.96, 0.42, 0.32, 1.0)` (`#f56b52`) — `fc721.png`
- **Raios padrão**: `RADIUS_SMALL = 8`, `RADIUS_DEFAULT = 12`, `RADIUS_LARGE = 16`

---

## 5. Telas Principais Antes das Mudanças

### Tela Inicial (`Scenes/3D/lobby_3d.tscn` + `Scenes/3D/Scripts/title_menu_ui.gd`)
- `TitleLabel` no topo com `FrederickatheGreat-Regular.ttf`.
- `ButtonsVBox` (`custom_minimum_size = Vector2(340, 0)`, `separation = 10`) no canto inferior esquerdo, sem painel de fundo:
  - `PlayNowButton` ("JOGAR AGORA"): `StyleBoxFlat` dourado/âmbar (`bg_color = Color(0.76, 0.48, 0.12, 0.96)`, borda `Color(0.98, 0.85, 0.45, 1.0)`, `corner_radius = 12`, hover `Color(0.88, 0.58, 0.16, 1.0)`).
  - `ProfileRow`: `NewGameButton` + `LoadGameButton` com `confirm_button.tres`.
  - `UtilityRow`: `SettingsButton` (`chose_button.tres`, ícone `fc2.png`) + `QuitButton` (`quit_button.tres`, ícone `fc3.png`).
  - `LanguageToggleButton`: pílula arredondada no canto superior direito (`bg = Color(0.08, 0.10, 0.14, 0.78)`, borda dourada `Color(0.85, 0.78, 0.56, 0.55)`, `corner_radius = 16`).

### HUD de Batalha (`Scenes/3D/battle_scene_3d.tscn` + `Scenes/battle/battle_ui.gd`)
- `TopHeader` dentro de `PanelContainer` com `adventure_theme.tres` (caixa retangular escura com borda dourada), exibindo título da sala e `ExpeditionDots`.
- `Actions` (`PanelContainer` inferior) usando `adventure_theme.tres`, contendo `AttackButton` (`confirm_button`), `ItemButton` (`chose_button`), `EscapeButton` (`quit_button`), `HistoryButton` (`chose_button`).

### Modal de Espólio (`Scenes/Entities/loot_panel.tscn`)
- `PanelContainer` fullscreen com `StyleBoxFlat` (`bg = Color(0.06, 0.08, 0.14, 0.84)`, borda `Color(0.88, 0.76, 0.44, 0.8)`, `corner_radius = 12`).
- Exibe `ItemSprite` (com `sweep_shine.gdshader`), `Label` (ex.: `"O inimigo dropou: Poção Comum [Comum | d4]"`), `BagButton`, `StashButton`, `SellButton` e `_loot_equip_button`.

### Modal de Evolução de Nível (`Scenes/battle/level_up_panel.tscn` + `Scenes/battle/level_up_panel.gd`)
- `Shade` (`Color(0.01, 0.025, 0.025, 0.65)`) + `Card` (`688x452`, `adventure_theme.tres`).
- `Eyebrow` (`"EVOLUÇÃO DO HERÓI"`, dourado `Color(0.87, 0.69, 0.39, 1)`), `Title` (`"Nível X alcançado"`, `Amarante` 40px), `Subtitle` (`"Cada batalha deixa sua marca. Você ficou mais forte."`, 19px).
- `Stats`: 4 cards (`Strength`, `Intelligence`, `Faith`, `Agility`), exibindo `"+X"` e `"8 para 11"`.
- `ContinueButton` (`"Continuar a jornada"`).

### Cartões e Painel de Itens (`Scenes/item_card.tscn`, `Scripts/ui/item_card.gd`, `Scenes/inventory_panel.tscn`, `Scripts/ui/inventory_panel.gd`)
- Itens usam formato inline `[Raridade | dX]` no nome/rótulo (gerado via `item_data.gd` / `item_card.gd` / `battle_ui.gd`).
- Slots de itens estilizados com `StyleBoxFlat` arredondado (`corner_radius = 12`) e borda por raridade.
