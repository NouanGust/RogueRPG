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

func get_display_title() -> String:
	var localized_name := TranslationServer.translate(item_name)
	if item_type == "backpack_upgrade" or item_type == "dice":
		return localized_name
	return "%s [%s | d%d]" % [localized_name, get_rarity_label(), get_dice_sides()]

func get_full_tooltip() -> String:
	var localized_name := TranslationServer.translate(item_name)
	var localized_desc := TranslationServer.translate(description)
	var header := "%s (%s - %s | d%d)" % [localized_name, get_slot_label(), get_rarity_label(), get_dice_sides()]
	if item_type == "backpack_upgrade" or item_type == "dice":
		header = localized_name
	return "%s\n%s" % [header, localized_desc]
