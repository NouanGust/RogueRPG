class_name CombatComponent
extends Node

signal attacked(raw_damage: int, final_damage: int)

@export var stats_component: StatsComponent
@export var health_component: HealthComponent

@export_group("Crítico (Marble Bag)")
@export var crit_enabled: bool = true
@export_range(1, 32) var crit_bag_size: int = 20
@export_range(0, 32) var crit_marbles: int = 4
@export_range(0.0, 1.0) var max_crit_chance: float = 0.35
@export var crit_multiplier: float = 1.5
@export var scale_crit_with_agility: bool = true

var _crit_bag: Array[bool] = []

func reset_crit_bag() -> void:
	_crit_bag.clear()

func get_effective_crit_marbles() -> int:
	if not crit_enabled or crit_bag_size <= 0:
		return 0
	var bonus := 0
	var equip_crit := 0
	if stats_component != null:
		if scale_crit_with_agility:
			bonus = clampi(int(floor(float(stats_component.get_value("agility")) / 5.0)), 0, 3)
		equip_crit = stats_component.get_equipment_bonus("crit_marbles")
	var base_max := int(floor(float(crit_bag_size) * clampf(max_crit_chance, 0.0, 1.0) + 0.0001))
	var capped_max := mini(crit_bag_size, base_max + equip_crit)
	return clampi(crit_marbles + bonus + equip_crit, 0, capped_max)

func _refill_crit_bag() -> void:
	_crit_bag.clear()
	var crits := get_effective_crit_marbles()
	for i in range(crit_bag_size):
		_crit_bag.append(i < crits)
	_crit_bag.shuffle()

func draw_crit_marble() -> bool:
	if not crit_enabled or crit_bag_size <= 0:
		return false
	if _crit_bag.is_empty():
		_refill_crit_bag()
	return _crit_bag.pop_back()

func attack(target_stats: StatsComponent, target_health: HealthComponent) -> int:
	var raw_damage := stats_component.get_value("attack")
	var defense := target_stats.get_value("defense")
	var final_damage: int = max(1, raw_damage - defense)
	attacked.emit(raw_damage, final_damage)
	target_health.take_damage(final_damage)
	return final_damage

func roll_hit(attack_data: AttackData, accuracy_penalty: int = 0) -> bool:
	if stats_component != null and stats_component.equipment_guaranteed_hit:
		return true
	var base_acc := 100 if attack_data == null else attack_data.accuracy
	var equip_acc := stats_component.get_equipment_bonus("accuracy") if stats_component != null else 0
	var effective_acc := clampi(base_acc + equip_acc - accuracy_penalty, 10, 100)
	if effective_acc >= 100:
		return true
	return randi_range(1, 100) <= effective_acc

func resolve_damage_type(attack_data: AttackData) -> String:
	if attack_data != null and attack_data.damage_type == "magic":
		return "magic"
	if attack_data != null:
		var path_lower := attack_data.resource_path.to_lower()
		var id_lower := String(attack_data.id).to_lower()
		if "mage_" in path_lower or "cleric_" in path_lower or "mage_" in id_lower or "cleric_" in id_lower:
			return "magic"
		if "gorgon" in path_lower or "tengu" in path_lower or "shadow" in path_lower:
			if attack_data.attack_style == "ranged":
				return "magic"
	if stats_component != null and stats_component.primary_stat in ["intelligence", "faith"]:
		return "magic"
	return "physical"

func execute_attack(attack_data: AttackData, target_stats: StatsComponent, target_health: HealthComponent, skip_accuracy_check: bool = false, damage_multiplier: float = 1.0, accuracy_penalty: int = 0, flat_extra_damage: int = 0) -> Dictionary:
	if attack_data == null:
		var dmg := attack(target_stats, target_health)
		return {"hit": true, "type": "damage", "amount": dmg, "damage_type": "physical"}

	if not skip_accuracy_check and not roll_hit(attack_data, accuracy_penalty):
		return {"hit": false, "type": attack_data.effect_type, "amount": 0}

	match attack_data.effect_type:
		"heal":
			var main_key := stats_component.primary_stat if stats_component.primary_stat != "" else "attack"
			var main_val := stats_component.get_value(main_key)
			var heal_amount := maxi(1, roundi(main_val * attack_data.power_multiplier) + attack_data.flat_bonus)
			health_component.heal(heal_amount)
			var res := {"hit": true, "type": "heal", "amount": heal_amount}
			if attack_data.buff_stat != "" and attack_data.buff_stat != "none" and attack_data.buff_amount > 0:
				stats_component.apply_buff(attack_data.buff_stat, attack_data.buff_amount, maxi(1, attack_data.buff_turns))
				res["buff_stat"] = attack_data.buff_stat
				res["buff_amount"] = attack_data.buff_amount
				res["buff_turns"] = maxi(1, attack_data.buff_turns)
			return res
		"buff":
			var has_buff_stat := attack_data.buff_stat != "" and attack_data.buff_stat != "none"
			var stat_key := attack_data.buff_stat if has_buff_stat else (stats_component.primary_stat if stats_component.primary_stat != "" else "attack")
			var amount := maxi(1, attack_data.buff_amount)
			var turns := maxi(1, attack_data.buff_turns)
			stats_component.apply_buff(stat_key, amount, turns)
			return {"hit": true, "type": "buff", "amount": amount, "buff_stat": stat_key, "buff_turns": turns}
		"debuff":
			var debuff_key := _resolve_target_stat(attack_data.debuff_stat, target_stats)
			var debuff_val := maxi(1, attack_data.debuff_amount)
			var debuff_turns := maxi(1, attack_data.debuff_turns)
			target_stats.apply_debuff(debuff_key, debuff_val, debuff_turns)
			return {"hit": true, "type": "debuff", "amount": debuff_val, "debuff_stat": debuff_key, "debuff_turns": debuff_turns}
		"damage_debuff":
			var dmg_res := _deal_scaled_damage(attack_data, target_stats, target_health, damage_multiplier, flat_extra_damage)
			var final_dmg: int = int(dmg_res["damage"])
			var is_crit: bool = bool(dmg_res["is_critical"])
			var debuff_key := _resolve_target_stat(attack_data.debuff_stat, target_stats)
			var debuff_val := maxi(1, attack_data.debuff_amount)
			var debuff_turns := maxi(1, attack_data.debuff_turns)
			target_stats.apply_debuff(debuff_key, debuff_val, debuff_turns)
			return {
				"hit": true,
				"type": "damage_debuff",
				"amount": final_dmg,
				"is_critical": is_crit,
				"damage_type": dmg_res["damage_type"],
				"debuff_stat": debuff_key,
				"debuff_amount": debuff_val,
				"debuff_turns": debuff_turns,
			}
		"drain":
			var dmg_res := _deal_scaled_damage(attack_data, target_stats, target_health, damage_multiplier, flat_extra_damage)
			var final_dmg: int = int(dmg_res["damage"])
			var is_crit: bool = bool(dmg_res["is_critical"])
			var healed := maxi(1, roundi(final_dmg * maxf(0.1, attack_data.drain_ratio)))
			health_component.heal(healed)
			return {"hit": true, "type": "drain", "amount": final_dmg, "is_critical": is_crit, "damage_type": dmg_res["damage_type"], "heal_amount": healed}
		_:
			var dmg_res := _deal_scaled_damage(attack_data, target_stats, target_health, damage_multiplier, flat_extra_damage)
			return {"hit": true, "type": "damage", "amount": int(dmg_res["damage"]), "is_critical": bool(dmg_res["is_critical"]), "damage_type": dmg_res["damage_type"]}

func _deal_scaled_damage(attack_data: AttackData, target_stats: StatsComponent, target_health: HealthComponent, damage_multiplier: float = 1.0, flat_extra_damage: int = 0) -> Dictionary:
	var dmg_type := resolve_damage_type(attack_data)
	var base_raw := stats_component.get_value("attack")
	var type_bonus := stats_component.get_equipment_bonus("magic_damage") if dmg_type == "magic" else stats_component.get_equipment_bonus("physical_damage")
	var scaled_raw := roundi((base_raw + type_bonus) * attack_data.power_multiplier) + attack_data.flat_bonus + flat_extra_damage
	var def_stat := "magic_defense" if dmg_type == "magic" else "defense"
	var raw_defense := target_stats.get_value(def_stat)
	var total_ignore := clampf(attack_data.ignore_defense_ratio + stats_component.equipment_ignore_defense_ratio, 0.0, 1.0)
	var effective_defense := roundi(raw_defense * (1.0 - total_ignore))
	var base_damage: int = maxi(1, scaled_raw - effective_defense)
	var is_crit := draw_crit_marble()
	var final_damage: int = base_damage
	if is_crit:
		var crit_raw := roundi(scaled_raw * crit_multiplier)
		var crit_post_def := maxi(1, crit_raw - effective_defense)
		final_damage = maxi(crit_post_def, maxi(base_damage + 2, roundi(base_damage * crit_multiplier)))
	if not is_equal_approx(damage_multiplier, 1.0):
		final_damage = maxi(1, roundi(final_damage * maxf(0.1, damage_multiplier)))
	attacked.emit(scaled_raw, final_damage)
	target_health.take_damage(final_damage)
	return {"damage": final_damage, "is_critical": is_crit, "damage_type": dmg_type}

func _resolve_target_stat(stat_name: String, target_stats: StatsComponent) -> String:
	if stat_name == "" or stat_name == "none" or stat_name == "primary_stat":
		return target_stats.primary_stat if target_stats.primary_stat != "" else "attack"
	return stat_name
