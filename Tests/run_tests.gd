extends Node

var failures: int = 0
var checks: int = 0
var failure_messages: Array[String] = []
var level_up_displays: int = 0
var overlap_seen: bool = false
var warrior: ClassData = preload("res://Scripts/resources/Warrior.tres")
var potion: ItemData = preload("res://Scripts/resources/Items/potion_small.tres")

func _ready() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		failure_messages.append(message)
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func wait_until(predicate: Callable, message: String, seconds: float = 12.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		var scene = get_tree().current_scene
		if scene is BattleController3D and scene.ui.level_up_panel.visible:
			overlap_seen = overlap_seen or scene.ui.loot_panel.visible
			if not scene.ui.level_up_panel.continue_button.disabled:
				level_up_displays += 1
				scene.ui.level_up_panel.continue_button.pressed.emit()
		await get_tree().process_frame
	var success: bool = predicate.call()
	check(success, message)
	return success

func _run() -> void:
	seed(424242)
	# Every run gets an isolated folder; never load or overwrite real player saves.
	SaveManager.save_directory = "res://.test-output/saves_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(SaveManager.save_directory)
	_test_progression()
	_test_stats()
	_test_crit_bag()
	_test_profiles()
	await _test_flow()
	_test_items_rarity_and_sacrifice()
	_test_quick_start()
	_test_localization()
	_test_mage_early_buff()
	_test_ux_and_web_compliance()
	# Let the headless audio backend release active MP3 playbacks before shutdown.
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await get_tree().create_timer(1.0).timeout
	var summary := "RESULT: %d checks, %d failures" % [checks, failures]
	print(summary)
	var log_file := FileAccess.open("res://.test-output/last_result.txt", FileAccess.WRITE)
	if log_file != null:
		log_file.store_line(summary)
		for msg in failure_messages:
			log_file.store_line("FAIL: " + msg)
		log_file.close()
	get_tree().quit(1 if failures else 0)

func _test_progression() -> void:
	var rules = preload("res://Scripts/resources/progression_rules.gd")
	check(rules.xp_required(1) == 30 and rules.xp_required(5) == 90 and rules.xp_required(10) == 165, "XP thresholds grow independently of rewards")
	check(rules.encounter_xp(12) == 12, "Enemy XP is not multiplied by player level")
	for level in [1, 5, 10, 50, 100]:
		var minimum := 2 + rules.coin_bonus(level)
		for roll in range(30):
			var reward: int = rules.coin_reward(level)
			if reward < minimum or reward > 7:
				check(false, "Coin reward stays within bounds")
				return
	check(true, "Even high-level enemies award at most seven coins")
	GameState.current_level = 1
	GameState.current_xp = 0
	GameState.add_xp(12)
	GameState.add_xp(12)
	check(GameState.current_level == 1, "Two ordinary encounters no longer guarantee a level")
	GameState.add_xp(90)
	check(GameState.current_level == 3 and GameState.current_xp == 39, "Multi-level XP preserves the correct remainder")
	GameState.reset_run()

func _test_stats() -> void:
	var stats := StatsComponent.new()
	var attributes := {"strength": 6, "intelligence": 2, "faith": 3, "agility": 3}
	stats.setup_from_class(warrior, attributes)
	check(stats.get_value("attack") == 8, "Warrior includes strength in attack")
	stats.apply_buff("strength", 5, 3)
	check(stats.get_value("attack") == 13, "Strength buff changes Warrior damage")
	stats.apply_buff("agility", 1, 3)
	check(stats.get_value("defense") == 3, "Agility buff crosses rounding boundary")
	stats.tick_buffs()
	stats.tick_buffs()
	stats.tick_buffs()
	check(stats.get_value("defense") == 2, "Buff expires")
	stats.apply_level_up(2, 1, 1, 1)
	var reloaded := StatsComponent.new()
	reloaded.setup_from_class(warrior, {"strength": 8, "intelligence": 3, "faith": 4, "agility": 4})
	check(stats.stats == reloaded.stats, "Level-up and reloaded derived stats agree")
	var health := HealthComponent.new()
	var deaths := [0]
	health.died.connect(func(): deaths[0] += 1)
	health.setup(3)
	health.take_damage(3)
	health.take_damage(3)
	health.heal(10)
	check(deaths[0] == 1 and health.current_hp == 0, "Death only emits once and healing cannot resurrect")
	stats.free()
	reloaded.free()
	health.free()

func _test_crit_bag() -> void:
	var attacker_stats := StatsComponent.new()
	var attacker_health := HealthComponent.new()
	var target_stats := StatsComponent.new()
	var target_health := HealthComponent.new()
	var combat := CombatComponent.new()
	combat.stats_component = attacker_stats
	combat.health_component = attacker_health
	combat.crit_bag_size = 8
	combat.crit_marbles = 2
	combat.scale_crit_with_agility = false
	attacker_stats.setup_from_class(warrior, {"strength": 6, "intelligence": 2, "faith": 3, "agility": 3})
	attacker_health.setup(30)
	target_stats.setup_from_class(warrior, {"strength": 4, "intelligence": 2, "faith": 2, "agility": 2})
	target_health.setup(500)
	var atk := AttackData.new()
	atk.effect_type = "damage"
	atk.power_multiplier = 1.0
	atk.accuracy = 100
	var crits_first_bag := 0
	var crits_second_bag := 0
	for i in range(8):
		var res := combat.execute_attack(atk, target_stats, target_health, true)
		if bool(res.get("is_critical", false)):
			crits_first_bag += 1
	for i in range(8):
		var res := combat.execute_attack(atk, target_stats, target_health, true)
		if bool(res.get("is_critical", false)):
			crits_second_bag += 1
	check(crits_first_bag == 2 and crits_second_bag == 2, "Marble Bag guarantees exact 2 crits per 8-hit cycle")
	combat.crit_bag_size = 20
	combat.crit_marbles = 4
	combat.scale_crit_with_agility = true
	attacker_stats.setup_from_class(warrior, {"strength": 6, "intelligence": 2, "faith": 3, "agility": 99})
	check(combat.get_effective_crit_marbles() == 7, "Critical chance is capped at 35% (7/20 marbles)")
	combat.free()
	attacker_stats.free()
	attacker_health.free()
	target_stats.free()
	target_health.free()

func _test_items_rarity_and_sacrifice() -> void:
	var previous_locale := LocalizationManager.get_language()
	LocalizationManager.set_language("pt_BR", false)
	# 1. Catálogo, raridades e nomes BR aprovados
	var expected_br := {
		"geladinho": "Geladinho",
		"havaiana_de_pau": "Havaiana de Pau",
		"conserva_pimenta": "Conserva de pimenta",
		"cafezin": "Cafezin",
		"filtro_barro": "Filtro de Barro",
		"dog_caramelo": "Pingente do Dog caramelo",
		"pacoquita": "Paçoquita",
		"guarana": "Guaraná",
	}
	for id in expected_br.keys():
		var br_item := ItemCatalog.get_item(id, "epic")
		check(br_item != null and br_item.item_name == expected_br[id] and br_item.get_dice_sides() == 12, "Catalog item %s matches name and d12 epic dice" % id)

	# 2. Poções com raridade e dado atrelado (d4, d6, d12, d20)
	var p_com := ItemCatalog.get_item("potion", "common")
	var p_rar := ItemCatalog.get_item("potion", "rare")
	var p_epi := ItemCatalog.get_item("potion", "epic")
	var p_len := ItemCatalog.get_item("potion", "legendary")
	check(p_com.min_base_value == 1 and p_com.max_base_value == 3 and p_com.get_dice_sides() == 4, "Common potion uses 1-3 + d4")
	check(p_rar.min_base_value == 3 and p_rar.max_base_value == 7 and p_rar.get_dice_sides() == 6, "Rare potion uses 3-7 + d6")
	check(p_epi.min_base_value == 8 and p_epi.max_base_value == 10 and p_epi.get_dice_sides() == 12, "Epic potion uses 8-10 + d12")
	check(p_len.min_base_value == 10 and p_len.max_base_value == 20 and p_len.get_dice_sides() == 20, "Legendary potion uses 10-20 + d20")
	check(is_equal_approx(ItemCatalog.LOOT_CONSUMABLE_CHANCE, 0.65), "Loot drop split is 65% consumables / 35% equipment")

	# 3. 3 slots fixos + bônus passivos (defesa física, mágica, HP e dano)
	check(SaveManager.create_new_profile("EquipTest"), "Create equipment test profile")
	GameState.start_new_run()
	var def_item := ItemCatalog.get_item("escudo_bastiao", "rare")
	var atk_item := ItemCatalog.get_item("espada_veterano", "epic")
	var esp_item := ItemCatalog.get_item("pacoquita", "legendary")
	GameState.equip_item(def_item)
	GameState.equip_item(atk_item)
	GameState.equip_item(esp_item)
	check(GameState.get_equipped_count() == 3, "Three fixed equipment slots can be filled")
	var st := StatsComponent.new()
	st.setup_from_class(warrior, {"strength": 6, "intelligence": 2, "faith": 2, "agility": 4})
	var base_def := st.get_value("defense")
	var base_mdef := st.get_value("magic_defense")
	var base_hp := st.get_value("max_hp")
	st.set_equipment_bonuses(GameState.get_equipped_list())
	check(st.get_value("defense") == base_def + def_item.bonus_defense, "Defense item adds physical defense")
	check(st.get_value("magic_defense") == base_mdef + def_item.bonus_magic_defense, "Defense item adds magic defense")
	check(st.get_value("max_hp") == base_hp + esp_item.bonus_max_hp, "Paçoquita adds max HP")
	st.free()

	# 4. Cálculo de cura por sacrifício escalado + dobro da Paçoquita
	var dice := DiceRoller.new()
	var sac := EquipmentEffects.calculate_sacrifice_heal(esp_item, 20, dice)
	check(bool(sac["is_pacoquita"]) and int(sac["base"]) == 10 and int(sac["dice_bonus"]) == int(sac["dice_roll"]) * 2, "Paçoquita doubles sacrifice dice bonus")
	dice.free()

	# 5. Permadeath limpa equipados + mochila, mas mantém Baú/Estoque
	var stash_relic := ItemCatalog.get_item("havaiana_de_pau", "legendary")
	SaveManager.add_to_stash(stash_relic)
	GameState.add_item(potion)
	check(SaveManager.get_saved_backpack().size() == 1 and SaveManager.get_saved_stash().size() == 1, "Backpack and stash saved before death")
	check(SaveManager.clear_active_run(), "Permadeath clears active run")
	check(SaveManager.get_saved_backpack().is_empty(), "Permadeath wipes backpack items")
	var eq_after := SaveManager.get_saved_equipped()
	check(eq_after["defense"] == null and eq_after["attack"] == null and eq_after["special"] == null, "Permadeath wipes equipped items")
	var stash_after := SaveManager.get_saved_stash()
	check(stash_after.size() == 1 and stash_after[0].item_name == "Havaiana de Pau", "Permadeath preserves stash items")
	GameState.reset_run()
	LocalizationManager.set_language(previous_locale, false)

func _test_profiles() -> void:
	check(SaveManager.create_new_profile("Regression"), "Create profile")
	SaveManager.add_coins(100)
	check(not SaveManager.create_new_profile("regression"), "Duplicate names cannot overwrite a profile")
	check(SaveManager.get_coins() == 100, "Duplicate creation preserves coins")
	check(not SaveManager.create_new_profile("../escape"), "Reject profile path traversal")
	GameState.start_new_run()
	GameState.set_selected_class(warrior)
	GameState.set_rolled_attributes({"strength": 6, "intelligence": 2, "faith": 3, "agility": 3})
	GameState.current_level = 3
	GameState.current_xp = 7
	GameState.add_item(potion)
	check(SaveManager.save_active_run(warrior, GameState.rolled_attributes), "Save a living character")
	GameState.rolled_attributes.strength = 99
	check(SaveManager.profile_data.active_attributes.strength == 6, "Save snapshot does not alias live attributes")
	check(SaveManager.load_profile("Regression"), "Reload profile")
	check(GameState.current_level == 3 and GameState.current_xp == 7 and GameState.inventory.size() == 1, "Reload level, XP and backpack")
	var file := FileAccess.open(SaveManager.save_directory.path_join("Invalid.save"), FileAccess.WRITE)
	file.store_var(["not a profile"])
	file.close()
	check(not SaveManager.load_profile("Invalid") and SaveManager.current_profile_name == "Regression", "Invalid save leaves active profile intact")
	file = FileAccess.open(SaveManager.save_directory.path_join("Legacy.save"), FileAccess.WRITE)
	file.store_var({"coins": 12, "backpack": 2, "stash": [potion.resource_path]})
	file.close()
	check(SaveManager.load_profile("Legacy") and SaveManager.get_backpack_limit() == 4 and SaveManager.get_saved_stash().size() == 1, "Migrate earlier save keys")
	check(SaveManager.create_new_profile("Flow"), "Create isolated integration profile")

func _test_flow() -> void:
	var lobby = preload("res://Scenes/3D/lobby_3d.tscn").instantiate()
	get_tree().root.add_child(lobby)
	# Keep this test runner alive while real scene transitions replace the game scene.
	get_tree().current_scene = lobby
	await get_tree().create_timer(2.7).timeout
	check(lobby.title_ui.visible, "Game opens on 3D title menu")
	lobby.title_ui.config_requested.emit()
	check(lobby.settings_ui.visible, "Settings opens from title")
	lobby.settings_ui.back_requested.emit()
	lobby.title_ui.new_game_requested.emit()
	check(lobby.save_ui.visible, "New game requires a profile")
	lobby.save_ui.new_profile_input.text = "UIFlow"
	lobby.save_ui.create_button.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	check(lobby.creation_ui.visible and SaveManager.current_profile_name == "UIFlow", "Create profile opens class selection")
	lobby.creation_ui._on_class_chosen(warrior)
	lobby.creation_ui.confirm_button.pressed.emit()
	await get_tree().create_timer(0.9).timeout
	var roll = lobby.roll_ui
	roll._on_roll_all_button_pressed()
	check(roll.is_rolling and roll.confirm_button.disabled and roll.back_button.disabled, "Roll animation locks conflicting controls")
	if not await wait_until(func(): return not roll.is_rolling, "Roll all attributes completes", 20.0):
		return
	check(roll._all_rolled(), "Every attribute has a value")
	roll.confirm_button.pressed.emit()
	await get_tree().create_timer(1.0).timeout
	check(lobby.main_ui.visible and GameState.can_enter_battle(), "Character reaches lobby ready for combat")
	var kit_bag_count := GameState.inventory.size()
	var kit_eq_count := GameState.get_equipped_count()
	check(kit_bag_count >= 1 and kit_eq_count >= 1, "Class starting kit populates backpack and equipment")
	SaveManager.add_coins(100)
	GameState.add_item(potion)
	lobby.stash_ui.refresh_from_profile()
	lobby.stash_ui.move_backpack_to_stash(potion)
	check(GameState.inventory.size() == kit_bag_count and SaveManager.get_saved_stash().size() == 1, "Transfer backpack to stash")
	lobby.stash_ui.move_stash_to_backpack(potion)
	check(GameState.inventory.size() == kit_bag_count + 1 and SaveManager.get_saved_stash().is_empty(), "Transfer stash to backpack")
	var card := Control.new()
	lobby.stash_ui.add_child(card)
	check(lobby.stash_ui.buy_item(potion, card), "Shop purchase succeeds")
	check(SaveManager.get_coins() == 100 - potion.cost and SaveManager.get_saved_backpack().size() == kit_bag_count + 2, "Purchase persists coins and item together")
	# Testa venda no estoque e retorno de moeda
	var coins_before_sell := SaveManager.get_coins()
	lobby.stash_ui._sell_item(potion, "backpack")
	check(SaveManager.get_coins() == coins_before_sell + maxi(1, int(potion.cost / 2)) and GameState.inventory.size() == kit_bag_count + 1, "Sell item from backpack in camp")
	lobby.battle_button.pressed.emit()
	if not await wait_until(func(): return get_tree().current_scene is BattleController3D, "Enter battle through lobby button"):
		return
	var battle: BattleController3D = get_tree().current_scene
	if not await wait_until(func(): return battle.phase == battle.Phase.PLAYER, "Enemy entrance finishes before actions unlock"):
		return
	battle.loot_pool.clear()
	var item_count := GameState.inventory.size()
	battle.use_item_from_inventory(potion)
	check(GameState.inventory.size() == item_count, "Full-health potion is not consumed")
	# Exercise a real enemy turn following a consumable, with deterministic damage.
	battle.player_node.health_component.shield = 0
	battle.player_node.health_component.take_damage(2)
	battle.enemy_node.stats_component.stats.attack = 1
	await battle.use_item_from_inventory(potion)
	check(battle.phase == battle.Phase.PLAYER and GameState.inventory.size() == item_count - 1, "Potion consumes one item and enemy turn returns control")
	check(battle.player_node.health_component.current_hp == battle.player_node.health_component.max_hp - 1, "Enemy attack deals damage after item use")
	var unused_dice := preload("res://Scripts/resources/Items/dice_6.tres")
	GameState.add_item(unused_dice)
	battle.use_item_from_inventory(unused_dice)
	check(unused_dice in GameState.inventory and battle.phase == battle.Phase.PLAYER, "Unimplemented item cannot consume itself or a turn")
	var initial_coins := SaveManager.get_coins()
	# Hit the actual attack action repeatedly while the same enemy is dying.
	battle.enemy_node.health_component.current_hp = 1
	battle.player_attack()
	battle.player_attack()
	battle.player_attack()
	if not await wait_until(func(): return battle.phase == battle.Phase.PLAYER, "First reward resolves and next enemy arrives"):
		return
	check(GameState.encounters_won == 1 and SaveManager.get_coins() > initial_coins, "Rapid attacks produce one victory and reward")
	for encounter in range(2, 6):
		battle.enemy_node.health_component.current_hp = 1
		battle.player_attack()
		var expected_phase := battle.Phase.CAMP if encounter == 5 else battle.Phase.PLAYER
		if not await wait_until(func(): return battle.phase == expected_phase, "Encounter %d completes" % encounter):
			return
	check(GameState.current_level > 1, "Combat grants XP and levels")
	check(level_up_displays > 0 and not overlap_seen, "Level-up waits for confirmation without overlapping loot")
	check(battle.ui.camp_back_button.visible, "Camp exposes a dedicated return button")
	check(not battle.enemy_node.visible, "Fifth victory opens safe camp")
	battle.player_attack()
	if not await wait_until(func(): return battle.phase == battle.Phase.PLAYER, "Advance leaves camp for sixth encounter"):
		return
	check(battle.enemy_node.visible, "Enemy becomes visible again after camp")
	# Resolve a pending drop twice, as with rapid double clicks on the loot panel.
	battle.pending_loot = potion
	battle._enter_phase(battle.Phase.LOOT)
	var coins_before_loot := SaveManager.get_coins()
	battle._on_loot_decision("sell", potion)
	battle._on_loot_decision("sell", potion)
	if not await wait_until(func(): return battle.phase in [battle.Phase.PLAYER, battle.Phase.CAMP], "Loot choice advances once"):
		return
	check(SaveManager.get_coins() == coins_before_loot + maxi(1, int(potion.cost / 2)), "Duplicate loot choice cannot pay twice")
	# Safe return, save, reload and re-enter with the same living character.
	battle._setup_peaceful_room()
	battle._enter_phase(battle.Phase.CAMP)
	battle.player_escape()
	check(battle.phase == battle.Phase.FINISHED, "Safe return ends expedition")
	var saved_level := GameState.current_level
	var saved_xp := GameState.current_xp
	battle.player_escape()
	if not await wait_until(func(): return get_tree().current_scene is LobbyController3D, "Return to 3D lobby"):
		return
	lobby = get_tree().current_scene
	check(GameState.current_level == saved_level and GameState.current_xp == saved_xp, "Safe return preserves level and XP")
	check(SaveManager.load_profile("UIFlow"), "Reload rewarded character")
	check(GameState.current_level == saved_level and GameState.current_xp == saved_xp, "Saved rewards survive reload")
	await get_tree().create_timer(0.8).timeout
	lobby.battle_button.pressed.emit()
	if not await wait_until(func(): return get_tree().current_scene is BattleController3D, "Re-enter expedition"):
		return
	battle = get_tree().current_scene
	if not await wait_until(func(): return battle.phase == battle.Phase.PLAYER, "Re-entered battle is ready"):
		return
	var coins_before_death := SaveManager.get_coins()
	SaveManager.profile_data.backpack_level = 3
	# Testa sacrifício de Traço (Último Suspiro) antes da morte definitiva
	GameState.unequip_slot("defense")
	var test_trait := ItemCatalog.get_item("geladinho", "rare")
	GameState.equip_item(test_trait)
	battle._sync_player_equipment_stats(true)
	battle.player_node.health_component.take_damage(99999)
	check(battle.phase == battle.Phase.SACRIFICE and battle._sacrifice_pending, "Fatal damage with equipped item triggers Last Breath sacrifice modal")
	await battle._set_turn("enemy")
	check(battle.phase == battle.Phase.SACRIFICE and battle._sacrifice_pending, "Enemy turns remain paused while sacrifice modal is open")
	battle.resolve_sacrifice("special")
	check(battle.phase == battle.Phase.PLAYER and battle.player_node.health_component.current_hp > 0 and GameState.get_equipped_count() == 0 and is_equal_approx(battle.player_node.sprite.modulate.a, 1.0), "Sacrificing equipped item revives player, restores sprite visibility and destroys item")
	# Agora sem itens equipados, morte definitiva apaga personagem, mochila e equipados
	SaveManager.add_to_stash(ItemCatalog.get_item("cafezin", "epic"))
	battle.player_node.health_component.take_damage(99999)
	check(SaveManager.profile_data.active_class_path == "", "Death clears save before animation completes")
	check(GameState.current_level == 1 and GameState.current_xp == 0 and GameState.selected_class == null, "Death resets character level and XP")
	check(SaveManager.load_profile("UIFlow") and GameState.selected_class == null, "Reload after death cannot resurrect character")
	check(SaveManager.get_saved_backpack().is_empty() and SaveManager.get_saved_stash().size() == 1, "Death wipes backpack and preserves stash")
	check(SaveManager.get_coins() == coins_before_death and SaveManager.get_backpack_limit() == 5, "Death preserves coins and permanent backpack upgrade")
	await get_tree().create_timer(1.7).timeout
	battle.player_escape()
	if not await wait_until(func(): return get_tree().current_scene is LobbyController3D, "Death returns to character creation"):
		return
	lobby = get_tree().current_scene
	check(lobby.creation_ui.visible and GameState.current_level == 1, "Next character starts at level one")
	check(is_equal_approx(lobby.player_node.sprite.modulate.a, 1.0), "New player instance does not inherit death fade")
	await get_tree().create_timer(0.8).timeout
	get_tree().current_scene = null
	lobby.queue_free()
	await get_tree().process_frame


func _test_quick_start() -> void:
	var previous_dir := SaveManager.save_directory
	var previous_profile := SaveManager.current_profile_name
	SaveManager.save_directory = "res://.test-output/quick_start_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(SaveManager.save_directory)
	SaveManager.current_profile_name = ""
	GameState.reset_run()

	check(GameState.prepare_quick_start(), "Quick start creates default profile and prepares battle-ready hero")
	check(SaveManager.current_profile_name == SaveManager.DEFAULT_QUICK_START_PROFILE, "Quick start uses default profile name when none exist")
	check(GameState.can_enter_battle() and GameState.is_quick_start_tutorial, "Quick start enables immediate battle entry and tutorial flag")
	check(GameState.selected_class != null and GameState.has_rolled_attributes(), "Quick start selects class and rolls valid attributes")

	# Calling quick start again with an existing active run keeps it and skips tutorial flag
	check(GameState.prepare_quick_start(), "Quick start reuses active run on subsequent click")
	check(not GameState.is_quick_start_tutorial, "Subsequent quick start disables tutorial flag")

	SaveManager.save_directory = previous_dir
	SaveManager.current_profile_name = previous_profile
	GameState.reset_run()


func _test_localization() -> void:
	var previous_locale := LocalizationManager.get_language()
	LocalizationManager.set_language("en", false)
	check(LocalizationManager.get_language() == "en", "LocalizationManager switches to English")
	check(TranslationServer.translate("JOGAR AGORA") == "PLAY NOW", "Title CTA translates to PLAY NOW")

	var all_translated := true
	for item_id in ItemCatalog.get_all_base_ids():
		var item := ItemCatalog.get_item(item_id, "common")
		if item == null or item.item_name.is_empty() or item.description.is_empty():
			all_translated = false
		if "%d" in item.description or "%s" in item.description:
			all_translated = false
	check(all_translated, "All 29 ItemCatalog items build cleanly in English without format errors")

	var pacoquita_en := ItemCatalog.get_item("pacoquita", "common")
	check(pacoquita_en.item_name == "Sweet Peanut Treat" and "Too good to waste" in pacoquita_en.description, "Paçoquita uses approved Option B in English")
	var chancla_en := ItemCatalog.get_item("havaiana_de_pau", "common")
	check(chancla_en.item_name == "La Chancla", "Havaiana de Pau uses approved Option A (La Chancla)")
	var dog_en := ItemCatalog.get_item("dog_caramelo", "common")
	check(dog_en.item_name == "Stray Mutt Pendant", "Dog Caramelo uses approved Option A")

	LocalizationManager.set_language("pt_BR", false)
	var pacoquita_pt := ItemCatalog.get_item("pacoquita", "common")
	check(pacoquita_pt.item_name == "Paçoquita", "Switching back to pt_BR refreshes ItemCatalog cache")
	check(LocalizationManager.toggle_language(false) == "en", "toggle_language flips from pt_BR to en")

	var settings_scene := preload("res://Scenes/main/SettingsScene.tscn").instantiate()
	add_child(settings_scene)
	check(settings_scene.get("language_option") != null, "SettingsScene exposes in-game language selector")
	settings_scene.queue_free()

	LocalizationManager.set_language(previous_locale, false)


func _test_mage_early_buff() -> void:
	var mage: ClassData = preload("res://Scripts/resources/Mage.tres")
	var fire_bolt: AttackData = preload("res://Scripts/resources/Attacks/mage_fire_bolt.tres")
	check(mage.base_hp >= 8 and mage.base_attack >= 3 and mage.base_defense >= 1, "Mage early-game base stats are buffed")
	check(fire_bolt.flat_bonus >= 1, "Mage Fire Bolt includes +1 flat bonus damage")


func _test_ux_and_web_compliance() -> void:
	check(SceneTransition.has_method("change_scene_void"), "SceneTransition provides void defeat transition")
	check(AudioManager.get("_web_audio_unlocked") != null, "AudioManager supports safe web audio unlock gate")

	var ui_layer := preload("res://Scenes/run/ui_layer.tscn").instantiate()
	add_child(ui_layer)
	var battle_ui := ui_layer.get_node("BattleUI") as BattleUI
	var mage: ClassData = preload("res://Scripts/resources/Mage.tres")
	battle_ui.setup_attacks(mage.attacks, [0, 4, 3, 5])
	var first_btn := battle_ui.move_buttons[0]
	var role_lbl := first_btn.get_node_or_null("CardMargin/CardVBox/TopRow/RoleBadge") as Label
	var summary_lbl := first_btn.get_node_or_null("CardMargin/CardVBox/SummaryLabel")
	var uses_lbl := first_btn.get_node_or_null("CardMargin/CardVBox/TopRow/UsesLabel") as Label
	check(role_lbl != null and not role_lbl.text.is_empty(), "Attack card shows clear role badge")
	check(summary_lbl != null and not str(summary_lbl.get("text")).is_empty(), "Attack card shows instant tactical summary")
	check(uses_lbl != null and uses_lbl.text == "", "Unlimited attack card omits infinity symbol")

	var sacrificed := [ItemCatalog.get_item("pacoquita", "rare")]
	var lost := [ItemCatalog.get_item("potion", "common"), ItemCatalog.get_item("gibao_couro", "common")]
	battle_ui.show_game_over_modal({
		"class_name": "Mago",
		"level": 4,
		"victories": 7,
		"sacrificed_items": sacrificed,
		"lost_items": lost,
	})
	check(battle_ui._game_over_overlay != null and battle_ui._game_over_overlay.visible, "Game Over modal renders on defeat")
	battle_ui.hide_game_over_modal()

	# Stacking & simultaneous buffs
	var buff_stats := StatsComponent.new()
	buff_stats.setup_from_class(warrior, {"strength": 6, "intelligence": 2, "faith": 2, "agility": 4})
	var base_atk := buff_stats.get_value("attack")
	var base_def := buff_stats.get_value("defense")
	buff_stats.apply_buff("strength", 3, 3)
	buff_stats.apply_buff("strength", 3, 3)
	buff_stats.apply_buff("defense", 3, 2)
	check(buff_stats.get_active_buffs().size() == 2, "Different-stat buffs remain active simultaneously")
	check(buff_stats.get_value("attack") == base_atk + 6, "Same-stat buffs stack their bonus")
	check(buff_stats.get_value("defense") == base_def + 3, "Secondary buff applies alongside stacked primary buff")
	buff_stats.tick_buffs()
	buff_stats.tick_buffs()
	check(buff_stats.get_active_buffs().size() == 1 and buff_stats.get_value("defense") == base_def and buff_stats.get_value("attack") == base_atk + 6, "Shorter buff expires without removing longer stacked buff")
	buff_stats.free()

	var prev_loc := LocalizationManager.get_language()
	LocalizationManager.set_language("en", false)
	check(TranslationServer.translate("Sua vez") == "Your Turn" and TranslationServer.translate("ESP") == "SPC", "Top turn banner and ESP badge translate cleanly to English")
	LocalizationManager.set_language(prev_loc, false)

	ui_layer.queue_free()
