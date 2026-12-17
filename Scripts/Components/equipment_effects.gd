class_name EquipmentEffects
extends RefCounted

var first_player_attack_done: bool = false
var player_attack_count: int = 0
var low_hp_heal_triggered: bool = false
var elixir_next_attack_bonus: int = 0

var enemy_burn_turns: int = 0
var enemy_burn_dice_sides: int = 4
var enemy_accuracy_penalty_turns: int = 0
var enemy_accuracy_penalty_value: int = 0

func reset_for_battle() -> void:
	first_player_attack_done = false
	player_attack_count = 0
	low_hp_heal_triggered = false
	enemy_burn_turns = 0
	enemy_burn_dice_sides = 4
	enemy_accuracy_penalty_turns = 0
	enemy_accuracy_penalty_value = 0

func on_battle_start(equipped: Array[ItemData], player_stats: StatsComponent, player_health: HealthComponent, enemy_health: HealthComponent, dice: DiceRoller) -> Dictionary:
	reset_for_battle()
	var logs: Array[String] = []
	var popups: Array[Dictionary] = []
	for item in equipped:
		if item == null:
			continue
		var sides := item.get_dice_sides()
		match item.special_effect_id:
			&"shield_start", &"first_turn_barrier", &"pacoquita":
				var shield_val := dice.roll(sides)
				player_health.add_shield(shield_val)
				logs.append("[color=#%s]%s[/color]: +%d de Escudo (1d%d)!" % [item.get_rarity_hex(), item.item_name, shield_val, sides])
			&"geladinho":
				if player_health.current_hp < player_health.max_hp:
					var heal_val := dice.roll(sides)
					var before := player_health.current_hp
					player_health.heal(heal_val)
					var actual := player_health.current_hp - before
					if actual > 0:
						logs.append("[color=#%s]%s[/color] refrescou: +%d HP (1d%d)!" % [item.get_rarity_hex(), item.item_name, actual, sides])
			&"cafezin":
				var roll := dice.roll(sides)
				if roll > int(sides / 2) and enemy_health != null and enemy_health.current_hp > 0:
					var bonus_dmg := dice.roll(sides)
					enemy_health.take_damage(bonus_dmg)
					popups.append({"amount": bonus_dmg, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(1.0, 0.78, 0.35, 1.0)})
					logs.append("[color=#%s]%s[/color] bateu forte! Golpe rápido causou %d de dano (1d%d)!" % [item.get_rarity_hex(), item.item_name, bonus_dmg, sides])
	return {"logs": logs, "popups": popups}

func compute_pre_attack_modifiers(equipped: Array[ItemData], player_health: HealthComponent, attack_data: AttackData) -> Dictionary:
	var dmg_mult := 1.0
	var flat_extra := 0
	var logs: Array[String] = []
	if elixir_next_attack_bonus > 0:
		flat_extra += elixir_next_attack_bonus
		logs.append("[color=aqua]Bônus do Elixir ativado: +%d de dano![/color]" % elixir_next_attack_bonus)
		elixir_next_attack_bonus = 0
	for item in equipped:
		if item == null:
			continue
		match item.special_effect_id:
			&"cafezin":
				if not first_player_attack_done:
					dmg_mult *= (1.0 + item.secondary_value)
			&"guarana":
				if player_health.current_hp * 2 <= player_health.max_hp:
					flat_extra += item.effect_value
	return {
		"damage_multiplier": dmg_mult,
		"flat_extra": flat_extra,
		"logs": logs,
	}

func on_player_attack_hit(
	equipped: Array[ItemData],
	attack_data: AttackData,
	result: Dictionary,
	player_stats: StatsComponent,
	player_health: HealthComponent,
	enemy_stats: StatsComponent,
	enemy_health: HealthComponent,
	dice: DiceRoller
) -> Dictionary:
	var extra_damage := 0
	var heal_amount := 0
	var bonus_coins := 0
	var logs: Array[String] = []
	var popups: Array[Dictionary] = []

	player_attack_count += 1
	var is_first_hit := not first_player_attack_done
	first_player_attack_done = true
	var dealt_damage: int = int(result.get("amount", 0))
	var is_crit: bool = bool(result.get("is_critical", false))
	var dmg_type: String = str(result.get("damage_type", "physical"))
	var is_ranged := attack_data != null and attack_data.attack_style == "ranged"

	for item in equipped:
		if item == null:
			continue
		var sides := item.get_dice_sides()
		var hex := item.get_rarity_hex()
		var col := item.get_rarity_color()
		match item.special_effect_id:
			&"physical_dice_proc":
				if dmg_type == "physical" and randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": StatTheme.COLOR_STRENGTH})
					logs.append("[color=#%s]%s[/color]: +%d de dano cortante (1d%d)!" % [hex, item.item_name, d, sides])
			&"heavy_armor_crush":
				if enemy_stats.get_value("defense") >= 3:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": StatTheme.COLOR_DEFENSE})
					logs.append("[color=#%s]%s[/color] esmagou a armadura: +%d de dano (1d%d)!" % [hex, item.item_name, d, sides])
			&"crit_dice_bonus":
				if is_crit:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(1.0, 0.86, 0.22, 1.0)})
					logs.append("[color=#%s]%s[/color] (Crítico): +%d perfurante (1d%d)!" % [hex, item.item_name, d, sides])
			&"magic_dice_proc":
				if dmg_type == "magic" and randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": StatTheme.COLOR_INTELLIGENCE})
					logs.append("[color=#%s]%s[/color]: +%d de dano arcano (1d%d)!" % [hex, item.item_name, d, sides])
			&"faith_dice_boost":
				if dmg_type == "magic":
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": StatTheme.COLOR_FAITH})
					logs.append("[color=#%s]%s[/color]: +%d de dano sagrado (1d%d)!" % [hex, item.item_name, d, sides])
			&"first_strike_dice":
				if is_first_hit:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": StatTheme.COLOR_AGILITY})
					logs.append("[color=#%s]%s[/color] (Ataque Surpresa): +%d de dano (1d%d)!" % [hex, item.item_name, d, sides])
			&"every_3_turns_true_dmg":
				if player_attack_count % 3 == 0:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": col})
					logs.append("[color=#%s]%s[/color] (Equilíbrio): +%d de dano puro (1d%d)!" % [hex, item.item_name, d, sides])
			&"burn_ring":
				if randf() <= item.proc_chance:
					enemy_burn_turns = maxi(enemy_burn_turns, 2)
					enemy_burn_dice_sides = maxi(enemy_burn_dice_sides, sides)
					logs.append("[color=#%s]%s[/color] incendiou o inimigo (1d%d fogo por 2 turnos)!" % [hex, item.item_name, sides])
			&"frost_necklace":
				if randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					enemy_stats.apply_debuff("attack", 2, 1)
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(0.42, 0.92, 1.0, 1.0)})
					logs.append("[color=#%s]%s[/color] congelou o inimigo: +%d gelo (1d%d) e -2 Ataque!" % [hex, item.item_name, d, sides])
			&"vampire_amulet":
				var drain := maxi(1, roundi(dealt_damage * item.secondary_value))
				heal_amount += drain
				logs.append("[color=#%s]%s[/color] drenou +%d HP!" % [hex, item.item_name, drain])
			&"storm_orb":
				if randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(1.0, 0.92, 0.25, 1.0)})
					logs.append("[color=#%s]%s[/color] disparou um raio: +%d dano elétrico (1d%d)!" % [hex, item.item_name, d, sides])
			&"clover_talisman":
				if is_crit:
					var c := dice.roll(sides)
					bonus_coins += c
					logs.append("[color=#%s]%s[/color] (Sorte Crítica): +%d moedas extras (1d%d)!" % [hex, item.item_name, c, sides])
			&"geladinho":
				if randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					enemy_accuracy_penalty_turns = maxi(enemy_accuracy_penalty_turns, 1)
					enemy_accuracy_penalty_value = maxi(enemy_accuracy_penalty_value, 15)
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(0.38, 0.92, 1.0, 1.0)})
					logs.append("[color=#%s]%s[/color] deu Dor de Cabeça Gelada: +%d gelo (1d%d) e -15%% precisão inimiga!" % [hex, item.item_name, d, sides])
			&"havaiana_de_pau":
				if is_ranged or is_crit:
					var d := dice.roll(sides)
					extra_damage += d
					enemy_stats.apply_debuff("defense", 2, 2)
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(0.35, 0.76, 1.0, 1.0)})
					logs.append("[color=#%s]%s[/color] acertou em cheio! Trauma (-2 Def) e +%d de dano (1d%d)!" % [hex, item.item_name, d, sides])
			&"conserva_pimenta":
				if is_first_hit:
					enemy_burn_turns = maxi(enemy_burn_turns, 2)
					enemy_burn_dice_sides = maxi(enemy_burn_dice_sides, sides)
					player_stats.apply_buff("attack", 2, 2)
					logs.append("[color=#%s]%s[/color] aplicou Ardência (1d%d fogo por 2 turnos) e te deu +2 Ataque!" % [hex, item.item_name, sides])
			&"dog_caramelo":
				if randf() <= item.proc_chance:
					var d := dice.roll(sides)
					extra_damage += d
					enemy_stats.apply_debuff("attack", 1, 1)
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(1.0, 0.72, 0.28, 1.0)})
					logs.append("[color=#%s]%s[/color] mordeu a canela do inimigo: +%d dano (1d%d) e -1 Ataque!" % [hex, item.item_name, d, sides])
			&"guarana":
				if player_health.current_hp * 2 <= player_health.max_hp:
					var d := dice.roll(sides)
					extra_damage += d
					popups.append({"amount": d, "label": item.item_name, "icon": item.icon, "effect_id": String(item.special_effect_id), "color": Color(0.32, 0.94, 0.42, 1.0)})
					logs.append("[color=#%s]%s[/color] deu gás extra: +%d de dano (1d%d)!" % [hex, item.item_name, d, sides])

	if extra_damage > 0 and enemy_health.current_hp > 0:
		enemy_health.take_damage(extra_damage)
	if heal_amount > 0 and player_health.current_hp > 0:
		player_health.heal(heal_amount)
	if bonus_coins > 0:
		SaveManager.add_coins(bonus_coins)

	return {
		"extra_damage": extra_damage,
		"heal_amount": heal_amount,
		"bonus_coins": bonus_coins,
		"logs": logs,
		"popups": popups,
	}

func on_player_defensive_or_heal(equipped: Array[ItemData], is_heal: bool, player_health: HealthComponent, dice: DiceRoller) -> Dictionary:
	var extra_heal := 0
	var extra_shield := 0
	var logs: Array[String] = []
	for item in equipped:
		if item == null:
			continue
		var sides := item.get_dice_sides()
		var hex := item.get_rarity_hex()
		if item.special_effect_id == &"escudo_bastiao" or item.special_effect_id == &"heal_shield":
			var sh := dice.roll(sides)
			player_health.add_shield(sh)
			extra_shield += sh
			logs.append("[color=#%s]%s[/color]: +%d de Escudo (1d%d)!" % [hex, item.item_name, sh, sides])
		elif is_heal and item.special_effect_id == &"faith_dice_boost":
			var h := maxi(1, int(ceil(float(dice.roll(sides)) * 0.5)))
			player_health.heal(h)
			extra_heal += h
			logs.append("[color=#%s]%s[/color] amplificou a cura: +%d HP!" % [hex, item.item_name, h])
	return {"extra_heal": extra_heal, "extra_shield": extra_shield, "logs": logs}

func on_enemy_attack_hit(equipped: Array[ItemData], dmg_type: String, damage_taken: int, player_health: HealthComponent, dice: DiceRoller) -> Dictionary:
	var prevented := 0
	var healed := 0
	var logs: Array[String] = []
	if player_health.current_hp <= 0:
		return {"prevented": 0, "healed": 0, "logs": logs}

	for item in equipped:
		if item == null:
			continue
		var sides := item.get_dice_sides()
		var hex := item.get_rarity_hex()
		if item.special_effect_id == &"block_physical" and dmg_type == "physical" and randf() <= item.proc_chance:
			var blk := mini(damage_taken, dice.roll(sides))
			if blk > 0:
				player_health.heal(blk)
				prevented += blk
				logs.append("[color=#%s]%s[/color] absorveu %d de dano físico (1d%d)!" % [hex, item.item_name, blk, sides])
		elif item.special_effect_id == &"block_magic" and dmg_type == "magic" and randf() <= item.proc_chance:
			var blk := mini(damage_taken, dice.roll(sides))
			if blk > 0:
				player_health.heal(blk)
				prevented += blk
				logs.append("[color=#%s]%s[/color] reduziu %d de dano mágico (1d%d)!" % [hex, item.item_name, blk, sides])
		elif item.special_effect_id == &"low_hp_heal" and not low_hp_heal_triggered and player_health.current_hp * 2 <= player_health.max_hp:
			low_hp_heal_triggered = true
			var h := dice.roll(sides)
			player_health.heal(h)
			healed += h
			logs.append("[color=#%s]%s[/color] salvou na sombra: +%d HP (1d%d)!" % [hex, item.item_name, h, sides])

	return {"prevented": prevented, "healed": healed, "logs": logs}

func try_resist_debuff(equipped: Array[ItemData]) -> String:
	for item in equipped:
		if item != null and item.special_effect_id == &"filtro_barro":
			if randf() <= item.proc_chance:
				return "[color=#%s]%s[/color] purificou e bloqueou o debuff inimigo!" % [item.get_rarity_hex(), item.item_name]
	return ""

func tick_enemy_burn(enemy_health: HealthComponent, dice: DiceRoller) -> Dictionary:
	if enemy_burn_turns <= 0 or enemy_health.current_hp <= 0:
		return {"damage": 0, "log": ""}
	enemy_burn_turns -= 1
	var dmg := dice.roll(enemy_burn_dice_sides)
	enemy_health.take_damage(dmg)
	return {
		"damage": dmg,
		"log": "[color=orange]Queimadura causou %d de dano de fogo (1d%d)![/color]" % [dmg, enemy_burn_dice_sides],
	}

func consume_enemy_accuracy_penalty() -> int:
	if enemy_accuracy_penalty_turns <= 0:
		return 0
	enemy_accuracy_penalty_turns -= 1
	var val := enemy_accuracy_penalty_value
	if enemy_accuracy_penalty_turns <= 0:
		enemy_accuracy_penalty_value = 0
	return val

func on_battle_won(equipped: Array[ItemData], player_health: HealthComponent, dice: DiceRoller) -> Dictionary:
	var healed := 0
	var logs: Array[String] = []
	for item in equipped:
		if item == null:
			continue
		var sides := item.get_dice_sides()
		var hex := item.get_rarity_hex()
		if item.special_effect_id in [&"post_battle_heal", &"vampire_amulet", &"filtro_barro"]:
			var h := dice.roll(sides)
			var before := player_health.current_hp
			player_health.heal(h)
			var actual := player_health.current_hp - before
			if actual > 0:
				healed += actual
				logs.append("[color=#%s]%s[/color]: +%d HP após a vitória (1d%d)!" % [hex, item.item_name, actual, sides])
	return {"healed": healed, "logs": logs}

static func calculate_sacrifice_heal(item: ItemData, max_hp: int, dice: DiceRoller) -> Dictionary:
	var ratio := item.get_sacrifice_heal_ratio()
	var base_heal := maxi(1, roundi(float(max_hp) * ratio))
	var sides := item.get_dice_sides()
	var dice_roll := dice.roll(sides)
	var is_pacoquita := item.special_effect_id == &"pacoquita"
	var dice_bonus := dice_roll * 2 if is_pacoquita else dice_roll
	return {
		"total": base_heal + dice_bonus,
		"base": base_heal,
		"dice_roll": dice_roll,
		"dice_bonus": dice_bonus,
		"sides": sides,
		"is_pacoquita": is_pacoquita,
	}
