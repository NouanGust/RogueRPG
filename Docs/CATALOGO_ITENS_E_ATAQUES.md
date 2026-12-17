# Catálogo de Itens, Ataques, Efeitos e Cálculos — RogueRPG (v2.1)

Este documento reúne todos os **itens**, **ataques**, **descrições (PT-BR / EN)**, **efeitos** e as **fórmulas exatas** utilizadas no código do jogo (`CombatComponent`, `ItemCatalog`, `ItemData`, `EquipmentEffects`, `StatsComponent`).

---

## 1. Fórmulas Gerais de Combate e Raridade

### 1.1. Raridades e Dados (`ItemCatalog` / `ItemData`)
| Raridade (PT / EN) | Peso (Drop/Loja) | Dado (`dice_sides`) | Cura ao Sacrificar ("Último Suspiro") |
| --- | --- | --- | --- |
| Comum / Common | 55 | `d4` | `20%` do HP Máx (Paçoquita dobra) |
| Raro / Rare | 28 | `d6` | `30%` do HP Máx (Paçoquita dobra) |
| Épico / Epic | 13 | `d12` | `40%` do HP Máx (Paçoquita dobra) |
| Lendário / Legendary | 4 | `d20` | `50%` do HP Máx (Paçoquita dobra) |

* **Preço de venda (Loja / Loot):** `max(1, int(cost / 2))` moedas.
* **Divisão da Loja (`ItemCatalog.roll_shop_item`):** 35% consumíveis (`potion`/`elixir`), 65% equipamentos.
* **Divisão de Loot (`ItemCatalog.roll_loot_item`):** 65% consumíveis, 35% equipamentos (Elites têm raridade mínima Rara).

### 1.2. Cálculo de Dano (`CombatComponent._deal_scaled_damage`)
1. **Dano Bruto (`scaled_raw`):**
   `round((attack_total + bonus_tipo_dano) * power_multiplier) + flat_bonus + flat_extra_damage`
   * `attack_total = base_attack + atributo_principal + buffs/modificadores`
   * `bonus_tipo_dano`: `bonus_magic_damage` (se mágico) ou `bonus_physical_damage` (se físico).
2. **Defesa Efetiva (`effective_defense`):**
   * Ataques mágicos usam `magic_defense`; ataques físicos usam `defense`.
   * `total_ignore = clamp(attack.ignore_defense_ratio + equipment_ignore_defense_ratio, 0.0, 1.0)`
   * `effective_defense = round(raw_defense * (1.0 - total_ignore))`
3. **Dano Base:**
   `base_damage = max(1, scaled_raw - effective_defense)`
4. **Crítico (Marble Bag — saco de 20 bolinhas, máx. 35% base + bônus de equipamento):**
   * `crit_marbles_base = 4 + clamp(floor(agility / 5), 0, 3) + equip_crit_marbles` (limite `7 + equip_crit_marbles` em 20).
   * Se crítico (`crit_multiplier = 1.5`):
     `crit_raw = round(scaled_raw * 1.5)`
     `crit_post_def = max(1, crit_raw - effective_defense)`
     `final_damage = max(crit_post_def, max(base_damage + 2, round(base_damage * 1.5)))`
5. **Multiplicador Extra (ex.: 1º turno Cafezin):**
   `final_damage = max(1, round(final_damage * damage_multiplier))`

### 1.3. Cálculo de Cura, Dreno e Precisão
* **Cura (`effect_type = "heal"`):** `max(1, round(atributo_principal * power_multiplier) + flat_bonus)`
* **Dreno (`effect_type = "drain"`):** causa dano normal e cura `max(1, round(final_damage * max(0.1, drain_ratio)))`
* **Precisão (`roll_hit`):** se `equipment_guaranteed_hit` (Havaiana de Pau), sempre acerta; caso contrário `clamp(attack.accuracy + equip_accuracy - accuracy_penalty, 10, 100)%`.

---

## 2. Catálogo de Itens (`ItemCatalog`)

### 2.1. Consumíveis & Upgrade
| ID | Nome (PT / EN) | Valores por Raridade (C / R / E / L) | Custo (C / R / E / L) | Cálculo & Efeito | Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- |
| `potion` | Poção / Potion | Base `1–3`, `3–7`, `8–10`, `10–20` + `1d4/d6/d12/d20` | `4 / 9 / 18 / 32` | Cura `rand(min, max) + 1dX` HP (não consome se HP cheio) | **PT:** Restaura %d a %d HP + 1d%d.<br>**EN:** Restores %d to %d HP + 1d%d. |
| `elixir` | Elixir / Elixir | Buff `1–2`, `2–4`, `4–6`, `6–9` por `2/3/3/4` turnos + `1d4/d6/d12/d20` | `5 / 11 / 22 / 38` | `apply_buff(primary_stat ou agility, rand(min, max), turnos)` + `+1dX` dano bônus no próximo ataque | **PT:** +%d a %d em atributo por %d turnos e +1d%d de dano bônus no próximo ataque.<br>**EN:** +%d to %d stat for %d turns & +1d%d bonus DMG on next attack. |
| `backpack_slot` | Espaço de Mochila / Backpack Slot | `+1` espaço permanente | `25` | Aumenta o limite da mochila em `+1` permanentemente | **PT:** Aumenta permanentemente em +1 a capacidade da mochila.<br>**EN:** Permanently increases backpack capacity by +1. |

### 2.2. Equipamentos de Defesa (Slot `defense`)
Valores listados na ordem **[Comum / Raro / Épico / Lendário]** (`d4 / d6 / d12 / d20`):

| ID | Nome (PT / EN) | Bônus Passivos (C / R / E / L) | Custo | Efeito Especial & Cálculo | Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- |
| `gibao_couro` | Gibão de Couro Reforçado / Reinforced Leather Jerkin | Def `+1/2/4/6`, HP Máx `+2/4/7/12` | `5/11/22/40` | `shield_start`: ganha `1dX` de Escudo ao iniciar o combate | **PT:** +%d Def. Física, +%d HP Máx. Começa o combate com 1d%d de Escudo.<br>**EN:** +%d Phys. DEF, +%d Max HP. Starts combat with 1d%d Shield. |
| `cota_malha` | Cota de Malha do Guarda / Guard's Chainmail | Def `+2/4/6/9` | `6/12/24/44` | `block_physical` (25%): reduz dano físico recebido em `1dX` | **PT:** +%d Def. Física. 25%% de chance de bloquear 1d%d de dano físico extra.<br>**EN:** +%d Phys. DEF. 25%% chance to block 1d%d extra physical DMG. |
| `manto_runas` | Manto das Runas Antigas / Ancient Rune Cloak | Def Mágica `+2/4/6/9` | `6/12/24/44` | `block_magic` (30%): reduz dano mágico recebido em `1dX` | **PT:** +%d Def. Mágica. 30%% de chance de reduzir 1d%d de dano mágico recebido.<br>**EN:** +%d Magic DEF. 30%% chance to reduce incoming magic DMG by 1d%d. |
| `capa_sombria` | Capa do Viajante Sombrio / Shadow Traveler's Cape | Agi `+1/2/4/6`, Def `+1/2/3/5` | `6/13/25/45` | `low_hp_heal`: ao cair abaixo de 50% HP, cura `1dX` (1x/luta) | **PT:** +%d Agilidade, +%d Def. Física. Ao ficar abaixo de 50%% HP, cura 1d%d (1x por luta).<br>**EN:** +%d Agility, +%d Phys. DEF. Below 50%% HP, heals 1d%d (once per battle). |
| `peitoral_colosso` | Peitoral do Colosso / Colossus Breastplate | HP Máx `+4/8/14/22`, Def `+1/2/3/5` | `7/14/26/48` | `post_battle_heal`: ao vencer batalha, cura `1dX` HP | **PT:** +%d HP Máx, +%d Def. Física. Ao vencer uma batalha, cura 1d%d HP.<br>**EN:** +%d Max HP, +%d Phys. DEF. Heals 1d%d HP after winning a battle. |
| `escudo_bastiao` | Escudo do Bastião Sagrado / Sacred Bastion Shield | Def `+1/2/4/6`, Def Mág `+1/2/4/6` | `7/14/27/48` | `heal_shield`: ao usar cura ou buff, ganha `1dX` de Escudo | **PT:** +%d Def. Física, +%d Def. Mágica. Ao usar cura ou buff, ganha 1d%d de Escudo.<br>**EN:** +%d Phys. DEF, +%d Magic DEF. Gain 1d%d Shield when healing or buffing. |
| `veste_neblina` | Veste da Neblina Arcana / Arcane Mist Robe | Def Mág `+2/3/5/8`, Int `+1/2/3/5`, Fé `+1/2/3/5` | `7/14/26/46` | `first_turn_barrier`: cria barreira de `1dX` Escudo no 1º turno | **PT:** +%d Def. Mágica, +%d Int/Fé. Cria barreira de 1d%d de Escudo no 1º turno.<br>**EN:** +%d Magic DEF, +%d INT/FAI. Grants a 1d%d Shield barrier on turn 1. |

### 2.3. Equipamentos de Ataque (Slot `attack`)
| ID | Nome (PT / EN) | Bônus Passivos (C / R / E / L) | Custo | Efeito Especial & Cálculo | Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- |
| `espada_veterano` | Espada Longa do Veterano / Veteran's Longsword | Dano Fís `+1/3/5/8` | `6/12/24/44` | `physical_dice_proc` (30%): `+1dX` dano físico extra | **PT:** +%d Dano Físico. 30%% de chance de causar +1d%d de dano cortante.<br>**EN:** +%d Phys. DMG. 30%% chance to deal +1d%d slashing DMG. |
| `machado_quebra_escudos` | Machado Quebra-Escudos / Shieldbreaker Axe | Força `+2/3/5/8`, Ignora Def `10/15/25/35%` | `7/14/26/48` | `heavy_armor_crush`: se defesa do inimigo `>= 3`, `+1dX` dano | **PT:** +%d Força, ignora %d%% da Defesa. Contra inimigos com defesa >= 3, causa +1d%d.<br>**EN:** +%d STR, ignores %d%% DEF. Deals +1d%d against foes with DEF >= 3. |
| `arco_caca` | Arco Longo de Caça / Hunter's Longbow | Dano Fís `+1/2/4/6`, Crítico `+1/2/3/4` | `6/13/25/46` | `crit_dice_bonus`: em acertos críticos, `+1dX` dano perfurante | **PT:** +%d Dano Físico, +%d Crítico. Acertos críticos causam +1d%d de dano perfurante.<br>**EN:** +%d Phys. DMG, +%d Crit. Critical hits deal +1d%d piercing DMG. |
| `cajado_brasas` | Cajado das Brasas Arcanas / Staff of Arcane Embers | Dano Mág `+1/3/5/8`, Int `+1/2/3/5` | `6/12/24/44` | `magic_dice_proc` (30%): `+1dX` dano arcano extra | **PT:** +%d Dano Mágico, +%d Int. 30%% de chance de causar +1d%d de dano arcano.<br>**EN:** +%d Magic DMG, +%d INT. 30%% chance to deal +1d%d arcane DMG. |
| `cetro_fe` | Cetro da Fé Luminosa / Scepter of Radiant Faith | Fé `+1/2/4/7`, Dano Mág `+1/2/3/5` | `6/13/25/46` | `faith_dice_boost`: curas e ataques sagrados ganham `+1dX` | **PT:** +%d Fé, +%d Dano Mágico. Curas e ataques sagrados recebem bônus de 1d%d.<br>**EN:** +%d FAI, +%d Magic DMG. Heals & sacred attacks gain +1d%d bonus. |
| `adaga_vibora` | Adaga da Víbora / Viper's Dagger | Dano Geral `+1/2/3/5`, Precisão `+5/10/15/20%` | `6/12/23/42` | `first_strike_dice`: 1º ataque do combate causa `+1dX` dano extra | **PT:** +%d Dano Geral, +%d%% Precisão. Seu 1º ataque do combate causa +1d%d de dano extra.<br>**EN:** +%d General DMG, +%d%% Accuracy. Your 1st attack in combat deals +1d%d extra DMG. |
| `lamina_equilibrio` | Lâmina do Equilíbrio / Blade of Equilibrium | Dano Geral `+1/2/4/7` | `7/14/27/50` | `every_3_turns_true_dmg`: a cada 3 ataques, `+1dX` dano puro | **PT:** +%d Dano Geral (Físico e Mágico). A cada 3 ataques, causa +1d%d de dano puro.<br>**EN:** +%d General DMG (Phys & Magic). Every 3rd attack deals +1d%d pure DMG. |

### 2.4. Equipamentos Especiais / Traços (Slot `special`)
| ID | Nome (PT / EN) | Bônus / Chance (C / R / E / L) | Custo | Efeito Especial & Cálculo | Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- |
| `anel_brasas` | Anel das Brasas / Ring of Embers | Chance `25/35/45/60%` | `7/14/26/48` | `burn_ring`: aplica Queimadura (2 turnos, `1dX` fogo/turno) | **PT:** %d%% de chance de aplicar Queimadura (2 turnos) causando 1d%d de fogo por turno.<br>**EN:** %d%% chance to inflict Burn (2 turns), dealing 1d%d fire DMG per turn. |
| `colar_inverno` | Colar do Inverno Eterno / Eternal Winter Necklace | Chance `25/35/45/60%` | `7/14/26/48` | `frost_necklace`: aplica `-2` Ataque no inimigo e `+1dX` gelo | **PT:** %d%% de chance de aplicar Frio (-2 Ataque inimigo) e causar +1d%d de dano de gelo.<br>**EN:** %d%% chance to apply Chill (-2 enemy ATK) & deal +1d%d frost DMG. |
| `amuleto_vampiro` | Amuleto do Vampiro / Vampire Amulet | Roubo `10/15/20/25%` | `8/15/28/52` | `vampire_amulet`: rouba `%` do dano como HP; ao abater, drena `+1dX` HP | **PT:** Rouba %d%% do dano causado como HP. Ao derrotar um inimigo, drena +1d%d HP.<br>**EN:** Steals %d%% of DMG dealt as HP. Drains +1d%d HP on kill. |
| `orbe_tempestade` | Orbe da Tempestade / Storm Orb | Chance `20/30/40/50%` | `8/15/28/52` | `storm_orb`: raio após atacar causando `1dX` (ignora defesa) | **PT:** %d%% de chance de disparar um raio após atacar causando 1d%d (ignora defesa).<br>**EN:** %d%% chance to strike with lightning after attacking for 1d%d (ignores DEF). |
| `talisma_trevo` | Talismã do Trevo Negro / Black Clover Talisman | Crítico `+1/2/3/5` | `7/14/26/48` | `clover_talisman`: em crítico, rola `1dX` e ganha em moedas | **PT:** +%d Crítico. Ao acertar um crítico, rola 1d%d e ganha o valor em moedas extras.<br>**EN:** +%d Crit. On critical hit, roll 1d%d and gain that much bonus gold. |
| `geladinho` | Geladinho / Ice Pop | Chance `25/35/45/60%` | `7/14/26/46` | `geladinho`: cura `+1dX` HP no início; chance de `+1dX` gelo e `-15%` precisão inimiga | **PT:** Cura +1d%d HP no início da luta. %d%% de chance de causar +1d%d de dano de gelo e reduzir precisão inimiga em -15%%.<br>**EN:** Heals +1d%d HP at battle start. %d%% chance to deal +1d%d frost DMG and reduce enemy accuracy by -15%%. |
| `havaiana_de_pau` | Havaiana de Pau / Wooden La Chancla | Dano Geral `+1/2/3/5` | `8/16/28/52` | `havaiana_de_pau`: precisão 100%; em ranged/crítico, `-2` Def e `+1dX` | **PT:** Acerto Teleguiado (100%% precisão) e +%d Ataque. Em ataque à distância ou crítico, -2 Def e +1d%d.<br>**EN:** Homing strike (100%% accuracy) & +%d ATK. Ranged or crit hits inflict -2 DEF and +1d%d DMG. |
| `conserva_pimenta` | Conserva de pimenta / Pickled Chili Jar | Dano Geral `+1/2/3/5` | `7/14/26/48` | `conserva_pimenta`: 1º golpe aplica Ardência (`1dX` fogo/2t) e `+2` Ataque ao herói | **PT:** +%d Dano. 1º golpe aplica Ardência (1d%d fogo por 2 turnos) e te dá +2 Ataque.<br>**EN:** +%d DMG. 1st hit inflicts Spice Burn (1d%d fire for 2 turns) & grants +2 ATK. |
| `cafezin` | Cafezin / Espresso Shot | Agi `+1/2/4/6`, 1º turno `+15/20/30/40%` | `7/14/26/48` | `cafezin`: ao iniciar luta, se `1dX >= ceil(X/2)`, ataque extra imediato | **PT:** +%d Agilidade e +%d%% de dano no 1º turno. Ao iniciar a luta, se 1d%d cair alto, faz um ataque extra imediato.<br>**EN:** +%d Agility & +%d%% 1st-turn DMG. At battle start, if 1d%d rolls high, triggers an immediate extra strike. |
| `filtro_barro` | Filtro de Barro / Clay Water Filter | Chance `30/50/75/100%` | `6/13/25/46` | `filtro_barro`: ignora debuffs inimigos; cura `1dX` HP ao vencer | **PT:** %d%% de chance de ignorar debuffs inimigos. Água fresquinha cura 1d%d HP ao vencer.<br>**EN:** %d%% chance to shrug off enemy debuffs. Crisp cold water heals 1d%d HP after victory. |
| `dog_caramelo` | Pingente do Dog caramelo / Stray Mutt Pendant | Chance `25/35/45/60%` | `7/15/27/50` | `dog_caramelo`: todo turno chance de `+1dX` dano e `-1` Ataque inimigo | **PT:** Todo turno %d%% de chance do Caramelo morder a canela: +1d%d de dano e -1 Ataque inimigo.<br>**EN:** Every turn, %d%% chance the good boy bites their ankle: +1d%d DMG & -1 enemy ATK. |
| `pacoquita` | Paçoquita / Sweet Peanut Treat | HP Máx `+3/6/10/16` | `7/14/26/48` | `pacoquita`: inicia com `1dX` Escudo; se sacrificada, dobra cura | **PT:** +%d HP Máx e começa com 1d%d Escudo. Se sacrificada como Traço, recupera o DOBRO do dado!<br>**EN:** +%d Max HP & starts with 1d%d Shield. Too good to waste: heals DOUBLE if sacrificed on Last Breath! |
| `guarana` | Guaraná / Guarana Fizz | Abaixo 50% HP: `+2/4/6/10` Atq | `7/14/26/48` | `guarana`: abaixo de 50% HP, `+effect_value` Ataque e `+1dX` dano extra | **PT:** Abaixo de 50%% HP: +%d Ataque e seus golpes causam +1d%d de dano extra.<br>**EN:** Below 50%% HP: +%d ATK & your attacks deal +1d%d extra DMG. |

---

## 3. Catálogo de Ataques dos Jogadores (`Scripts/resources/Attacks/`)

### 3.1. Guerreiro (`Warrior`) — Atributo Principal: Força (`d10`), `base_hp: 8`, `base_attack: 2`, `base_defense: 1`
| ID | Nome (PT / EN) | Tipo | Mult. / Bônus | Precisão | Usos | Efeito / Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- | --- |
| `warrior_quick_slash` | Corte Rápido / Quick Slash | Dano Físico | `100%` `+0` | `100%` | ∞ | **PT:** Causa 100% de dano físico. Sempre acerta (100% de precisão).<br>**EN:** Deals 100% physical damage. Always hits (100% accuracy). |
| `warrior_heavy_strike` | Golpe Pesado / Heavy Strike | Dano Físico | `150%` `+1` | `80%` | `4` | **PT:** Causa 150% +1 de dano físico. Tem 80% de precisão.<br>**EN:** Deals 150% +1 physical damage. 80% accuracy. |
| `warrior_shield_guard` | Postura Firme / Shield Guard | Buff | `DEF +3` (`2t`) | `100%` | `3` | **PT:** Aumenta sua Defesa Física em +3 por 2 turnos.<br>**EN:** Increases your Physical Defense by +3 for 2 turns. |
| `warrior_battle_cry` | Grito de Guerra / Battle Cry | Buff | `FOR +3` (`3t`) | `100%` | `2` | **PT:** Aumenta sua Força em +3 por 3 turnos.<br>**EN:** Increases your Strength by +3 for 3 turns. |
| `warrior_shield_break` | Quebra-Escudo / Shield Break | Dano + Debuff | `90%` / `DEF -2` (`2t`) | `95%` | `3` | **PT:** Causa 90% de dano físico e reduz a Defesa do inimigo em -2 por 2 turnos (95% de precisão).<br>**EN:** Deals 90% physical damage and lowers enemy Defense by -2 for 2 turns (95% accuracy). |
| `warrior_whirlwind` | Golpe Giratório / Whirlwind Strike | Dano Físico | `125%` `+1` | `90%` | `4` | **PT:** Causa 125% +1 de dano físico. Tem 90% de precisão.<br>**EN:** Deals 125% +1 physical damage. 90% accuracy. |
| `warrior_brutal_charge` | Investida Brutal / Brutal Charge | Dano Físico | `135%` (Ignora `50%` Def) | `85%` | `3` | **PT:** Causa 135% de dano físico e ignora 50% da Defesa do inimigo (85% de precisão).<br>**EN:** Deals 135% physical damage and ignores 50% of enemy Defense (85% accuracy). |
| `warrior_second_wind` | Fôlego de Combate / Second Wind | Cura + Buff | `35% FOR +4 HP` / `DEF +2` (`2t`) | `100%` | `2` | **PT:** Recupera 35% da Força +4 de HP e aumenta sua Defesa em +2 por 2 turnos.<br>**EN:** Restores 35% of Strength +4 HP and increases Defense by +2 for 2 turns. |
| `warrior_execute` | Lâmina Executora / Execution Blade | Dano Físico | `200%` `+2` | `75%` | `2` | **PT:** Causa 200% +2 de dano físico. Alto risco: 75% de precisão.<br>**EN:** Deals 200% +2 physical damage. High risk: 75% accuracy. |

### 3.2. Mago (`Mage`) — Atributo Principal: Inteligência (`d10`), `base_hp: 8`, `base_attack: 4`, `base_defense: 1`
| ID | Nome (PT / EN) | Tipo | Mult. / Bônus | Precisão | Usos | Efeito / Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- | --- |
| `mage_fire_bolt` | Raio de Fogo / Fire Bolt | Dano Mágico | `100%` `+1` | `100%` | ∞ | **PT:** Causa 100% +1 de dano mágico. Sempre acerta (100% de precisão).<br>**EN:** Deals 100% +1 magic damage. Always hits (100% accuracy). |
| `mage_fireball` | Bola de Fogo / Fireball | Dano Mágico | `155%` `+1` | `80%` | `4` | **PT:** Causa 155% +1 de dano mágico. Tem 80% de precisão.<br>**EN:** Deals 155% +1 magic damage. 80% accuracy. |
| `mage_arcane_focus` | Foco Arcano / Arcane Focus | Buff | `INT +3` (`3t`) | `100%` | `3` | **PT:** Aumenta sua Inteligência em +3 por 3 turnos.<br>**EN:** Increases your Intelligence by +3 for 3 turns. |
| `mage_ember_burst` | Chama Rápida / Ember Burst | Dano Mágico | `85%` `+2` | `100%` | `5` | **PT:** Causa 85% +2 de dano mágico. Sempre acerta (100% de precisão).<br>**EN:** Deals 85% +2 magic damage. Always hits (100% accuracy). |
| `mage_blinding_spark` | Centelha Ofuscante / Blinding Spark | Dano + Debuff | `80%` / `ATQ -2` (`2t`) | `95%` | `3` | **PT:** Causa 80% de dano mágico e reduz o Ataque do inimigo em -2 por 2 turnos (95% de precisão).<br>**EN:** Deals 80% magic damage and lowers enemy Attack by -2 for 2 turns (95% accuracy). |
| `mage_flame_lance` | Lança Incandescente / Flame Lance | Dano Mágico | `130%` `+1` (Ignora `50%` Def) | `90%` | `3` | **PT:** Causa 130% +1 de dano mágico e ignora 50% da Defesa do inimigo (90% de precisão).<br>**EN:** Deals 130% +1 magic damage and ignores 50% of enemy Defense (90% accuracy). |
| `mage_inferno_surge` | Sobrecarga Ígnea / Inferno Surge | Buff | `INT +5` (`2t`) | `100%` | `2` | **PT:** Aumenta sua Inteligência em +5 por 2 turnos.<br>**EN:** Increases your Intelligence by +5 for 2 turns. |
| `mage_ember_barrage` | Rajada de Brasas / Ember Barrage | Dano Mágico | `115%` `+3` | `90%` | `3` | **PT:** Causa 115% +3 de dano mágico. Tem 90% de precisão.<br>**EN:** Deals 115% +3 magic damage. 90% accuracy. |
| `mage_arcane_meteor` | Meteoro Arcano / Arcane Meteor | Dano Mágico | `210%` `+2` | `75%` | `2` | **PT:** Causa 210% +2 de dano mágico. Alto risco: 75% de precisão.<br>**EN:** Deals 210% +2 magic damage. High risk: 75% accuracy. |

### 3.3. Yonkai / Clérigo (`Yonkai`) — Atributo Principal: Fé (`d10`), `base_hp: 8`, `base_attack: 3`, `base_defense: 2`
| ID | Nome (PT / EN) | Tipo | Mult. / Bônus | Precisão | Usos | Efeito / Descrição (PT / EN) |
| --- | --- | --- | --- | --- | --- | --- |
| `cleric_spirit_orb` | Orbe Espiritual / Spirit Orb | Dano Mágico | `100%` `+0` | `100%` | ∞ | **PT:** Causa 100% de dano mágico. Sempre acerta (100% de precisão).<br>**EN:** Deals 100% magic damage. Always hits (100% accuracy). |
| `cleric_sacred_flame` | Chama Sagrada / Sacred Flame | Dano Mágico | `145%` `+1` | `85%` | `4` | **PT:** Causa 145% +1 de dano mágico. Tem 85% de precisão.<br>**EN:** Deals 145% +1 magic damage. 85% accuracy. |
| `cleric_healing_light` | Luz Curativa / Healing Light | Cura | `50% FÉ +4 HP` | `100%` | `3` | **PT:** Restaura 50% da Fé +4 de HP.<br>**EN:** Restores 50% of Faith +4 HP. |
| `cleric_blessing` | Bênção Espiritual / Spirit Blessing | Buff | `FÉ +3` (`3t`) | `100%` | `3` | **PT:** Aumenta sua Fé em +3 por 3 turnos.<br>**EN:** Increases your Faith by +3 for 3 turns. |
| `cleric_fox_curse` | Maldição da Raposa / Fox Curse | Debuff | `ATQ -3` (`3t`) | `95%` | `3` | **PT:** Reduz o Ataque do inimigo em -3 por 3 turnos (95% de precisão).<br>**EN:** Lowers enemy Attack by -3 for 3 turns (95% accuracy). |
| `cleric_will_o_wisp` | Fogo Fátuo / Will-o'-Wisp | Dreno Mágico | `100%` (Cura `35%` do dano) | `95%` | `3` | **PT:** Causa 100% de dano mágico e cura 35% do dano causado (95% de precisão).<br>**EN:** Deals 100% magic damage and heals for 35% of damage dealt (95% accuracy). |
| `cleric_protective_veil` | Véu Protetor / Protective Veil | Buff | `DEF +3` (`3t`) | `100%` | `3` | **PT:** Aumenta sua Defesa em +3 por 3 turnos.<br>**EN:** Increases your Defense by +3 for 3 turns. |
| `cleric_celestial_judgment` | Julgamento Celeste / Celestial Judgment | Dano Mágico | `150%` `+2` | `90%` | `3` | **PT:** Causa 150% +2 de dano mágico. Tem 90% de precisão.<br>**EN:** Deals 150% +2 magic damage. 90% accuracy. |
| `cleric_spirit_awakening` | Despertar Espiritual / Spirit Awakening | Cura + Buff | `80% FÉ +6 HP` / `FÉ +4` (`3t`) | `100%` | `2` | **PT:** Restaura 80% da Fé +6 de HP e aumenta sua Fé em +4 por 3 turnos.<br>**EN:** Restores 80% of Faith +6 HP and increases your Faith by +4 for 3 turns. |

---

## 4. Kits Iniciais por Classe (`ClassData`)

| Classe | Equipamentos Iniciais | Mochila Inicial |
| --- | --- | --- |
| **Guerreiro (`Warrior`)** | Gibão de Couro Reforçado (`Comum`) | Poção (`Comum`) |
| **Mago (`Mage`)** | Cajado das Brasas Arcanas (`Comum`) + Veste da Neblina Arcana (`Comum`) | Elixir (`Comum`) |
| **Yonkai (`Yonkai`)** | Cetro da Fé Luminosa (`Comum`) | Poção (`Comum`) |
