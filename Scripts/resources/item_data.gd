class_name ItemData
extends Resource

@export var id: StringName = &""
@export var item_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var cost: int = 1
@export_enum("potion", "elixir", "dice", "relic", "backpack_upgrade", "defense", "attack", "special") var item_type: String = "potion"
@export_enum("common", "rare", "epic", "legendary") var rarity: String = "common"

@export_group("Valores e Dado")
@export var effect_value: int = 0
@export var min_base_value: int = 0
@export var max_base_value: int = 0
@export var dice_sides: int = 0

@export_group("Bônus Passivos (Equipamento)")
@export var bonus_defense: int = 0
@export var bonus_magic_defense: int = 0
@export var bonus_max_hp: int = 0
@export var bonus_physical_damage: int = 0
@export var bonus_magic_damage: int = 0
@export var bonus_general_damage: int = 0
@export var bonus_strength: int = 0
@export var bonus_intelligence: int = 0
@export var bonus_faith: int = 0
@export var bonus_agility: int = 0
@export var bonus_crit_marbles: int = 0
@export var bonus_accuracy: int = 0
@export_range(0.0, 1.0) var ignore_defense_ratio: float = 0.0

@export_group("Efeito Especial")
@export var special_effect_id: StringName = &""
@export_range(0.0, 1.0) var proc_chance: float = 0.0
@export var secondary_value: float = 0.0
@export var duration_turns: int = 3

var catalog_key: String = ""

func is_equipment() -> bool:
	return item_type in ["defense", "attack", "special"]

func is_consumable() -> bool:
	return item_type in ["potion", "elixir"]

func get_dice_sides() -> int:
	if dice_sides > 0:
		return dice_sides
	match rarity:
		"rare":
			return 6
		"epic":
			return 12
		"legendary":
			return 20
		_:
			return 4

func get_rarity_label() -> String:
	match rarity:
		"rare":
			return TranslationServer.translate("Raro")
		"epic":
			return TranslationServer.translate("Épico")
		"legendary":
			return TranslationServer.translate("Lendário")
		_:
			return TranslationServer.translate("Comum")

func get_rarity_color() -> Color:
	match rarity:
		"rare":
			return Color(0.35, 0.72, 1.0, 1.0)
		"epic":
			return Color(0.76, 0.42, 1.0, 1.0)
		"legendary":
			return Color(1.0, 0.78, 0.22, 1.0)
		_:
			return Color(0.82, 0.84, 0.88, 1.0)

func get_rarity_hex() -> String:
	return get_rarity_color().to_html(false)

func get_slot_label() -> String:
	match item_type:
		"defense":
			return TranslationServer.translate("Defesa")
		"attack":
			return TranslationServer.translate("Ataque")
		"special":
			return TranslationServer.translate("Especial")
		"potion":
			return TranslationServer.translate("Poção")
		"elixir":
			return TranslationServer.translate("Elixir")
		"backpack_upgrade":
			return TranslationServer.translate("Mochila")
		_:
			return item_type.capitalize()

func roll_base_value() -> int:
	if max_base_value > 0 and max_base_value >= min_base_value:
		return randi_range(min_base_value, max_base_value)
	return effect_value

func get_sacrifice_heal_ratio() -> float:
	match rarity:
		"rare":
			return 0.30
		"epic":
			return 0.40
		"legendary":
			return 0.50
		_:
			return 0.20

func get_serialization_id() -> String:
	if catalog_key != "":
		return catalog_key
	return resource_path

func has_rarity_and_dice() -> bool:
	return item_type != "backpack_upgrade" and item_type != "dice"

func get_display_title() -> String:
	return TranslationServer.translate(item_name)

func get_short_description() -> String:
	var localized := TranslationServer.translate(description).strip_edges()
	if localized.is_empty():
		return ""
	var dot_idx := localized.find(". ")
	if dot_idx > 0 and dot_idx + 1 < localized.length():
		localized = localized.substr(0, dot_idx + 1)
	for marker in [" causando ", " dealing ", " for 1d", " (ignora", " (ignores", " (2 ", " (3 ", " (1x"]:
		var m_idx := localized.find(marker)
		if m_idx > 0:
			localized = localized.substr(0, m_idx).strip_edges()
			if not localized.ends_with(".") and not localized.ends_with("!"):
				localized += "."
			break
	return localized

func get_passive_description() -> String:
	var localized := TranslationServer.translate(description).strip_edges()
	var dot_idx := localized.find(". ")
	if dot_idx > 0 and dot_idx + 2 < localized.length():
		return localized.substr(dot_idx + 2).strip_edges()
	return ""

func get_calculation_details() -> String:
	var lines: Array[String] = []
	if has_rarity_and_dice():
		lines.append(TranslationServer.translate("Dado: 1d%d") % get_dice_sides())
	if item_type == "potion" and max_base_value > 0:
		lines.append(TranslationServer.translate("Cálculo: %d~%d + 1d%d HP") % [min_base_value, max_base_value, get_dice_sides()])
	elif item_type == "elixir" and max_base_value > 0:
		lines.append(TranslationServer.translate("Cálculo: +%d~%d atributo (%dt) + 1d%d dano") % [min_base_value, max_base_value, duration_turns, get_dice_sides()])
	if bonus_defense > 0:
		lines.append("+%d %s" % [bonus_defense, TranslationServer.translate("Defesa Física")])
	if bonus_magic_defense > 0:
		lines.append("+%d %s" % [bonus_magic_defense, TranslationServer.translate("Defesa Mágica")])
	if bonus_max_hp > 0:
		lines.append("+%d HP Máx" % bonus_max_hp)
	if bonus_physical_damage > 0:
		lines.append("+%d %s" % [bonus_physical_damage, TranslationServer.translate("Dano Físico")])
	if bonus_magic_damage > 0:
		lines.append("+%d %s" % [bonus_magic_damage, TranslationServer.translate("Dano Mágico")])
	if bonus_general_damage > 0:
		lines.append("+%d %s" % [bonus_general_damage, TranslationServer.translate("Dano Geral")])
	if bonus_strength > 0:
		lines.append("+%d %s" % [bonus_strength, TranslationServer.translate("Força")])
	if bonus_intelligence > 0:
		lines.append("+%d %s" % [bonus_intelligence, TranslationServer.translate("Inteligência")])
	if bonus_faith > 0:
		lines.append("+%d %s" % [bonus_faith, TranslationServer.translate("Fé")])
	if bonus_agility > 0:
		lines.append("+%d %s" % [bonus_agility, TranslationServer.translate("Agilidade")])
	if bonus_crit_marbles > 0:
		lines.append("+%d %s" % [bonus_crit_marbles, TranslationServer.translate("Crítico")])
	if bonus_accuracy > 0:
		lines.append("+%d%% %s" % [bonus_accuracy, TranslationServer.translate("Precisão")])
	if ignore_defense_ratio > 0.0:
		lines.append("%s: %d%%" % [TranslationServer.translate("Ignora Defesa"), roundi(ignore_defense_ratio * 100.0)])
	if proc_chance > 0.0:
		lines.append("%s: %d%%" % [TranslationServer.translate("Chance"), roundi(proc_chance * 100.0)])
	if cost > 0:
		lines.append("%s: %d" % [TranslationServer.translate("Venda"), maxi(1, int(cost / 2))])
	return " • ".join(lines)

func get_full_tooltip(detailed: bool = false) -> String:
	var localized_name := TranslationServer.translate(item_name)
	var header := "%s\n%s - %s" % [localized_name, get_slot_label(), get_rarity_label()]
	if not has_rarity_and_dice():
		header = localized_name
	elif detailed:
		header = "%s\n%s - %s • d%d" % [localized_name, get_slot_label(), get_rarity_label(), get_dice_sides()]

	if detailed:
		var full_desc := TranslationServer.translate(description)
		var calc := get_calculation_details()
		if calc.is_empty():
			return "%s\n%s" % [header, full_desc]
		return "%s\n%s\n\n%s" % [header, full_desc, calc]

	var short_desc := get_short_description()
	var passive := get_passive_description()
	if not passive.is_empty():
		return "%s\n%s\n\n[%s]" % [header, short_desc, TranslationServer.translate("Shift: ver passiva e cálculo")]
	return "%s\n%s\n\n[%s]" % [header, short_desc, TranslationServer.translate("Shift: ver cálculo")]
