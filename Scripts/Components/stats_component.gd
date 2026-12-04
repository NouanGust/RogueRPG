class_name StatsComponent
extends Node

signal stats_changed(current_stats: Dictionary)
signal buff_status_changed(message: String)
signal aura_changed(aura_type: String, stat_name: String)


var stats := {
	"strength": 0,
	"intelligence": 0,
	"faith": 0,
	"agility": 0,
	"attack": 0,
	"defense": 0,
	"magic_defense": 0,
	"max_hp": 1,
}

var active_buff := {
	"stat": "",
	"amount": 0,
	"turns": 0
}

var equipment_bonuses := {
	"strength": 0,
	"intelligence": 0,
	"faith": 0,
	"agility": 0,
	"attack": 0,
	"defense": 0,
	"magic_defense": 0,
	"max_hp": 0,
	"physical_damage": 0,
	"magic_damage": 0,
	"general_damage": 0,
	"crit_marbles": 0,
	"accuracy": 0,
}
var equipment_ignore_defense_ratio: float = 0.0
var equipment_guaranteed_hit: bool = false

var primary_stat: String
var base_attack: int = 0
var base_defense: int = 0
var base_hp: int = 1

func setup_from_class(class_data: ClassData, rolled_atributes: Dictionary) -> void:
	primary_stat = class_data.main_attribute
	base_attack = class_data.base_attack
	base_defense = class_data.base_defense
	base_hp = class_data.base_hp
	active_buff = {"stat": "", "amount": 0, "turns": 0}
	
	stats.strength = rolled_atributes.get("strength", 0)
	stats.intelligence = rolled_atributes.get("intelligence", 0)
	stats.faith = rolled_atributes.get("faith", 0)
	stats.agility = rolled_atributes.get("agility", 0)
	
	_recalculate_derived_stats()
	stats_changed.emit(stats)
	aura_changed.emit("none", "")


func setup_from_enemy(enemy_data: EnemyData, rolled_value: int) -> void:
	active_buff = {"stat": "", "amount": 0, "turns": 0}
	clear_equipment_bonuses()
	stats.strength = rolled_value
	stats.intelligence = rolled_value
	stats.faith = rolled_value
	stats.agility = rolled_value
	
	stats.attack = enemy_data.base_attack + rolled_value
	stats.defense = enemy_data.base_defense + int(rolled_value / 2)
	stats.magic_defense = enemy_data.base_defense + int(rolled_value / 2)
	var hp_scale := 4 if enemy_data.is_elite else 2
	stats.max_hp = enemy_data.base_hp + rolled_value * hp_scale
	stats_changed.emit(stats)
	aura_changed.emit("none", "")

func clear_equipment_bonuses() -> void:
	for key in equipment_bonuses.keys():
		equipment_bonuses[key] = 0
	equipment_ignore_defense_ratio = 0.0
	equipment_guaranteed_hit = false

func set_equipment_bonuses(items: Array[ItemData]) -> void:
	clear_equipment_bonuses()
	for item in items:
		if item == null:
			continue
		equipment_bonuses["strength"] += item.bonus_strength
		equipment_bonuses["intelligence"] += item.bonus_intelligence
		equipment_bonuses["faith"] += item.bonus_faith
		equipment_bonuses["agility"] += item.bonus_agility
		equipment_bonuses["defense"] += item.bonus_defense
		equipment_bonuses["magic_defense"] += item.bonus_magic_defense
		equipment_bonuses["max_hp"] += item.bonus_max_hp
		equipment_bonuses["physical_damage"] += item.bonus_physical_damage
		equipment_bonuses["magic_damage"] += item.bonus_magic_damage
		equipment_bonuses["general_damage"] += item.bonus_general_damage
		equipment_bonuses["crit_marbles"] += item.bonus_crit_marbles
		equipment_bonuses["accuracy"] += item.bonus_accuracy
		equipment_ignore_defense_ratio = clampf(equipment_ignore_defense_ratio + item.ignore_defense_ratio, 0.0, 0.85)
		if item.special_effect_id == &"havaiana_de_pau":
			equipment_guaranteed_hit = true
	stats_changed.emit(stats)

func get_equipment_bonus(stat_name: String) -> int:
	return int(equipment_bonuses.get(stat_name, 0))

func apply_buff(stat_name: String, amount: int, turns: int) -> void:
	active_buff["stat"] = stat_name
	active_buff["amount"] = amount
	active_buff["turns"] = turns
	var aura_type := "debuff" if amount < 0 else "buff"
	if amount < 0:
		buff_status_changed.emit("Debuff de %d %s por %d turnos." % [amount, stat_name.capitalize(), turns])
	else:
		buff_status_changed.emit("Buff de +%d %s por %d turnos." % [amount, stat_name.capitalize(), turns])
	aura_changed.emit(aura_type, stat_name)

func apply_debuff(stat_name: String, amount: int, turns: int) -> void:
	apply_buff(stat_name, -absi(amount), turns)

func tick_buffs() -> void:
	if active_buff["turns"] > 0:
		active_buff["turns"] -= 1
		if active_buff["turns"] <= 0:
			var expired_stat = active_buff["stat"]
			active_buff["stat"] = ""
			active_buff["amount"] = 0
			buff_status_changed.emit("O efeito em %s acabou." % expired_stat.capitalize())
			aura_changed.emit("none", "")

func get_value(stat_name: String) -> int:
	var base_value: int = stats.get(stat_name, 0)
	return base_value + get_modifier(stat_name)

func get_modifier(stat_name: String) -> int:
	var bonus: int = int(equipment_bonuses.get(stat_name, 0))

	if stat_name == "attack":
		if primary_stat != "":
			bonus += int(equipment_bonuses.get(primary_stat, 0))
		bonus += int(equipment_bonuses.get("general_damage", 0))
	elif stat_name == "defense":
		var eq_agi: int = int(equipment_bonuses.get("agility", 0))
		if eq_agi != 0:
			bonus += int((stats.agility + eq_agi) / 2) - int(stats.agility / 2)
	elif stat_name == "max_hp":
		bonus += int(equipment_bonuses.get("strength", 0))
	
	if active_buff["turns"] > 0:
		if active_buff["stat"] == stat_name:
			bonus += active_buff["amount"]
			
		if stat_name == "attack" and active_buff["stat"] in [primary_stat, "primary_stat"]:
			bonus += active_buff["amount"]
		elif stat_name == "defense" and active_buff["stat"] == "agility":
			bonus += int((stats.agility + active_buff["amount"]) / 2) - int(stats.agility / 2)
			
	return bonus

func _recalculate_derived_stats() -> void:
	stats.attack = base_attack + stats.get(primary_stat, 0)
	stats.defense = base_defense + int(stats.agility / 2)
	stats.magic_defense = base_defense + int((stats.intelligence + stats.faith) / 4)
	stats.max_hp = base_hp + stats.strength

func apply_level_up(str_bonus: int, int_bonus: int, fai_bonus: int, agi_bonus: int) -> void:
	stats.strength += str_bonus
	stats.intelligence += int_bonus
	stats.faith += fai_bonus
	stats.agility += agi_bonus
	
	_recalculate_derived_stats()
	
	stats_changed.emit(stats)
