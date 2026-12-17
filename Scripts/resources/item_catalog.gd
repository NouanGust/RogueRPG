class_name ItemCatalog
extends RefCounted

const RARITIES := ["common", "rare", "epic", "legendary"]
const RARITY_WEIGHTS := {
	"common": 55,
	"rare": 28,
	"epic": 13,
	"legendary": 4,
}
const RARITY_DICE := {
	"common": 4,
	"rare": 6,
	"epic": 12,
	"legendary": 20,
}

const POTION_SMALL_ICON: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc276.png")
const POTION_LARGE_ICON: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc281.png")
const ELIXIR_ICON: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc122.png")

# Ícones de equipamentos (Assets/2D/Itens/Separated Files/64x64)
const ICON_DEF_LEATHER: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1981.png")
const ICON_DEF_ARMOR: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1921.png")
const ICON_DEF_COLOSSUS: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1934.png")
const ICON_DEF_RUNE_ROBE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2094.png")
const ICON_DEF_SHADOW_CLOAK: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2071.png")
const ICON_DEF_CLOAK: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2083.png")
const ICON_DEF_SHIELD: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc854.png")

const ICON_ATK_SWORD: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1448.png")
const ICON_ATK_AXE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1784.png")
const ICON_ATK_BOW: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1781.png")
const ICON_ATK_STAFF: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1712.png")
const ICON_ATK_SCEPTER: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1696.png")
const ICON_ATK_DAGGER: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1694.png")
const ICON_ATK_BALANCE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1726.png")

const ICON_SPEC_BURN_RING: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1845.png")
const ICON_SPEC_FROST_NECKLACE: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1850.png")
const ICON_SPEC_VAMPIRE_AMULET: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1849.png")
const ICON_SPEC_STORM_ORB: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2124.png")
const ICON_SPEC_CLOVER: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc600.png")
const ICON_SPEC_GELADINHO: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2146.png")
const ICON_SPEC_HAVAIANA: Texture2D = preload("res://Assets/2D/Itens/havaiana_de_pau.png")
const ICON_SPEC_PIMENTA: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc510.png")
const ICON_SPEC_CAFEZIN: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc519.png")
const ICON_SPEC_FILTRO: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1.png")
const ICON_SPEC_DOG: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1156.png")
const ICON_SPEC_PACOQUITA: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc542.png")
const ICON_SPEC_GUARANA: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc436.png")
const ICON_SPECIAL: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2182.png")

static var _cache: Dictionary = {}
static var _icon_cache: Dictionary = {}

static func clear_cache() -> void:
	_cache.clear()

static func _t(key: String) -> String:
	return TranslationServer.translate(key)

static func get_all_base_ids() -> Array[String]:
	return [
		# Consumíveis
		"potion",
		"elixir",
		# Defesa (7)
		"gibao_couro",
		"cota_malha",
		"manto_runas",
		"capa_sombria",
		"peitoral_colosso",
		"escudo_bastiao",
		"veste_neblina",
		# Ataque (7)
		"espada_veterano",
		"machado_quebra_escudos",
		"arco_caca",
		"cajado_brasas",
		"cetro_fe",
		"adaga_vibora",
		"lamina_equilibrio",
		# Especial - Clássicos RPG (5)
		"anel_brasas",
		"colar_inverno",
		"amuleto_vampiro",
		"orbe_tempestade",
		"talisma_trevo",
		# Especial - Cultura Brasileira (8)
		"geladinho",
		"havaiana_de_pau",
		"conserva_pimenta",
		"cafezin",
		"filtro_barro",
		"dog_caramelo",
		"pacoquita",
		"guarana",
	]

static func get_equipment_ids() -> Array[String]:
	var ids: Array[String] = []
	for id in get_all_base_ids():
		if id not in ["potion", "elixir"]:
			ids.append(id)
	return ids

static func roll_rarity(min_tier: int = 0) -> String:
	var clamped_min := clampi(min_tier, 0, RARITIES.size() - 1)
	var total := 0
	for idx in range(clamped_min, RARITIES.size()):
		total += int(RARITY_WEIGHTS[RARITIES[idx]])
	var roll := randi_range(1, maxi(1, total))
	var acc := 0
	for idx in range(clamped_min, RARITIES.size()):
		var r: String = RARITIES[idx]
		acc += int(RARITY_WEIGHTS[r])
		if roll <= acc:
			return r
	return RARITIES[clamped_min]

static func roll_shop_item() -> ItemData:
	var rarity := roll_rarity()
	# 35% consumível, 65% equipamento (dividido entre defesa, ataque e especial)
	if randf() < 0.35:
		var cid: String = ["potion", "elixir"].pick_random()
		return get_item(cid, rarity)
	var eq_ids := get_equipment_ids()
	return get_item(eq_ids.pick_random(), rarity)

const LOOT_CONSUMABLE_CHANCE := 0.65

static func roll_loot_item(is_elite: bool = false) -> ItemData:
	var min_tier := 1 if is_elite else 0
	var rarity := roll_rarity(min_tier)
	# 65% poções/elixir, 35% equipamentos
	if randf() < LOOT_CONSUMABLE_CHANCE:
		var cid: String = ["potion", "elixir"].pick_random()
		return get_item(cid, rarity)
	var eq_ids := get_equipment_ids()
	return get_item(eq_ids.pick_random(), rarity)

static func parse_key(key: String) -> ItemData:
	if not key.begins_with("item:"):
		return null
	var parts := key.split(":")
	if parts.size() != 3:
		return null
	var item_id := parts[1]
	var rarity := parts[2]
	if rarity not in RARITIES:
		return null
	return get_item(item_id, rarity)

static func is_valid_key(key: String) -> bool:
	if not key.begins_with("item:"):
		return false
	var parts := key.split(":")
	if parts.size() != 3:
		return false
	return parts[1] in get_all_base_ids() and parts[2] in RARITIES

static func get_item(item_id: String, rarity: String = "common") -> ItemData:
	var r := rarity if rarity in RARITIES else "common"
	var cache_key := "item:%s:%s" % [item_id, r]
	if _cache.has(cache_key):
		return _cache[cache_key]
	var item := _build_item(item_id, r)
	if item != null:
		item.catalog_key = cache_key
		_cache[cache_key] = item
	return item

static func _tier_index(rarity: String) -> int:
	return maxi(0, RARITIES.find(rarity))

static func _pick_tier(arr: Array, rarity: String):
	return arr[clampi(_tier_index(rarity), 0, arr.size() - 1)]

static func _build_item(item_id: String, rarity: String) -> ItemData:
	var t := _tier_index(rarity)
	var d: int = int(RARITY_DICE[rarity])
	var item := ItemData.new()
	item.id = StringName(item_id)
	item.rarity = rarity
	item.dice_sides = d

	match item_id:
		# ==================== CONSUMÍVEIS ====================
		"potion":
			var mins := [1, 3, 8, 10]
			var maxs := [3, 7, 10, 20]
			var costs := [4, 9, 18, 32]
			var names := ["Poção Comum", "Poção Rara", "Poção Épica", "Poção Lendária"]
			item.item_type = "potion"
			item.item_name = _t(names[t])
			item.min_base_value = mins[t]
			item.max_base_value = maxs[t]
			item.effect_value = int((mins[t] + maxs[t]) / 2)
			item.cost = costs[t]
			item.description = _t("Restaura %d a %d HP + 1d%d.") % [mins[t], maxs[t], d]
			item.icon = POTION_SMALL_ICON if t == 0 else POTION_LARGE_ICON

		"elixir":
			var mins := [1, 2, 4, 6]
			var maxs := [2, 4, 6, 9]
			var turns := [2, 3, 3, 4]
			var costs := [5, 11, 22, 38]
			var names := ["Elixir Comum", "Elixir Raro", "Elixir Épico", "Elixir Lendário"]
			item.item_type = "elixir"
			item.item_name = _t(names[t])
			item.min_base_value = mins[t]
			item.max_base_value = maxs[t]
			item.effect_value = mins[t]
			item.duration_turns = turns[t]
			item.cost = costs[t]
			item.description = _t("+%d a %d em atributo por %d turnos e +1d%d de dano bônus no próximo ataque.") % [mins[t], maxs[t], turns[t], d]
			item.icon = ELIXIR_ICON

		# ==================== DEFESA (7) ====================
		"gibao_couro":
			item.item_type = "defense"
			item.item_name = _t("Gibão de Couro Reforçado")
			item.bonus_defense = [1, 2, 4, 6][t]
			item.bonus_max_hp = [2, 4, 7, 12][t]
			item.special_effect_id = &"shield_start"
			item.cost = [5, 11, 22, 40][t]
			item.description = _t("+%d Def. Física, +%d HP Máx. Começa o combate com 1d%d de Escudo.") % [item.bonus_defense, item.bonus_max_hp, d]

		"cota_malha":
			item.item_type = "defense"
			item.item_name = _t("Cota de Malha do Guarda")
			item.bonus_defense = [2, 4, 6, 9][t]
			item.special_effect_id = &"block_physical"
			item.proc_chance = 0.25
			item.cost = [6, 12, 24, 44][t]
			item.description = _t("+%d Def. Física. 25%% de chance de bloquear 1d%d de dano físico extra.") % [item.bonus_defense, d]

		"manto_runas":
			item.item_type = "defense"
			item.item_name = _t("Manto das Runas Antigas")
			item.bonus_magic_defense = [2, 4, 6, 9][t]
			item.special_effect_id = &"block_magic"
			item.proc_chance = 0.30
			item.cost = [6, 12, 24, 44][t]
			item.description = _t("+%d Def. Mágica. 30%% de chance de reduzir 1d%d de dano mágico recebido.") % [item.bonus_magic_defense, d]

		"capa_sombria":
			item.item_type = "defense"
			item.item_name = _t("Capa do Viajante Sombrio")
			item.bonus_agility = [1, 2, 4, 6][t]
			item.bonus_defense = [1, 2, 3, 5][t]
			item.special_effect_id = &"low_hp_heal"
			item.cost = [6, 13, 25, 45][t]
			item.description = _t("+%d Agilidade, +%d Def. Física. Ao ficar abaixo de 50%% HP, cura 1d%d (1x por luta).") % [item.bonus_agility, item.bonus_defense, d]

		"peitoral_colosso":
			item.item_type = "defense"
			item.item_name = _t("Peitoral do Colosso")
			item.bonus_max_hp = [4, 8, 14, 22][t]
			item.bonus_defense = [1, 2, 3, 5][t]
			item.special_effect_id = &"post_battle_heal"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d HP Máx, +%d Def. Física. Ao vencer uma batalha, cura 1d%d HP.") % [item.bonus_max_hp, item.bonus_defense, d]

		"escudo_bastiao":
			item.item_type = "defense"
			item.item_name = _t("Escudo do Bastião Sagrado")
			item.bonus_defense = [1, 2, 4, 6][t]
			item.bonus_magic_defense = [1, 2, 4, 6][t]
			item.special_effect_id = &"heal_shield"
			item.cost = [7, 14, 27, 48][t]
			item.description = _t("+%d Def. Física, +%d Def. Mágica. Ao usar cura ou buff, ganha 1d%d de Escudo.") % [item.bonus_defense, item.bonus_magic_defense, d]

		"veste_neblina":
			item.item_type = "defense"
			item.item_name = _t("Veste da Neblina Arcana")
			item.bonus_magic_defense = [2, 3, 5, 8][t]
			item.bonus_intelligence = [1, 2, 3, 5][t]
			item.bonus_faith = [1, 2, 3, 5][t]
			item.special_effect_id = &"first_turn_barrier"
			item.cost = [7, 14, 26, 46][t]
			item.description = _t("+%d Def. Mágica, +%d Int/Fé. Cria barreira de 1d%d de Escudo no 1º turno.") % [item.bonus_magic_defense, item.bonus_intelligence, d]

		# ==================== ATAQUE (7) ====================
		"espada_veterano":
			item.item_type = "attack"
			item.item_name = _t("Espada Longa do Veterano")
			item.bonus_physical_damage = [1, 3, 5, 8][t]
			item.special_effect_id = &"physical_dice_proc"
			item.proc_chance = 0.30
			item.cost = [6, 12, 24, 44][t]
			item.description = _t("+%d Dano Físico. 30%% de chance de causar +1d%d de dano cortante.") % [item.bonus_physical_damage, d]

		"machado_quebra_escudos":
			item.item_type = "attack"
			item.item_name = _t("Machado Quebra-Escudos")
			item.bonus_strength = [2, 3, 5, 8][t]
			item.ignore_defense_ratio = [0.10, 0.15, 0.25, 0.35][t]
			item.special_effect_id = &"heavy_armor_crush"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d Força, ignora %d%% da Defesa. Contra inimigos com defesa >= 3, causa +1d%d.") % [item.bonus_strength, int(item.ignore_defense_ratio * 100), d]

		"arco_caca":
			item.item_type = "attack"
			item.item_name = _t("Arco Longo de Caça")
			item.bonus_physical_damage = [1, 2, 4, 6][t]
			item.bonus_crit_marbles = [1, 2, 3, 4][t]
			item.special_effect_id = &"crit_dice_bonus"
			item.cost = [6, 13, 25, 46][t]
			item.description = _t("+%d Dano Físico, +%d Crítico. Acertos críticos causam +1d%d de dano perfurante.") % [item.bonus_physical_damage, item.bonus_crit_marbles, d]

		"cajado_brasas":
			item.item_type = "attack"
			item.item_name = _t("Cajado das Brasas Arcanas")
			item.bonus_magic_damage = [1, 3, 5, 8][t]
			item.bonus_intelligence = [1, 2, 3, 5][t]
			item.special_effect_id = &"magic_dice_proc"
			item.proc_chance = 0.30
			item.cost = [6, 12, 24, 44][t]
			item.description = _t("+%d Dano Mágico, +%d Int. 30%% de chance de causar +1d%d de dano arcano.") % [item.bonus_magic_damage, item.bonus_intelligence, d]

		"cetro_fe":
			item.item_type = "attack"
			item.item_name = _t("Cetro da Fé Luminosa")
			item.bonus_faith = [1, 2, 4, 7][t]
			item.bonus_magic_damage = [1, 2, 3, 5][t]
			item.special_effect_id = &"faith_dice_boost"
			item.cost = [6, 13, 25, 46][t]
			item.description = _t("+%d Fé, +%d Dano Mágico. Curas e ataques sagrados recebem bônus de 1d%d.") % [item.bonus_faith, item.bonus_magic_damage, d]

		"adaga_vibora":
			item.item_type = "attack"
			item.item_name = _t("Adaga da Víbora")
			item.bonus_general_damage = [1, 2, 3, 5][t]
			item.bonus_accuracy = [5, 10, 15, 20][t]
			item.special_effect_id = &"first_strike_dice"
			item.cost = [6, 12, 23, 42][t]
			item.description = _t("+%d Dano Geral, +%d%% Precisão. Seu 1º ataque do combate causa +1d%d de dano extra.") % [item.bonus_general_damage, item.bonus_accuracy, d]

		"lamina_equilibrio":
			item.item_type = "attack"
			item.item_name = _t("Lâmina do Equilíbrio")
			item.bonus_general_damage = [1, 2, 4, 7][t]
			item.special_effect_id = &"every_3_turns_true_dmg"
			item.cost = [7, 14, 27, 50][t]
			item.description = _t("+%d Dano Geral (Físico e Mágico). A cada 3 ataques, causa +1d%d de dano puro.") % [item.bonus_general_damage, d]

		# ==================== ESPECIAL - CLÁSSICOS RPG (5) ====================
		"anel_brasas":
			item.item_type = "special"
			item.item_name = _t("Anel das Brasas")
			item.special_effect_id = &"burn_ring"
			item.proc_chance = [0.25, 0.35, 0.45, 0.60][t]
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("%d%% de chance de aplicar Queimadura (2 turnos) causando 1d%d de fogo por turno.") % [int(item.proc_chance * 100), d]

		"colar_inverno":
			item.item_type = "special"
			item.item_name = _t("Colar do Inverno Eterno")
			item.special_effect_id = &"frost_necklace"
			item.proc_chance = [0.25, 0.35, 0.45, 0.60][t]
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("%d%% de chance de aplicar Frio (-2 Ataque inimigo) e causar +1d%d de dano de gelo.") % [int(item.proc_chance * 100), d]

		"amuleto_vampiro":
			item.item_type = "special"
			item.item_name = _t("Amuleto do Vampiro")
			item.special_effect_id = &"vampire_amulet"
			item.secondary_value = [0.10, 0.15, 0.20, 0.25][t]
			item.cost = [8, 15, 28, 52][t]
			item.description = _t("Rouba %d%% do dano causado como HP. Ao derrotar um inimigo, drena +1d%d HP.") % [int(item.secondary_value * 100), d]

		"orbe_tempestade":
			item.item_type = "special"
			item.item_name = _t("Orbe da Tempestade")
			item.special_effect_id = &"storm_orb"
			item.proc_chance = [0.20, 0.30, 0.40, 0.50][t]
			item.cost = [8, 15, 28, 52][t]
			item.description = _t("%d%% de chance de disparar um raio após atacar causando 1d%d (ignora defesa).") % [int(item.proc_chance * 100), d]

		"talisma_trevo":
			item.item_type = "special"
			item.item_name = _t("Talismã do Trevo Negro")
			item.bonus_crit_marbles = [1, 2, 3, 5][t]
			item.special_effect_id = &"clover_talisman"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d Crítico. Ao acertar um crítico, rola 1d%d e ganha o valor em moedas extras.") % [item.bonus_crit_marbles, d]

		# ==================== ESPECIAL - CULTURA BRASILEIRA (8) ====================
		"geladinho":
			item.item_type = "special"
			item.item_name = _t("Geladinho")
			item.special_effect_id = &"geladinho"
			item.proc_chance = [0.25, 0.35, 0.45, 0.60][t]
			item.cost = [7, 14, 26, 46][t]
			item.description = _t("Cura +1d%d HP no início da luta. %d%% de chance de causar +1d%d de dano de gelo e reduzir precisão inimiga em -15%%.") % [d, int(item.proc_chance * 100), d]

		"havaiana_de_pau":
			item.item_type = "special"
			item.item_name = _t("Havaiana de Pau")
			item.bonus_general_damage = [1, 2, 3, 5][t]
			item.special_effect_id = &"havaiana_de_pau"
			item.cost = [8, 16, 28, 52][t]
			item.description = _t("Acerto Teleguiado (100%% precisão) e +%d Ataque. Em ataque à distância ou crítico, -2 Def e +1d%d.") % [item.bonus_general_damage, d]

		"conserva_pimenta":
			item.item_type = "special"
			item.item_name = _t("Conserva de pimenta")
			item.bonus_general_damage = [1, 2, 3, 5][t]
			item.special_effect_id = &"conserva_pimenta"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d Dano. 1º golpe aplica Ardência (1d%d fogo por 2 turnos) e te dá +2 Ataque.") % [item.bonus_general_damage, d]

		"cafezin":
			item.item_type = "special"
			item.item_name = _t("Cafezin")
			item.bonus_agility = [1, 2, 4, 6][t]
			item.secondary_value = [0.15, 0.20, 0.30, 0.40][t]
			item.special_effect_id = &"cafezin"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d Agilidade e +%d%% de dano no 1º turno. Ao iniciar a luta, se 1d%d cair alto, faz um ataque extra imediato.") % [item.bonus_agility, int(item.secondary_value * 100), d]

		"filtro_barro":
			item.item_type = "special"
			item.item_name = _t("Filtro de Barro")
			item.special_effect_id = &"filtro_barro"
			item.proc_chance = [0.30, 0.50, 0.75, 1.00][t]
			item.cost = [6, 13, 25, 46][t]
			item.description = _t("%d%% de chance de ignorar debuffs inimigos. Água fresquinha cura 1d%d HP ao vencer.") % [int(item.proc_chance * 100), d]

		"dog_caramelo":
			item.item_type = "special"
			item.item_name = _t("Pingente do Dog caramelo")
			item.special_effect_id = &"dog_caramelo"
			item.proc_chance = [0.25, 0.35, 0.45, 0.60][t]
			item.cost = [7, 15, 27, 50][t]
			item.description = _t("Todo turno %d%% de chance do Caramelo morder a canela: +1d%d de dano e -1 Ataque inimigo.") % [int(item.proc_chance * 100), d]

		"pacoquita":
			item.item_type = "special"
			item.item_name = _t("Paçoquita")
			item.bonus_max_hp = [3, 6, 10, 16][t]
			item.special_effect_id = &"pacoquita"
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("+%d HP Máx e começa com 1d%d Escudo. Se sacrificada como Traço, recupera o DOBRO do dado!") % [item.bonus_max_hp, d]

		"guarana":
			item.item_type = "special"
			item.item_name = _t("Guaraná")
			item.special_effect_id = &"guarana"
			item.effect_value = [2, 4, 6, 10][t]
			item.cost = [7, 14, 26, 48][t]
			item.description = _t("Abaixo de 50%% HP: +%d Ataque e seus golpes causam +1d%d de dano extra.") % [item.effect_value, d]

		_:
			return null

	if item.icon == null:
		item.icon = _get_equipment_icon(item.item_type, item_id)
	if item.icon == null:
		item.icon = _get_generated_icon(item.item_type, item.rarity, item_id)
	return item

static func _get_equipment_icon(item_type: String, item_id: String) -> Texture2D:
	match item_type:
		"defense":
			match item_id:
				"gibao_couro":
					return ICON_DEF_LEATHER
				"peitoral_colosso":
					return ICON_DEF_COLOSSUS
				"escudo_bastiao":
					return ICON_DEF_SHIELD
				"manto_runas":
					return ICON_DEF_RUNE_ROBE
				"capa_sombria":
					return ICON_DEF_SHADOW_CLOAK
				"veste_neblina":
					return ICON_DEF_CLOAK
				_:
					return ICON_DEF_ARMOR
		"attack":
			match item_id:
				"machado_quebra_escudos":
					return ICON_ATK_AXE
				"arco_caca":
					return ICON_ATK_BOW
				"cajado_brasas":
					return ICON_ATK_STAFF
				"cetro_fe":
					return ICON_ATK_SCEPTER
				"adaga_vibora":
					return ICON_ATK_DAGGER
				"lamina_equilibrio":
					return ICON_ATK_BALANCE
				_:
					return ICON_ATK_SWORD
		"special":
			match item_id:
				"anel_brasas":
					return ICON_SPEC_BURN_RING
				"colar_inverno":
					return ICON_SPEC_FROST_NECKLACE
				"amuleto_vampiro":
					return ICON_SPEC_VAMPIRE_AMULET
				"orbe_tempestade":
					return ICON_SPEC_STORM_ORB
				"talisma_trevo":
					return ICON_SPEC_CLOVER
				"geladinho":
					return ICON_SPEC_GELADINHO
				"havaiana_de_pau":
					return ICON_SPEC_HAVAIANA
				"conserva_pimenta":
					return ICON_SPEC_PIMENTA
				"cafezin":
					return ICON_SPEC_CAFEZIN
				"filtro_barro":
					return ICON_SPEC_FILTRO
				"dog_caramelo":
					return ICON_SPEC_DOG
				"pacoquita":
					return ICON_SPEC_PACOQUITA
				"guarana":
					return ICON_SPEC_GUARANA
				_:
					return ICON_SPECIAL
		_:
			return null

static func _get_generated_icon(item_type: String, rarity: String, item_id: String) -> Texture2D:
	var key := "%s:%s:%s" % [item_type, rarity, item_id]
	if _icon_cache.has(key):
		return _icon_cache[key]

	var size := 48
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var border_col := _rarity_color(rarity)
	var bg_col := Color(0.10, 0.11, 0.15, 0.95)
	var accent_col := _accent_color(item_type, item_id)

	img.fill(bg_col)
	# Moldura da raridade (3px)
	for x in range(size):
		for y in range(size):
			if x < 3 or x >= size - 3 or y < 3 or y >= size - 3:
				img.set_pixel(x, y, border_col)
			elif x == 3 or x == size - 4 or y == 3 or y == size - 4:
				img.set_pixel(x, y, border_col.darkened(0.45))

	# Emblema geométrico central por categoria
	match item_type:
		"defense":
			# Escudo
			for y in range(11, 37):
				var half_w := 12 if y < 24 else maxi(2, int(12.0 * (37.0 - y) / 13.0))
				for x in range(24 - half_w, 24 + half_w):
					var c := accent_col if (x < 24) else accent_col.darkened(0.18)
					img.set_pixel(x, y, c)
		"attack":
			# Espada diagonal
			for i in range(-12, 13):
				var px := 24 + i
				var py := 24 - i
				for ox in range(-2, 3):
					for oy in range(-2, 3):
						if absi(ox) + absi(oy) <= 2:
							var xx := clampi(px + ox, 5, size - 6)
							var yy := clampi(py + oy, 5, size - 6)
							img.set_pixel(xx, yy, accent_col if i >= -4 else border_col)
			# Guarda da espada
			for k in range(-6, 7):
				var gx := clampi(18 + k, 5, size - 6)
				var gy := clampi(30 + k, 5, size - 6)
				img.set_pixel(gx, gy, border_col)
				img.set_pixel(clampi(gx + 1, 5, size - 6), gy, border_col)
		_:
			# Especial: losango / joia com brilho central
			for y in range(10, 38):
				var dist_y: int = absi(y - 24)
				var half_w: int = maxi(0, 13 - dist_y)
				for x in range(24 - half_w, 24 + half_w + 1):
					var c := accent_col
					if absi(x - 24) + dist_y <= 5:
						c = accent_col.lightened(0.35)
					elif x > 24:
						c = accent_col.darkened(0.18)
					img.set_pixel(x, y, c)

	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex

static func _rarity_color(rarity: String) -> Color:
	match rarity:
		"rare":
			return Color(0.35, 0.72, 1.0, 1.0)
		"epic":
			return Color(0.76, 0.42, 1.0, 1.0)
		"legendary":
			return Color(1.0, 0.78, 0.22, 1.0)
		_:
			return Color(0.72, 0.75, 0.80, 1.0)

static func _accent_color(item_type: String, item_id: String) -> Color:
	match item_id:
		"geladinho", "colar_inverno":
			return Color(0.35, 0.88, 1.0, 1.0)
		"conserva_pimenta", "anel_brasas", "cajado_brasas":
			return Color(1.0, 0.36, 0.16, 1.0)
		"havaiana_de_pau":
			return Color(0.25, 0.65, 1.0, 1.0)
		"cafezin":
			return Color(0.55, 0.32, 0.18, 1.0)
		"filtro_barro":
			return Color(0.78, 0.42, 0.24, 1.0)
		"dog_caramelo", "pacoquita":
			return Color(0.88, 0.62, 0.26, 1.0)
		"guarana":
			return Color(0.24, 0.80, 0.34, 1.0)
		"amuleto_vampiro":
			return Color(0.85, 0.14, 0.24, 1.0)
		"orbe_tempestade":
			return Color(0.95, 0.88, 0.24, 1.0)
		"talisma_trevo":
			return Color(0.22, 0.76, 0.46, 1.0)
		_:
			match item_type:
				"defense":
					return Color(0.38, 0.64, 0.90, 1.0)
				"attack":
					return Color(0.92, 0.34, 0.30, 1.0)
				_:
					return Color(0.78, 0.48, 0.95, 1.0)
