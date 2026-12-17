class_name BattleController3D
extends Node3D

const Progression = preload("res://Scripts/resources/progression_rules.gd")
const ItemVFX3D = preload("res://Scenes/3D/VFX/item_vfx_3d.gd")

signal battle_started
signal turn_changed(current_turn: String)
signal battle_finished(player_won: bool)

@onready var player_node: PlayerActor3D = $PlayerActor3D
@onready var player_anchor: Marker3D = $PlayerActor3D/HealthBarAnchor
@onready var enemy_node: EnemyActor3D = $EnemyActor3D
@onready var enemy_anchor: Marker3D = $EnemyActor3D/HealthBarAnchor

@onready var dice_roller: DiceRoller = $DiceRoller
@onready var ui: BattleUI = $UILayer/BattleUI

@export var enemy_pool: Array[EnemyData] = []
@export var elite_enemy_pool: Array[EnemyData] = []
@export var damage_text_scene: PackedScene
@export var loot_pool: Array[ItemData] = []
@export_range(0.0, 1.0) var backpack_drop_chance: float = 0.05

# --- SFX ---
@export_group("SFX")
@export var attack_sfx: AudioStream
@export var hurt_sfx: AudioStream
@export var dice_sfx: AudioStream
@export var item_sfx: AudioStream
@export var heal_sfx: AudioStream

# --- VFX ---
@export_group("VFX")
@export var slash_effect_scene: PackedScene = preload("res://Scenes/3D/VFX/slash_effect_3d.tscn")
@export var projectile_scene: PackedScene = preload("res://Scenes/3D/VFX/projectile_3d.tscn")

var current_level: int = 1
var current_turn: String = "player"
var battle_active: bool = false
var action_in_progress: bool = false
@onready var main_camera: Camera3D = $Camera3D

enum Phase { SPAWNING, PLAYER, ENEMY, RESOLVING, LEVEL_UP, LOOT, CAMP, SACRIFICE, FINISHED }
var equipment_effects: EquipmentEffects = EquipmentEffects.new()
var _sacrifice_pending: bool = false
var _sacrificed_items_run: Array[ItemData] = []
var level_up_queue: Array[Dictionary] = []
var phase: Phase = Phase.SPAWNING
var is_peaceful_room: bool = false
var pending_loot: ItemData
var enemy_defeat_pending: bool = false
var last_camp_encounter: int = 0
var next_battle_is_elite: bool = false
var rounds_since_last_elite: int = 3
var elites_defeated_in_run: int = 0
var pending_elite_enemy: EnemyData = null
var buff_just_applied: bool = false
var attack_uses_remaining: Array[int] = []
var _elite_intro_active: bool = false
var _elite_intro_waiting_confirm: bool = false
var _elite_intro_confirmed: bool = false

# --- Mecânicas únicas dos Elites ---
var _elite_turn_count: int = 0
var _werewolf_blood_moon: bool = false
var _werewolf_double_ready: bool = false
var _gorgon_petrify_stacks: int = 0
var _player_petrified_turns: int = 0
var _yamabushi_stance: String = "storm"
var _karasu_in_shadows: bool = false
var _player_braced_for_ambush: bool = false

const ENEMY_TURN_DELAY := 2
const ELITE_MIN_BREATHER_ROUNDS := 3
const ELITE_SPAWN_CHANCE := 0.38

func _ready() -> void:
	AudioManager.play_battle_music()
	ui.set_controller(self)
	ui.attack_pressed.connect(player_attack)
	if ui.has_signal("attack_selected"):
		ui.attack_selected.connect(player_use_attack)
	ui.escape_pressed.connect(player_escape)
	ui.loot_decision_made.connect(_on_loot_decision)

	start_battle()

func _process(_delta: float) -> void:
	if not battle_active or main_camera == null or _elite_intro_active:
		return

	_update_floating_health_bars()

func _input(event: InputEvent) -> void:
	if not _elite_intro_active or not _elite_intro_waiting_confirm:
		return
	var clicked: bool = event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT
	var accepted: bool = event.is_action_pressed("ui_accept")
	if clicked or accepted:
		_elite_intro_confirmed = true
		get_viewport().set_input_as_handled()

func _setup_peaceful_room() -> void:
	battle_active = true
	enemy_node.hide()
	enemy_node.stats_component.clear_buffs()
	enemy_node.stats_component.aura_changed.emit("none", "")
	if ui.has_method("set_elite_mechanic_hint"):
		ui.set_elite_mechanic_hint("")
	if is_instance_valid(player_node) and player_node.sprite != null:
		player_node.sprite.modulate = Color.WHITE
	ui.set_enemy_bar_visible(false)
	_reset_attack_uses()
	_reset_elite_state()
	_refresh_status_badges()
	ui.update_expedition_progress(GameState.encounters_won, true, next_battle_is_elite)

	ui.attack_button.disabled = false
	ui.attack_button.text = tr("AVANÇAR")
	ui.escape_button.text = "RETORNAR (Seguro)"
	ui.camp_back_button.show()

	ui.log_str("[color=green]ACAMPAMENTO SEGURO[/color]")
	if next_battle_is_elite:
		if pending_elite_enemy != null:
			var epithet := " — %s" % pending_elite_enemy.elite_epithet if not pending_elite_enemy.elite_epithet.is_empty() else ""
			ui.log_str("[color=orange]Prepare-se! %s%s aguarda na próxima batalha.[/color]" % [pending_elite_enemy.display_name, epithet])
		else:
			ui.log_str("[color=orange]Prepare-se! Um Inimigo Elite aguarda na próxima batalha.[/color]")
	ui.log_str("Usos de ataque restaurados. Use itens, RETORNE ao lobby sem punições, ou clique em AVANÇAR para continuar.")


func _update_floating_health_bars() -> void:
	if is_instance_valid(player_node) and player_node.visible:
		var player_screen_pos: Vector2 = main_camera.unproject_position(player_anchor.global_position)
		if not main_camera.is_position_behind(player_anchor.global_position):
			ui.set_player_bar_position(player_screen_pos)
			ui.set_player_bar_visible(true)
		else:
			ui.set_player_bar_visible(false)

	if is_instance_valid(enemy_node) and enemy_node.visible:
		var enemy_screen_pos: Vector2 = main_camera.unproject_position(enemy_anchor.global_position)
		if not main_camera.is_position_behind(enemy_anchor.global_position):
			ui.set_enemy_bar_position(enemy_screen_pos)
			ui.set_enemy_bar_visible(true)
		else:
			ui.set_enemy_bar_visible(false)
func start_battle() -> void:
	if not GameState.can_enter_battle():
		SceneTransition.change_scene("res://Scenes/3D/lobby_3d.tscn")
		return
	battle_active = true
	current_level = GameState.current_level
	player_node.setup(GameState.selected_class, GameState.rolled_attributes)
	_sync_player_equipment_stats(false)
	_reset_attack_uses()
	player_node.health_component.health_changed.connect(_on_player_health_changed)
	player_node.health_component.shield_changed.connect(_on_player_shield_changed)
	enemy_node.health_component.health_changed.connect(_on_enemy_health_changed)
	player_node.health_component.died.connect(_on_player_died)
	enemy_node.health_component.died.connect(_on_enemy_died)
	player_node.stats_component.aura_changed.connect(_on_any_status_changed)
	enemy_node.stats_component.aura_changed.connect(_on_any_status_changed)
	GameState.level_changed.connect(_on_player_level_up)
	_on_player_health_changed(player_node.health_component.current_hp, player_node.health_component.max_hp)
	_on_player_shield_changed(player_node.health_component.shield)
	_refresh_status_badges()
	await _procede_to_next_enemy()
	battle_started.emit()

func _spawn_enemy_for_level(level: int) -> void:
	var is_elite_round := next_battle_is_elite and not elite_enemy_pool.is_empty()
	next_battle_is_elite = false
	var active_pool: Array[EnemyData] = elite_enemy_pool if is_elite_round else enemy_pool
	if active_pool.is_empty():
		battle_active = false
		_enter_phase(Phase.FINISHED)
		ui.log_str("Nenhum inimigo disponível. Retorne ao lobby.")
		battle_finished.emit(true)
		return
	_enter_phase(Phase.SPAWNING)
	ui.update_expedition_progress(GameState.encounters_won, false, is_elite_round)
	enemy_node.show()
	ui.set_enemy_bar_visible(true)
	var enemy_data: EnemyData = pending_elite_enemy if (is_elite_round and pending_elite_enemy != null) else active_pool.pick_random()
	if is_elite_round:
		pending_elite_enemy = null
	var elite_extra := (2 + mini(2, elites_defeated_in_run)) if enemy_data.is_elite else 0
	var rolled_value := (level - 1) * 2 + elite_extra
	enemy_node.setup(enemy_data, rolled_value)
	_reset_elite_state(enemy_data)
	if ui.has_method("set_enemy_info"):
		ui.set_enemy_info(enemy_data.display_name, level, enemy_data.is_elite)
	var enemy_scale := 1.14 if enemy_data.is_elite else 1.0
	enemy_node.scale = Vector3.ONE * enemy_scale
	if enemy_data.is_elite:
		ui.set_turn_text(tr("ELITE: %s se aproxima!") % tr(enemy_data.display_name))
		ui.log_str("[color=orange]INIMIGO ELITE: %s entrou na batalha![/color]" % enemy_data.display_name)
	var ground_offset := (enemy_scale - 1.0) * 0.64
	var base_pos := Vector3(0, 0.666 + ground_offset, -2)
	if enemy_data.is_elite:
		await _play_elite_intro(enemy_data, base_pos)
	else:
		enemy_node.global_position = base_pos - Vector3(0, 0, 8)
		enemy_node.face_target(player_node.global_position)
		enemy_node.play_walk()
		var walk_duration := 0.75 if (GameState.is_quick_start_tutorial and GameState.encounters_won == 0) else 1.5
		var tween := create_tween()
		tween.tween_property(enemy_node, "global_position", base_pos, walk_duration)
		await tween.finished
	if phase != Phase.SPAWNING:
		return
	enemy_node.play_idle()
	var start_fx := equipment_effects.on_battle_start(
		GameState.get_equipped_list(),
		player_node.stats_component,
		player_node.health_component,
		enemy_node.health_component,
		dice_roller
	)
	var start_popups: Array = start_fx.get("popups", [])
	for idx in range(start_popups.size()):
		var p: Dictionary = start_popups[idx]
		_spawn_item_damage_popup(int(p["amount"]), enemy_node, str(p["label"]), p["color"], idx, p.get("icon", null))
		ItemVFX3D.spawn_for_effect(self, str(p.get("effect_id", "")), player_node, enemy_node, p["color"])
	if player_node.health_component.shield > 0:
		ItemVFX3D.spawn_for_effect(self, "shield_pulse", player_node, enemy_node, Color(0.35, 0.82, 1.0, 1.0))
	for entry in start_fx.get("logs", []):
		ui.log_str(entry)
	if enemy_node.health_component.current_hp <= 0:
		return
	if GameState.is_quick_start_tutorial and GameState.encounters_won == 0:
		ui.log_str("[color=yellow]BEM-VINDO AO ROGUERPG![/color] Escolha um dos 4 golpes abaixo — cada ataque rola dados para acerto e dano!")
		GameState.is_quick_start_tutorial = false
	_enter_phase(Phase.PLAYER)

func _play_elite_intro(enemy_data: EnemyData, base_pos: Vector3) -> void:
	_elite_intro_active = true
	_elite_intro_waiting_confirm = false
	_elite_intro_confirmed = false
	if ui.has_method("begin_elite_intro"):
		ui.begin_elite_intro(enemy_data)

	var orig_transform: Transform3D = main_camera.global_transform
	var orig_fov: float = main_camera.fov
	var accent: Color = enemy_data.elite_theme_color

	# Enquadramento dramático em contra-plongée suave focado no Elite
	var focus_target := base_pos + Vector3(0.0, 0.16, 0.0)
	var intro_cam_pos := base_pos + Vector3(1.38, 0.42, 2.45)
	var intro_cam_transform := Transform3D(Basis.IDENTITY, intro_cam_pos).looking_at(focus_target, Vector3.UP)

	var cam_in := create_tween().set_parallel(true)
	cam_in.tween_property(main_camera, "global_transform", intro_cam_transform, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	cam_in.tween_property(main_camera, "fov", 52.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	enemy_node.face_target(player_node.global_position)
	await get_tree().create_timer(0.32).timeout

	match enemy_data.elite_intro_style:
		"rush":
			# Lobisomem Alfa: corrida veloz + freada brusca + ataque com clarão carmesim
			enemy_node.global_position = base_pos + Vector3(0.0, 0.0, -9.0)
			enemy_node.play_anim("Run")
			var run_tw := create_tween()
			run_tw.tween_property(enemy_node, "global_position", base_pos, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			await run_tw.finished
			enemy_node.global_position = base_pos
			enemy_node.pulse_intro_light(accent, 6.5, 2.2)
			AudioManager.play_sfx(attack_sfx, false, 0.62)
			trigger_camera_shake(0.26, 0.35)
			enemy_node.play_attack()
			await _wait_enemy_animation("Attack")
		"mystic":
			# Górgona: avanço imponente + animação Special + pulso esmeralda
			enemy_node.global_position = base_pos + Vector3(0.0, 0.0, -4.5)
			enemy_node.play_walk()
			var walk_tw := create_tween()
			walk_tw.tween_property(enemy_node, "global_position", base_pos, 1.05).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			await walk_tw.finished
			enemy_node.global_position = base_pos
			enemy_node.pulse_intro_light(accent, 6.0, 2.2)
			AudioManager.play_sfx(item_sfx, false, 0.68)
			enemy_node.play_anim("Special")
			await _wait_enemy_animation("Special")
		"drop":
			# Yamabushi Tengu: pausa de tensão + queda do céu + impacto forte + pose de bastão
			enemy_node.global_position = base_pos + Vector3(0.0, 5.8, -0.5)
			await get_tree().create_timer(0.25).timeout
			enemy_node.play_anim("Jump")
			var drop_tw := create_tween()
			drop_tw.tween_property(enemy_node, "global_position", base_pos, 0.68).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			await drop_tw.finished
			enemy_node.global_position = base_pos
			enemy_node.pulse_intro_light(accent, 6.8, 2.2)
			AudioManager.play_sfx(attack_sfx, false, 0.55)
			trigger_camera_shake(0.34, 0.38)
			enemy_node.play_attack()
			await _wait_enemy_animation("Attack")
		"shadow":
			# Karasu Tengu: surgimento das sombras + dash rápido + corte sombrio no ar
			enemy_node.global_position = base_pos + Vector3(0.0, 0.0, -5.0)
			enemy_node.anim_sprite.modulate.a = 0.0
			enemy_node.play_anim("Run")
			var sh_tw := create_tween().set_parallel(true)
			sh_tw.tween_property(enemy_node.anim_sprite, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			sh_tw.tween_property(enemy_node, "global_position", base_pos, 0.72).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			await sh_tw.finished
			enemy_node.global_position = base_pos
			enemy_node.anim_sprite.modulate.a = 1.0
			enemy_node.pulse_intro_light(accent, 6.4, 2.2)
			_spawn_slash(_vfx_position_for(enemy_node, 0.16), null, enemy_data.slash_palette, true)
			AudioManager.play_sfx(attack_sfx, false, 0.72)
			trigger_camera_shake(0.22, 0.3)
			enemy_node.play_attack()
			await _wait_enemy_animation("Attack")
		_:
			enemy_node.global_position = base_pos
			enemy_node.pulse_intro_light(accent, 5.5, 2.0)
			await get_tree().create_timer(0.8).timeout

	enemy_node.global_position = base_pos
	enemy_node.anim_sprite.modulate = Color.WHITE
	enemy_node.play_idle()

	# Aguarda interação do jogador para encerrar a cena e iniciar a batalha
	_elite_intro_waiting_confirm = true
	if ui.has_method("show_elite_intro_confirm_prompt"):
		ui.show_elite_intro_confirm_prompt()
	while not _elite_intro_confirmed and is_inside_tree():
		await get_tree().process_frame
	_elite_intro_waiting_confirm = false

	if AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()

	var cam_out := create_tween().set_parallel(true)
	cam_out.tween_property(main_camera, "global_transform", orig_transform, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	cam_out.tween_property(main_camera, "fov", orig_fov, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await cam_out.finished
	main_camera.global_transform = orig_transform
	main_camera.fov = orig_fov

	if ui.has_method("end_elite_intro"):
		ui.end_elite_intro()
	_elite_intro_active = false
	_elite_intro_confirmed = false
	_refresh_status_badges()


func _set_turn(new_turn: String) -> void:
	if not battle_active or _sacrifice_pending or phase == Phase.SACRIFICE:
		return
	if new_turn == "enemy":
		_enter_phase(Phase.ENEMY)
		await get_tree().create_timer(ENEMY_TURN_DELAY).timeout
		if phase == Phase.ENEMY and not _sacrifice_pending and battle_active:
			await enemy_act()
	else:
		_enter_phase(Phase.PLAYER)

func _enter_phase(value: Phase) -> void:
	phase = value
	ui.camp_back_button.visible = phase == Phase.CAMP
	is_peaceful_room = phase == Phase.CAMP
	action_in_progress = phase not in [Phase.PLAYER, Phase.CAMP, Phase.FINISHED]
	current_turn = "player" if phase in [Phase.PLAYER, Phase.CAMP] else "enemy"
	turn_changed.emit(current_turn)
	match phase:
		Phase.SPAWNING: ui.set_turn_text(tr("Um inimigo se aproxima"))
		Phase.RESOLVING: ui.set_turn_text(tr("Inimigo derrotado"))
		Phase.LOOT: ui.set_turn_text(tr("Escolha o destino da recompensa"))
		Phase.LEVEL_UP: ui.set_turn_text(tr("Seu herói evoluiu"))
		Phase.CAMP: ui.set_turn_text(tr("Acampamento seguro"))
		Phase.SACRIFICE: ui.set_turn_text(tr("ÚLTIMO SUSPIRO — Sacrifique um item equipado!"))

func _reset_attack_uses() -> void:
	attack_uses_remaining.clear()
	var equipped := GameState.get_equipped_attacks()
	if not equipped.is_empty():
		for atk in equipped:
			attack_uses_remaining.append(atk.max_uses if atk != null else 0)
		if ui.has_method("setup_attacks"):
			ui.setup_attacks(equipped, attack_uses_remaining)

func player_attack() -> void:
	if phase == Phase.CAMP:
		ui.log_str("Você deixou o acampamento e continuou a jornada.")
		await _procede_to_next_enemy()
		return
	await player_use_attack(0)

func player_use_attack(attack_index: int) -> void:
	if not battle_active or phase != Phase.PLAYER:
		return

	var class_data: ClassData = player_node.class_data
	var equipped := GameState.get_equipped_attacks()
	var attack_data: AttackData = null
	if attack_index >= 0 and attack_index < equipped.size():
		attack_data = equipped[attack_index]
		if attack_data != null and attack_data.max_uses > 0:
			if attack_index >= attack_uses_remaining.size() or attack_uses_remaining[attack_index] <= 0:
				ui.log_str("Sem usos restantes para %s." % attack_data.display_name)
				return
			attack_uses_remaining[attack_index] -= 1
			if ui.has_method("update_attack_uses"):
				ui.update_attack_uses(attack_uses_remaining)

	_enter_phase(Phase.RESOLVING)

	var style := attack_data.attack_style if attack_data != null else (class_data.attack_style if class_data != null else "melee")
	var original_pos := player_node.global_position
	var attack_name := attack_data.display_name if attack_data != null else "Ataque"

	if style == "self":
		if not player_node.combat_component.roll_hit(attack_data):
			AudioManager.play_sfx(dice_sfx, false, 0.72)
			_spawn_miss_text(player_node)
			ui.log_str("Você tentou usar %s, mas falhou." % attack_name)
			await get_tree().create_timer(0.45).timeout
			await _set_turn("enemy")
			return
		player_node.play_level_up_effect()
		await get_tree().create_timer(0.28).timeout
		var self_res := player_node.combat_component.execute_attack(attack_data, enemy_node.stats_component, enemy_node.health_component, true)
		if self_res.get("type") == "heal":
			AudioManager.play_sfx(heal_sfx)
			var heal_amount: int = int(self_res.get("amount", 0))
			_spawn_heal_number(heal_amount, player_node)
			var msg := "Você usou %s e recuperou %d HP." % [attack_name, heal_amount]
			if self_res.has("buff_stat"):
				buff_just_applied = true
				AudioManager.play_buff_sfx(item_sfx)
				msg += " (+%d %s por %d turnos)" % [int(self_res.get("buff_amount", 0)), StatTheme.bbcode_stat(str(self_res.get("buff_stat", ""))), int(self_res.get("buff_turns", 1))]
			ui.log_heal(msg)
		elif self_res.get("type") == "buff":
			AudioManager.play_buff_sfx(item_sfx)
			buff_just_applied = true
			ui.log_heal("Você usou %s: +%d %s por %d turnos." % [attack_name, int(self_res.get("amount", 0)), StatTheme.bbcode_stat(str(self_res.get("buff_stat", ""))), int(self_res.get("buff_turns", 1))])
		var def_fx := equipment_effects.on_player_defensive_or_heal(
			GameState.get_equipped_list(),
			self_res.get("type") == "heal",
			player_node.health_component,
			dice_roller
		)
		if int(def_fx.get("extra_heal", 0)) > 0:
			_spawn_heal_number(int(def_fx["extra_heal"]), player_node)
		if int(def_fx.get("shield_gained", 0)) > 0:
			ItemVFX3D.spawn_for_effect(self, "shield_pulse", player_node, enemy_node, Color(0.35, 0.85, 1.0, 1.0))
		for entry in def_fx.get("logs", []):
			ui.log_heal(entry)
		_on_player_defensive_action()
		player_node.play_idle()
		await _set_turn("enemy")
		return

	var karasu_evaded := false
	var player_dmg_mult := 1.0
	var active_enemy: EnemyData = enemy_node.enemy_data
	if active_enemy != null and active_enemy.id == &"elite_karasu_tengu" and _karasu_in_shadows:
		var breaks_shadow := attack_data != null and (attack_data.accuracy >= 100 or attack_data.effect_type in ["debuff", "damage_debuff"])
		if breaks_shadow:
			_karasu_in_shadows = false
			enemy_node.anim_sprite.modulate = Color.WHITE
			ui.log_str("[color=gold]Você revelou Karasu Tengu das sombras![/color]")
			_refresh_elite_mechanic_hint()
		else:
			if randf() < 0.5:
				karasu_evaded = true
			else:
				player_dmg_mult *= 0.5

	if karasu_evaded or not player_node.combat_component.roll_hit(attack_data):
		AudioManager.play_sfx(dice_sfx, false, 0.72)
		_spawn_miss_text(enemy_node)
		if karasu_evaded:
			ui.log_str("[color=violet]Karasu Tengu esquivou nas sombras! Use um golpe 100% preciso ou prepare sua defesa.[/color]")
		else:
			ui.log_str("Você usou %s, mas errou o alvo." % attack_name)
		await get_tree().create_timer(0.45).timeout
		await _set_turn("enemy")
		return

	if active_enemy != null and active_enemy.id == &"elite_yamabushi_tengu":
		if _yamabushi_stance == "guard":
			player_dmg_mult *= 0.5
		elif _yamabushi_stance == "storm":
			player_dmg_mult *= 1.25

	var is_ranged := style == "ranged"
	player_node.play_attack()
	if is_ranged:
		await get_tree().create_timer(0.18).timeout
		var proj_source: Resource = attack_data if (attack_data != null and attack_data.projectile_texture != null) else class_data
		await _launch_projectile(
			_vfx_position_for(player_node),
			_vfx_position_for(enemy_node, 0.08),
			proj_source,
			false
		)
	else:
		var lunge_pos := enemy_node.global_position + Vector3(0, 0, 1.35)
		var lunge_tween := create_tween()
		lunge_tween.tween_property(player_node, "global_position", lunge_pos, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await lunge_tween.finished
		var slash_tex: Texture2D = attack_data.slash_texture if (attack_data != null and attack_data.slash_texture != null) else (class_data.slash_texture if class_data != null else null)
		var slash_pal: int = attack_data.slash_palette if attack_data != null else (class_data.slash_palette if class_data != null else 7)
		_spawn_slash(_vfx_position_for(enemy_node, 0.12), slash_tex, slash_pal, false)

	var attack_damage_color := _get_player_attack_damage_color(attack_data)
	var pre_fx := equipment_effects.compute_pre_attack_modifiers(GameState.get_equipped_list(), player_node.health_component, attack_data)
	player_dmg_mult *= float(pre_fx.get("damage_multiplier", 1.0))
	var flat_extra: int = int(pre_fx.get("flat_extra", 0))
	for entry in pre_fx.get("logs", []):
		ui.log_str(entry)
	var result := player_node.combat_component.execute_attack(attack_data, enemy_node.stats_component, enemy_node.health_component, true, player_dmg_mult, 0, flat_extra)
	if result.get("hit", true):
		var res_type: String = str(result.get("type", "damage"))
		if res_type == "debuff":
			AudioManager.play_debuff_sfx(item_sfx)
			ui.log_str("Você usou %s: inimigo recebeu -%d %s por %d turnos." % [attack_name, int(result.get("amount", 0)), StatTheme.bbcode_stat(str(result.get("debuff_stat", ""))), int(result.get("debuff_turns", 1))])
		else:
			var damage: int = int(result.get("amount", 0))
			var is_crit: bool = bool(result.get("is_critical", false))
			var crit_tag := "[color=gold]CRÍTICO![/color] " if is_crit else ""
			AudioManager.play_sfx(attack_sfx)
			trigger_hit_pause(0.14 if is_crit else 0.08)
			if is_crit:
				trigger_camera_shake(0.18, 0.18)
			_spawn_combat_number(damage, enemy_node, is_crit, attack_damage_color)
			if res_type == "damage_debuff":
				AudioManager.play_debuff_sfx(item_sfx)
				ui.log_damage("%sVocê usou %s: %d de dano e -%d %s no inimigo." % [crit_tag, attack_name, damage, int(result.get("debuff_amount", 0)), StatTheme.bbcode_stat(str(result.get("debuff_stat", "")))])
			elif res_type == "drain":
				var drain_heal: int = int(result.get("heal_amount", 0))
				_spawn_heal_number(drain_heal, player_node)
				ui.log_damage("%sVocê usou %s: %d de dano e recuperou %d HP." % [crit_tag, attack_name, damage, drain_heal])
			else:
				ui.log_damage("%sVocê usou %s e causou %d de dano." % [crit_tag, attack_name, damage])
			if active_enemy != null and active_enemy.id == &"elite_yamabushi_tengu" and _yamabushi_stance == "guard" and enemy_node.health_component.current_hp > 0:
				var reflect_dmg := maxi(1, roundi(damage * 0.3))
				player_node.health_component.take_damage(reflect_dmg)
				_spawn_combat_number(reflect_dmg, player_node, false)
				ui.log_damage("[color=cyan]Postura de Guarda refletiu %d de dano![/color]" % reflect_dmg)
			var hit_fx := equipment_effects.on_player_attack_hit(
				GameState.get_equipped_list(),
				attack_data,
				result,
				player_node.stats_component,
				player_node.health_component,
				enemy_node.stats_component,
				enemy_node.health_component,
				dice_roller
			)
			var hit_popups: Array = hit_fx.get("popups", [])
			for idx in range(hit_popups.size()):
				var p: Dictionary = hit_popups[idx]
				_spawn_item_damage_popup(int(p["amount"]), enemy_node, str(p["label"]), p["color"], idx, p.get("icon", null))
				ItemVFX3D.spawn_for_effect(self, str(p.get("effect_id", "")), player_node, enemy_node, p["color"])
			if int(hit_fx.get("heal_amount", 0)) > 0:
				_spawn_heal_number(int(hit_fx["heal_amount"]), player_node)
				ItemVFX3D.spawn_for_effect(self, "vampire_amulet", player_node, enemy_node, Color(0.92, 0.14, 0.26, 1.0))
			if int(hit_fx.get("bonus_coins", 0)) > 0 and ui.has_method("update_coin_counter"):
				ui.update_coin_counter(true)
			for entry in hit_fx.get("logs", []):
				ui.log_str(entry)
			_check_werewolf_blood_moon()
	else:
		ui.log_str("Você usou %s, mas errou o alvo." % attack_name)

	if not is_ranged:
		var return_tween := create_tween()
		return_tween.tween_property(player_node, "global_position", original_pos, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await return_tween.finished
	player_node.play_idle()

	if enemy_node.health_component.current_hp <= 0:
		return
	if not battle_active or _sacrifice_pending or phase == Phase.SACRIFICE or player_node.health_component.current_hp <= 0:
		return
	await _set_turn("enemy")

func player_escape() -> void:
	if phase == Phase.FINISHED:
		# Retry a failed write before allowing the player to leave this scene.
		var saved: bool
		if player_node.health_component.current_hp <= 0:
			saved = SaveManager.clear_active_run()
		else:
			saved = SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes)
		if not saved:
			ui.log_str(SaveManager.last_error)
			return
		GameState.returning_from_battle = true
		GameState.shop_has_new_items = true
		if ui != null and ui.has_method("hide_game_over_modal"):
			ui.hide_game_over_modal()
		if player_node.health_component.current_hp <= 0:
			SceneTransition.change_scene_void("res://Scenes/3D/lobby_3d.tscn")
		else:
			SceneTransition.change_scene("res://Scenes/3D/lobby_3d.tscn")
		return
	if phase == Phase.CAMP:
		_finish_expedition()
		return
	if not battle_active or phase != Phase.PLAYER:
		return
	_enter_phase(Phase.RESOLVING)
	var result := dice_roller.roll(20)
	if result >= 10:
		var lost_coins := int(SaveManager.get_coins() * 0.3)
		SaveManager.profile_data.coins -= lost_coins
		if not GameState.inventory.is_empty():
			var lost_item: ItemData = GameState.inventory.pick_random()
			GameState.inventory.erase(lost_item)
			SaveManager.profile_data.backpack_items = SaveManager._item_paths(GameState.inventory)
			ui.log_damage("Você deixou cair %s na fuga." % lost_item.item_name)
		ui.log_str("Você escapou e perdeu %d moedas." % lost_coins)
		_finish_expedition()
	else:
		ui.log_str("Falha ao fugir. Você perdeu o turno.")
		await _set_turn("enemy")

func _finish_expedition() -> void:
	battle_active = false
	_enter_phase(Phase.FINISHED)
	if not SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes):
		ui.log_str(SaveManager.last_error)
	battle_finished.emit(true)

func _pick_enemy_attack(enemy_data: EnemyData) -> AttackData:
	if enemy_data == null or enemy_data.attacks.is_empty():
		return null
	if enemy_data.id == &"elite_karasu_tengu" and _karasu_in_shadows:
		for atk in enemy_data.attacks:
			if atk != null and atk.id == &"elite_karasu_dive":
				return atk
	if enemy_data.id == &"elite_werewolf" and _werewolf_double_ready:
		var offensive: Array[AttackData] = []
		for atk in enemy_data.attacks:
			if atk != null and atk.effect_type in ["damage", "damage_debuff", "drain"]:
				offensive.append(atk)
		if not offensive.is_empty():
			return offensive.pick_random()
	var candidates: Array[AttackData] = []
	var enemy_has_buff: bool = enemy_node.stats_component.has_positive_buff()
	var player_has_debuff: bool = player_node.stats_component.has_debuff()
	for atk in enemy_data.attacks:
		if atk == null:
			continue
		if atk.effect_type == "buff" and enemy_has_buff:
			continue
		if atk.effect_type == "debuff" and player_has_debuff:
			continue
		candidates.append(atk)
		# Elites priorizam buffs próprios e debuffs com peso maior para um combate mais tático e difícil
		if enemy_data.is_elite:
			if atk.effect_type == "buff" and not enemy_has_buff:
				candidates.append(atk)
				candidates.append(atk)
			elif atk.effect_type in ["debuff", "damage_debuff"] and not player_has_debuff:
				candidates.append(atk)
				candidates.append(atk)
	if candidates.is_empty():
		return enemy_data.attacks[0]
	return candidates.pick_random()

func enemy_act() -> void:
	if not battle_active or phase != Phase.ENEMY or _sacrifice_pending: return
	enemy_node.face_target(player_node.global_position)

	var burn_tick := equipment_effects.tick_enemy_burn(enemy_node.health_component, dice_roller)
	if int(burn_tick.get("damage", 0)) > 0:
		_spawn_item_damage_popup(int(burn_tick["damage"]), enemy_node, "Queimadura", Color(1.0, 0.42, 0.14, 1.0), 0, ItemCatalog.ICON_SPEC_BURN_RING)
		ItemVFX3D.spawn_for_effect(self, "burn_tick", player_node, enemy_node, Color(1.0, 0.42, 0.14, 1.0))
		ui.log_damage(str(burn_tick.get("log", "")))
		await get_tree().create_timer(0.35).timeout
		if enemy_node.health_component.current_hp <= 0 or not battle_active or phase != Phase.ENEMY or _sacrifice_pending:
			return

	var enemy_data: EnemyData = enemy_node.enemy_data
	var is_elite_enemy := enemy_data != null and enemy_data.is_elite
	if is_elite_enemy:
		_elite_turn_count += 1
	var chosen_attack: AttackData = _pick_enemy_attack(enemy_data)
	var style := chosen_attack.attack_style if chosen_attack != null else (enemy_data.attack_style if enemy_data != null else "melee")
	var attack_name := chosen_attack.display_name if chosen_attack != null else "Ataque"
	var enemy_label := enemy_data.display_name if (enemy_data != null and not enemy_data.display_name.is_empty()) else "Inimigo"
	if ui.has_method("show_enemy_action_banner"):
		ui.show_enemy_action_banner(enemy_label, attack_name)
	var original_pos = enemy_node.global_position
	var enemy_buffed_now := false
	var enemy_dmg_mult := 1.0
	var karasu_ambush_turn := enemy_data != null and enemy_data.id == &"elite_karasu_tengu" and _karasu_in_shadows
	var werewolf_double_turn := enemy_data != null and enemy_data.id == &"elite_werewolf" and _werewolf_double_ready
	if werewolf_double_turn:
		_werewolf_double_ready = false
	if enemy_data != null and enemy_data.id == &"elite_yamabushi_tengu" and _yamabushi_stance == "storm":
		enemy_dmg_mult *= 1.2
	if karasu_ambush_turn:
		_karasu_in_shadows = false
		enemy_node.anim_sprite.modulate = Color.WHITE
		if _player_braced_for_ambush:
			_player_braced_for_ambush = false
			enemy_dmg_mult *= 0.5
			enemy_node.stats_component.apply_debuff("defense", 2, 2)
			ui.log_str("[color=gold]Emboscada neutralizada! Karasu Tengu ficou EXPOSTO (-2 Defesa)![/color]")
	var enemy_hit_player := false

	var enemy_acc_penalty := equipment_effects.consume_enemy_accuracy_penalty()
	if not enemy_node.combat_component.roll_hit(chosen_attack, enemy_acc_penalty):
		AudioManager.play_sfx(dice_sfx, false, 0.72)
		_spawn_miss_text(player_node)
		ui.log_str("%s usou %s, mas errou!" % [enemy_label, attack_name])
		await get_tree().create_timer(0.55).timeout
	elif style == "self":
		enemy_node.play_attack()
		await get_tree().create_timer(0.35).timeout
		var resist_msg := ""
		if chosen_attack != null and chosen_attack.effect_type == "debuff":
			resist_msg = equipment_effects.try_resist_debuff(GameState.get_equipped_list())
		if resist_msg != "":
			enemy_node.play_idle()
			ui.log_heal(resist_msg)
		else:
			var self_res := enemy_node.combat_component.execute_attack(chosen_attack, player_node.stats_component, player_node.health_component, true)
			enemy_node.play_idle()
			if not self_res.get("hit", true):
				ui.log_str("O inimigo usou %s, mas falhou." % attack_name)
			elif self_res.get("type") == "buff":
				enemy_buffed_now = true
				AudioManager.play_buff_sfx(item_sfx)
				ui.log_str("O inimigo usou %s (+%d %s por %d turnos)." % [attack_name, int(self_res.get("amount", 0)), StatTheme.bbcode_stat(str(self_res.get("buff_stat", ""))), int(self_res.get("buff_turns", 1))])
				if enemy_data != null and enemy_data.id == &"elite_karasu_tengu" and chosen_attack != null and chosen_attack.id == &"elite_karasu_windstep":
					_enter_karasu_shadows()
			elif self_res.get("type") == "debuff":
				buff_just_applied = true
				enemy_hit_player = true
				AudioManager.play_debuff_sfx(item_sfx)
				ui.log_damage("O inimigo usou %s: você sofreu -%d %s por %d turnos." % [attack_name, int(self_res.get("amount", 0)), StatTheme.bbcode_stat(str(self_res.get("debuff_stat", ""))), int(self_res.get("debuff_turns", 1))])
	elif style == "ranged":
		enemy_node.play_attack()
		await get_tree().create_timer(0.35).timeout
		var proj_source: Resource = chosen_attack if (chosen_attack != null and chosen_attack.projectile_texture != null) else enemy_data
		await _launch_projectile(
			_vfx_position_for(enemy_node),
			_vfx_position_for(player_node, 0.08),
			proj_source,
			true
		)
		enemy_node.play_idle()

		var res := enemy_node.combat_component.execute_attack(chosen_attack, player_node.stats_component, player_node.health_component, true, enemy_dmg_mult)
		if res.get("hit", true):
			enemy_hit_player = true
			var damage: int = int(res.get("amount", 0))
			var is_crit: bool = bool(res.get("is_critical", false))
			var crit_tag := "[color=orange]CRÍTICO INIMIGO![/color] " if is_crit else ""
			AudioManager.play_sfx(hurt_sfx)
			_spawn_combat_number(damage, player_node, is_crit)
			if is_crit:
				trigger_hit_pause(0.1)
			if res.get("type") == "damage_debuff":
				buff_just_applied = true
				AudioManager.play_debuff_sfx(item_sfx)
				ui.log_damage("%sO inimigo usou %s: %d de dano e -%d %s." % [crit_tag, attack_name, damage, int(res.get("debuff_amount", 0)), str(res.get("debuff_stat", ""))])
			elif res.get("type") == "drain":
				var enemy_heal: int = int(res.get("heal_amount", 0))
				_spawn_heal_number(enemy_heal, enemy_node)
				ui.log_damage("%sO inimigo usou %s: %d de dano e recuperou %d HP." % [crit_tag, attack_name, damage, enemy_heal])
			else:
				ui.log_damage("%sO inimigo usou %s e causou %d de dano." % [crit_tag, attack_name, damage])
			trigger_camera_shake(clamp(damage * (0.075 if is_crit else 0.05), 0.14 if is_crit else 0.1, 0.55), 0.28 if is_crit else 0.25)
			var def_hit_fx := equipment_effects.on_enemy_attack_hit(GameState.get_equipped_list(), str(res.get("damage_type", "physical")), damage, player_node.health_component, dice_roller)
			for entry in def_hit_fx.get("logs", []):
				ui.log_heal(entry)
		else:
			ui.log_str("O inimigo usou %s, mas errou." % attack_name)
	else:
		var target_pos = player_node.global_position
		target_pos.y = original_pos.y
		target_pos.z -= 1.5

		# 1. Dash 3D
		enemy_node.play_walk()
		var dash_tween = create_tween()
		dash_tween.tween_property(enemy_node, "global_position", target_pos, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await dash_tween.finished

		# 2. Ataque + Efeito de Slash
		enemy_node.play_attack()
		await _wait_enemy_animation("Attack")
		var slash_tex: Texture2D = chosen_attack.slash_texture if (chosen_attack != null and chosen_attack.slash_texture != null) else (enemy_data.slash_texture if enemy_data != null else null)
		var slash_pal: int = chosen_attack.slash_palette if chosen_attack != null else (enemy_data.slash_palette if enemy_data != null else 4)
		_spawn_slash(_vfx_position_for(player_node, 0.12), slash_tex, slash_pal, true)
		enemy_node.play_idle()

		var res := enemy_node.combat_component.execute_attack(chosen_attack, player_node.stats_component, player_node.health_component, true, enemy_dmg_mult)
		if res.get("hit", true):
			enemy_hit_player = true
			var damage: int = int(res.get("amount", 0))
			var is_crit: bool = bool(res.get("is_critical", false))
			var crit_tag := "[color=orange]CRÍTICO INIMIGO![/color] " if is_crit else ""
			AudioManager.play_sfx(hurt_sfx)
			_spawn_combat_number(damage, player_node, is_crit)
			if is_crit:
				trigger_hit_pause(0.1)
			if res.get("type") == "damage_debuff":
				buff_just_applied = true
				AudioManager.play_debuff_sfx(item_sfx)
				ui.log_damage("%sO inimigo usou %s: %d de dano e -%d %s." % [crit_tag, attack_name, damage, int(res.get("debuff_amount", 0)), str(res.get("debuff_stat", ""))])
			elif res.get("type") == "drain":
				var enemy_heal: int = int(res.get("heal_amount", 0))
				_spawn_heal_number(enemy_heal, enemy_node)
				ui.log_damage("%sO inimigo usou %s: %d de dano e recuperou %d HP." % [crit_tag, attack_name, damage, enemy_heal])
			else:
				ui.log_damage("%sO inimigo usou %s e causou %d de dano." % [crit_tag, attack_name, damage])
			trigger_camera_shake(clamp(damage * (0.075 if is_crit else 0.05), 0.14 if is_crit else 0.1, 0.55), 0.28 if is_crit else 0.25)
			var def_hit_fx2 := equipment_effects.on_enemy_attack_hit(GameState.get_equipped_list(), str(res.get("damage_type", "physical")), damage, player_node.health_component, dice_roller)
			for entry in def_hit_fx2.get("logs", []):
				ui.log_heal(entry)
		else:
			ui.log_str("O inimigo usou %s, mas errou." % attack_name)

		# 3. Recuo 3D
		if werewolf_double_turn and battle_active and phase == Phase.ENEMY and not _sacrifice_pending and player_node.health_component.current_hp > 0:
			await get_tree().create_timer(0.22).timeout
			if not battle_active or phase != Phase.ENEMY or _sacrifice_pending or player_node.health_component.current_hp <= 0:
				enemy_node.global_position = original_pos
				enemy_node.play_idle()
				return
			enemy_node.play_attack()
			await _wait_enemy_animation("Attack")
			_spawn_slash(_vfx_position_for(player_node, 0.12), slash_tex, slash_pal, true)
			enemy_node.play_idle()
			var res2 := enemy_node.combat_component.execute_attack(chosen_attack, player_node.stats_component, player_node.health_component, true, 0.75)
			if res2.get("hit", true):
				var dmg2: int = int(res2.get("amount", 0))
				var crit2: bool = bool(res2.get("is_critical", false))
				AudioManager.play_sfx(hurt_sfx)
				_spawn_combat_number(dmg2, player_node, crit2)
				ui.log_damage("[color=orange]FRENESI DUPLO![/color] %s golpeou novamente e causou %d de dano." % [enemy_label, dmg2])
				trigger_camera_shake(clamp(dmg2 * 0.06, 0.12, 0.5), 0.22)
		enemy_node.play_walk()
		var return_tween = create_tween()
		return_tween.tween_property(enemy_node, "global_position", original_pos, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		await return_tween.finished

		enemy_node.play_idle()

	if not battle_active or _sacrifice_pending or phase != Phase.ENEMY or player_node.health_component.current_hp <= 0: return
	if enemy_hit_player and enemy_data != null and enemy_data.id == &"elite_gorgon":
		var stacks_to_add := 2 if (chosen_attack != null and chosen_attack.id == &"elite_gorgon_gaze") else 1
		_apply_gorgon_petrify(stacks_to_add)
	if is_elite_enemy:
		_advance_elite_end_of_turn(enemy_data, karasu_ambush_turn)
	if buff_just_applied:
		buff_just_applied = false
	else:
		player_node.stats_component.tick_buffs()
	if not enemy_buffed_now:
		enemy_node.stats_component.tick_buffs()
	_refresh_status_badges()
	_refresh_elite_mechanic_hint()
	if _player_petrified_turns > 0 and battle_active and phase == Phase.ENEMY and not _sacrifice_pending and player_node.health_component.current_hp > 0:
		_player_petrified_turns -= 1
		ui.set_turn_text(tr("Você está PETRIFICADO!"))
		ui.log_damage("[color=lime]Você está petrificado e perdeu o turno![/color]")
		await get_tree().create_timer(0.95).timeout
		player_node.sprite.modulate = Color.WHITE
		_refresh_elite_mechanic_hint()
		if not battle_active or _sacrifice_pending or phase != Phase.ENEMY:
			return
		await _set_turn("enemy")
		return
	_enter_phase(Phase.PLAYER)

func _on_any_status_changed(_aura_type: String, _stat_name: String) -> void:
	_refresh_status_badges()

func _refresh_status_badges() -> void:
	if ui != null and ui.has_method("update_status_badges"):
		ui.update_status_badges(player_node.stats_component.get_active_buffs(), enemy_node.stats_component.get_active_buffs())

# --- Mecânicas Únicas dos Inimigos Elite ---

func _reset_elite_state(enemy_data: EnemyData = null) -> void:
	_elite_turn_count = 0
	_werewolf_blood_moon = false
	_werewolf_double_ready = false
	_gorgon_petrify_stacks = 0
	_player_petrified_turns = 0
	_yamabushi_stance = "storm"
	_karasu_in_shadows = false
	_player_braced_for_ambush = false
	if is_instance_valid(player_node) and player_node.sprite != null:
		player_node.sprite.modulate = Color.WHITE
	if is_instance_valid(enemy_node):
		if enemy_node.anim_sprite != null:
			enemy_node.anim_sprite.modulate = Color.WHITE
		if enemy_node.combat_component != null:
			enemy_node.combat_component.crit_marbles = 1
			enemy_node.combat_component.reset_crit_bag()
	if enemy_data != null and enemy_data.is_elite:
		match enemy_data.id:
			&"elite_werewolf":
				ui.log_str("[color=orange]Traço Elite — Lua Sangrenta: entra em fúria abaixo de 50% HP e desfere ataques duplos periódicos.[/color]")
			&"elite_gorgon":
				ui.log_str("[color=lime]Traço Elite — Olhar Petrificante: acumula Petrificação (3/3 paralisa). Use Cura, Buff ou Poção para limpar 1 carga.[/color]")
			&"elite_yamabushi_tengu":
				ui.log_str("[color=cyan]Traço Elite — Posturas da Montanha: alterna entre Tempestade (+25% dano) e Guarda (-50% dano e reflete).[/color]")
			&"elite_karasu_tengu":
				ui.log_str("[color=violet]Traço Elite — Sombra das Asas: desaparece nas sombras. Use Buff/Cura para expô-lo ou golpes de 100% precisão.[/color]")
	_refresh_elite_mechanic_hint()

func _refresh_elite_mechanic_hint() -> void:
	if ui == null or not ui.has_method("set_elite_mechanic_hint"):
		return
	var enemy_data: EnemyData = enemy_node.enemy_data if is_instance_valid(enemy_node) else null
	if enemy_data == null or not enemy_data.is_elite or not enemy_node.visible or enemy_node.health_component.current_hp <= 0:
		ui.set_elite_mechanic_hint("")
		return
	match enemy_data.id:
		&"elite_werewolf":
			if _werewolf_double_ready:
				ui.set_elite_mechanic_hint(tr("FRENESI! Próximo ataque golpeia 2x!"), Color(1.0, 0.35, 0.25, 1.0))
			elif _werewolf_blood_moon:
				ui.set_elite_mechanic_hint(tr("LUA SANGRENTA (+ATQ e +CRIT)"), Color(1.0, 0.42, 0.42, 1.0))
			else:
				ui.set_elite_mechanic_hint(tr("Lua Sangrenta (<50% HP)"), Color(1.0, 0.78, 0.42, 1.0))
		&"elite_gorgon":
			if _player_petrified_turns > 0:
				ui.set_elite_mechanic_hint(tr("PETRIFICADO! Turno perdido"), Color(0.75, 1.0, 0.45, 1.0))
			else:
				var col := Color(1.0, 0.72, 0.25, 1.0) if _gorgon_petrify_stacks >= 2 else Color(0.45, 0.95, 0.62, 1.0)
				ui.set_elite_mechanic_hint(tr("Petrificação: %d/3 (Cura/Buff limpa 1)") % _gorgon_petrify_stacks, col)
		&"elite_yamabushi_tengu":
			if _yamabushi_stance == "guard":
				ui.set_elite_mechanic_hint(tr("POSTURA: GUARDA (-50% dano e reflete)"), Color(0.42, 0.92, 1.0, 1.0))
			else:
				ui.set_elite_mechanic_hint(tr("POSTURA: TEMPESTADE (+25% dano)"), Color(1.0, 0.72, 0.32, 1.0))
		&"elite_karasu_tengu":
			if _karasu_in_shadows:
				if _player_braced_for_ambush:
					ui.set_elite_mechanic_hint(tr("EMBOSCADA ANTECIPADA (Karasu ficará exposto)"), Color(0.45, 0.96, 0.88, 1.0))
				else:
					ui.set_elite_mechanic_hint(tr("NAS SOMBRAS (Buff/Cura ou golpe 100%)"), Color(0.78, 0.56, 1.0, 1.0))
			else:
				ui.set_elite_mechanic_hint(tr("Sombra das Asas Negras"), Color(0.76, 0.62, 0.96, 1.0))
		_:
			ui.set_elite_mechanic_hint("")

func _on_player_defensive_action() -> void:
	var enemy_data: EnemyData = enemy_node.enemy_data if is_instance_valid(enemy_node) else null
	if enemy_data == null or not enemy_data.is_elite:
		return
	if enemy_data.id == &"elite_gorgon" and _gorgon_petrify_stacks > 0:
		_gorgon_petrify_stacks = maxi(0, _gorgon_petrify_stacks - 1)
		ui.log_str("[color=aqua]Você purificou 1 carga de Petrificação (%d/3).[/color]" % _gorgon_petrify_stacks)
		_refresh_elite_mechanic_hint()
	elif enemy_data.id == &"elite_karasu_tengu" and _karasu_in_shadows and not _player_braced_for_ambush:
		_player_braced_for_ambush = true
		ui.log_str("[color=aqua]Você se preparou para a emboscada das sombras![/color]")
		_refresh_elite_mechanic_hint()

func _check_werewolf_blood_moon() -> void:
	var enemy_data: EnemyData = enemy_node.enemy_data if is_instance_valid(enemy_node) else null
	if enemy_data == null or enemy_data.id != &"elite_werewolf" or _werewolf_blood_moon:
		return
	var hp := enemy_node.health_component.current_hp
	var max_hp := enemy_node.health_component.max_hp
	if hp > 0 and hp <= roundi(max_hp * 0.5):
		_werewolf_blood_moon = true
		enemy_node.stats_component.stats.attack += 1
		enemy_node.combat_component.crit_marbles = 2
		enemy_node.combat_component.reset_crit_bag()
		enemy_node.anim_sprite.modulate = Color(1.0, 0.72, 0.72, 1.0)
		AudioManager.play_buff_sfx(item_sfx)
		ui.log_damage("[color=red]LUA SANGRENTA! Lobisomem Alfa entrou em fúria (+1 Ataque e Crítico aumentado)![/color]")
		_refresh_elite_mechanic_hint()

func _apply_gorgon_petrify(amount: int) -> void:
	_gorgon_petrify_stacks += amount
	if _gorgon_petrify_stacks >= 3:
		_gorgon_petrify_stacks = 0
		_player_petrified_turns = 1
		player_node.sprite.modulate = Color(0.7, 0.76, 0.72, 1.0)
		AudioManager.play_debuff_sfx(item_sfx)
		ui.log_damage("[color=lime]PETRIFICADO (3/3)! O olhar da Górgona paralisou você por 1 turno![/color]")
	else:
		ui.log_str("[color=lime]Petrificação acumulada: %d/3 (use Cura, Buff ou Poção para limpar).[/color]" % _gorgon_petrify_stacks)

func _enter_karasu_shadows() -> void:
	_karasu_in_shadows = true
	_player_braced_for_ambush = false
	enemy_node.anim_sprite.modulate = Color(0.45, 0.35, 0.65, 0.45)
	ui.log_str("[color=violet]Karasu Tengu desapareceu NAS SOMBRAS! Use um golpe 100% preciso ou prepare sua defesa.[/color]")

func _advance_elite_end_of_turn(enemy_data: EnemyData, karasu_just_ambushed: bool) -> void:
	if enemy_data == null or not enemy_data.is_elite:
		return
	match enemy_data.id:
		&"elite_werewolf":
			if _elite_turn_count % 3 == 2 and not _werewolf_double_ready:
				_werewolf_double_ready = true
				ui.log_str("[color=orange]Lobisomem Alfa está farejando sangue — o próximo ataque golpeará DUAS VEZES![/color]")
		&"elite_yamabushi_tengu":
			if _yamabushi_stance == "storm":
				_yamabushi_stance = "guard"
				enemy_node.anim_sprite.modulate = Color(0.8, 0.94, 1.0, 1.0)
				ui.log_str("[color=cyan]Yamabushi assumiu POSTURA DE GUARDA (-50% dano recebido e reflete ataques diretos)![/color]")
			else:
				_yamabushi_stance = "storm"
				enemy_node.anim_sprite.modulate = Color(1.0, 0.88, 0.74, 1.0)
				ui.log_str("[color=orange]Yamabushi assumiu POSTURA DE TEMPESTADE (+25% dano causado e recebido)![/color]")
		&"elite_karasu_tengu":
			if not _karasu_in_shadows and not karasu_just_ambushed and _elite_turn_count % 3 == 1:
				_enter_karasu_shadows()

func _vfx_position_for(actor: Node3D, toward_camera: float = 0.0) -> Vector3:
	var center: Vector3 = actor.get_vfx_center() if actor.has_method("get_vfx_center") else actor.global_position + Vector3(0.0, -0.28, 0.0)
	if toward_camera != 0.0 and main_camera != null:
		var dir := (main_camera.global_position - center).normalized()
		center += dir * toward_camera
	return center

func _spawn_slash(world_pos: Vector3, texture: Texture2D, palette: int, flip_h: bool = false) -> void:
	if slash_effect_scene == null:
		return
	var slash := slash_effect_scene.instantiate()
	if slash == null:
		return
	add_child(slash)
	slash.global_position = world_pos
	slash.play_effect(texture, palette, 24.0, 1.0, flip_h)

func _launch_projectile(start_pos: Vector3, target_pos: Vector3, data: Resource, flip_h: bool = false) -> void:
	if projectile_scene == null:
		return
	var proj := projectile_scene.instantiate()
	if proj == null:
		return
	add_child(proj)
	var config := {
		"texture": data.get("projectile_texture"),
		"frame_size": data.get("projectile_frame_size"),
		"flight_frames": data.get("projectile_flight_frames"),
		"impact_frames": data.get("projectile_impact_frames"),
		"speed": data.get("projectile_speed"),
		"arc_height": data.get("projectile_arc_height"),
		"color": data.get("projectile_color"),
		"flip_h": flip_h,
	}
	proj.launch(start_pos, target_pos, config)
	await proj.impacted


func use_item_from_inventory(item: ItemData) -> void:
	if not battle_active or phase not in [Phase.PLAYER, Phase.CAMP] or item not in GameState.inventory:
		return
	var in_camp := phase == Phase.CAMP
	if item.is_equipment():
		var previous := GameState.equip_item(item)
		GameState.remove_item(item)
		if previous != null:
			GameState.add_item(previous)
		_sync_player_equipment_stats(true)
		AudioManager.play_equip()
		ui.log_heal("Você equipou [color=#%s]%s[/color] no slot de %s." % [item.get_rarity_hex(), item.item_name, item.get_slot_label()])
		ui.inventory_panel.refresh_items()
		return
	if item.item_type not in ["potion", "elixir"]:
		AudioManager.play_ui_denied()
		ui.log_str("Esse item ainda não pode ser usado. Ele foi mantido na mochila.")
		return
	if item.item_type == "potion" and player_node.health_component.current_hp == player_node.health_component.max_hp:
		AudioManager.play_ui_denied()
		ui.log_str("Sua vida já está cheia. A poção foi mantida na mochila.")
		return
	AudioManager.play_use_item()
	_enter_phase(Phase.RESOLVING)
	var sides := item.get_dice_sides()
	match item.item_type:
		"potion":
			var base_heal := item.roll_base_value()
			var dice_heal := dice_roller.roll(sides)
			var total_heal := base_heal + dice_heal
			var before_hp := player_node.health_component.current_hp
			player_node.health_component.heal(total_heal)
			var healed_amount := maxi(1, player_node.health_component.current_hp - before_hp)
			_spawn_heal_number(healed_amount, player_node)
			ui.log_heal("Você consumiu [color=#%s]%s[/color] (%d + 1d%d[%d]) e recuperou %d HP." % [item.get_rarity_hex(), item.item_name, base_heal, sides, dice_heal, healed_amount])
		"elixir":
			var chosen_stat: String = [player_node.stats_component.primary_stat, "agility"].pick_random()
			var buff_amount := maxi(1, item.roll_base_value())
			var turns := maxi(1, item.duration_turns)
			var bonus_dice := dice_roller.roll(sides)
			player_node.stats_component.apply_buff(chosen_stat, buff_amount, turns)
			equipment_effects.elixir_next_attack_bonus += bonus_dice
			buff_just_applied = not in_camp
			ui.log_heal("[color=#%s]%s[/color]: +%d %s por %d turnos e +%d de dano bônus (1d%d) no próximo ataque!" % [item.get_rarity_hex(), item.item_name, buff_amount, StatTheme.bbcode_stat(chosen_stat), turns, bonus_dice, sides])
	GameState.remove_item(item)
	if item.item_type == "elixir":
		AudioManager.play_buff_sfx(item_sfx)
	else:
		AudioManager.play_sfx(heal_sfx if item.item_type == "potion" else item_sfx)
	ui.inventory_panel.refresh_items()
	if in_camp:
		_enter_phase(Phase.CAMP)
	else:
		_on_player_defensive_action()
		await _set_turn("enemy")


func _on_enemy_died() -> void:
	if not battle_active or phase == Phase.LOOT or enemy_defeat_pending:
		return
	enemy_defeat_pending = true
	enemy_node.stats_component.clear_buffs()
	enemy_node.stats_component.aura_changed.emit("none", "")
	if ui.has_method("set_elite_mechanic_hint"):
		ui.set_elite_mechanic_hint("")
	if is_instance_valid(player_node) and player_node.sprite != null:
		player_node.sprite.modulate = Color.WHITE
	if buff_just_applied:
		buff_just_applied = false
	else:
		player_node.stats_component.tick_buffs()
	_refresh_status_badges()
	_enter_phase(Phase.RESOLVING)
	enemy_node.play_dead()
	await _wait_enemy_animation("Dead")
	await get_tree().create_timer(0.8).timeout
	var defeated_elite := enemy_node.enemy_data != null and enemy_node.enemy_data.is_elite
	var reward := Progression.encounter_xp(enemy_node.enemy_data.xp_reward)
	GameState.add_xp(reward)
	var coins_dropped := Progression.coin_reward(current_level) + (enemy_node.enemy_data.elite_coin_bonus if defeated_elite else 0)
	SaveManager.profile_data.coins += coins_dropped
	if ui.has_method("show_coin_drop"):
		var coin_screen_pos: Vector2 = main_camera.unproject_position(enemy_anchor.global_position) if main_camera != null else Vector2(640.0, 320.0)
		ui.show_coin_drop(coins_dropped, coin_screen_pos)
	GameState.encounters_won += 1
	if defeated_elite:
		rounds_since_last_elite = 0
		elites_defeated_in_run += 1
	else:
		rounds_since_last_elite += 1
	ui.update_expedition_progress(GameState.encounters_won, false, false)
	if not SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes):
		ui.log_str(SaveManager.last_error)
	if defeated_elite:
		ui.log_str("[color=yellow]ELITE DERROTADO! +%d XP | +%d moedas.[/color]" % [reward, coins_dropped])
		var unlocked_list := AchievementManager.record_enemy_defeat(enemy_node.enemy_data)
		for ach in unlocked_list:
			ui.log_str("[color=yellow]CONQUISTA DESBLOQUEADA: %s - %s[/color]" % [ach.title, ach.description])
			if ui.has_method("show_achievement_toast"):
				ui.show_achievement_toast(ach)
	else:
		ui.log_str("Inimigo derrotado! +%d XP | +%d moedas." % [reward, coins_dropped])
	while not level_up_queue.is_empty():
		_enter_phase(Phase.LEVEL_UP)
		var growth: Dictionary = level_up_queue.pop_front()
		player_node.play_level_up_effect()
		await ui.show_level_up(growth)
		var reached_level: int = int(growth.get("level", 0))
		var candidate: AttackData = GameState.get_random_unlearned_attack() if Progression.should_offer_attack_unlock(reached_level) else null
		if candidate != null and ui.has_method("show_learn_attack"):
			var equipped := GameState.get_equipped_attacks()
			if equipped.size() < 4:
				GameState.replace_attack(equipped.size(), candidate)
				attack_uses_remaining.append(candidate.max_uses)
				ui.setup_attacks(GameState.get_equipped_attacks(), attack_uses_remaining)
				ui.log_str("[color=yellow]Novo golpe aprendido: %s![/color]" % candidate.display_name)
				SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes)
			else:
				var replace_idx: int = await ui.show_learn_attack(candidate, equipped)
				if replace_idx >= 0 and GameState.replace_attack(replace_idx, candidate):
					if replace_idx < attack_uses_remaining.size():
						attack_uses_remaining[replace_idx] = candidate.max_uses
					ui.setup_attacks(GameState.get_equipped_attacks(), attack_uses_remaining)
					ui.log_str("[color=yellow]Novo golpe aprendido: %s![/color]" % candidate.display_name)
					SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes)
		await get_tree().create_timer(0.25).timeout
	if SaveManager.can_upgrade_backpack() and randf() <= backpack_drop_chance:
		if SaveManager.upgrade_backpack(1):
			ui.inventory_panel.refresh_items()
			AudioManager.play_buff_sfx(item_sfx)
			AudioManager.play_ui_choose()
			var new_limit := SaveManager.get_backpack_limit()
			if ui.has_method("show_backpack_drop_toast"):
				var drop_screen_pos: Vector2 = main_camera.unproject_position(enemy_anchor.global_position) if main_camera != null else Vector2.ZERO
				ui.show_backpack_drop_toast(new_limit, drop_screen_pos)
			ui.log_heal("Drop raro! Você encontrou +1 espaço de mochila (capacidade: %d)." % new_limit)
	var won_fx := equipment_effects.on_battle_won(GameState.get_equipped_list(), player_node.health_component, dice_roller)
	if int(won_fx.get("healed", 0)) > 0:
		_spawn_heal_number(int(won_fx["healed"]), player_node)
	for entry in won_fx.get("logs", []):
		ui.log_heal(entry)
	var loot_chance := 0.85 if defeated_elite else 0.4
	if randf() <= loot_chance and not loot_pool.is_empty():
		var rolled_loot := ItemCatalog.roll_loot_item(defeated_elite)
		pending_loot = rolled_loot if rolled_loot != null else loot_pool.pick_random()
		_enter_phase(Phase.LOOT)
		ui.show_loot_screen(pending_loot)
	else:
		await _procede_to_next_enemy()

func _wait_enemy_animation(animation_name: String) -> void:
	var frames := enemy_node.anim_sprite.sprite_frames
	if frames == null or not frames.has_animation(animation_name):
		await get_tree().process_frame
		return
	var duration := 0.0
	for index in range(frames.get_frame_count(animation_name)):
		duration += frames.get_frame_duration(animation_name, index) / maxf(0.01, frames.get_animation_speed(animation_name))
	await get_tree().create_timer(maxf(0.01, duration)).timeout

func _on_loot_decision(decision: String, item: ItemData) -> void:
	if phase != Phase.LOOT or item == null or item != pending_loot:
		return
	match decision:
		"equip":
			if item.is_equipment():
				var old_item := GameState.equip_item(item)
				if old_item != null:
					if GameState.add_item(old_item):
						ui.log_str("%s anterior foi guardado na Mochila." % old_item.item_name)
					else:
						SaveManager.add_to_stash(old_item)
						ui.log_str("Mochila cheia! %s anterior foi enviado para o Baú." % old_item.item_name)
				_sync_player_equipment_stats(true)
				ui.log_heal("Você equipou [color=#%s]%s[/color]!" % [item.get_rarity_hex(), item.item_name])
			else:
				return
		"backpack":
			if not GameState.add_item(item):
				ui.show_loot_screen(item)
				return
		"stash": SaveManager.add_to_stash(item)
		"sell":
			SaveManager.add_coins(maxi(1, int(item.cost / 2)))
			if ui.has_method("update_coin_counter"):
				ui.update_coin_counter(true)
		_: return
	pending_loot = null
	ui.inventory_panel.refresh_items()
	await _procede_to_next_enemy()

func _procede_to_next_enemy() -> void:
	enemy_defeat_pending = false
	var entering_regular_camp := GameState.encounters_won > last_camp_encounter and GameState.encounters_won % 5 == 0
	var can_trigger_elite := (
		not elite_enemy_pool.is_empty()
		and GameState.encounters_won >= 5
		and rounds_since_last_elite >= ELITE_MIN_BREATHER_ROUNDS
		and not next_battle_is_elite
		and phase != Phase.CAMP
	)
	if can_trigger_elite and randf() <= ELITE_SPAWN_CHANCE:
		next_battle_is_elite = true
		pending_elite_enemy = elite_enemy_pool.pick_random()
		if entering_regular_camp:
			last_camp_encounter = GameState.encounters_won
		_setup_peaceful_room()
		_enter_phase(Phase.CAMP)
		return
	if entering_regular_camp:
		last_camp_encounter = GameState.encounters_won
		_setup_peaceful_room()
		_enter_phase(Phase.CAMP)
		return
	ui.attack_button.text = "ATACAR"
	ui.escape_button.text = "FUGIR"
	current_level = GameState.current_level
	await _spawn_enemy_for_level(current_level)

func _on_player_died() -> void:
	if not battle_active or _sacrifice_pending:
		return
	var equipped := GameState.get_equipped_list()
	if not equipped.is_empty() and ui.has_method("show_sacrifice_modal"):
		_sacrifice_pending = true
		_enter_phase(Phase.SACRIFICE)
		ui.log_damage("[color=gold]ÚLTIMO SUSPIRO![/color] Você pode sacrificar um item equipado para continuar lutando!")
		ui.show_sacrifice_modal(equipped, player_node.health_component.max_hp)
		return
	_finalize_player_death()

func resolve_sacrifice(slot: String) -> void:
	if not _sacrifice_pending:
		return
	_sacrifice_pending = false
	if ui.has_method("hide_sacrifice_modal"):
		ui.hide_sacrifice_modal()
	if slot == "":
		_finalize_player_death()
		return
	var item := GameState.get_equipped_item(slot)
	if item == null:
		_finalize_player_death()
		return
	var max_hp_before := player_node.health_component.max_hp
	var heal_info := EquipmentEffects.calculate_sacrifice_heal(item, max_hp_before, dice_roller)
	GameState.sacrifice_equipped_item(slot)
	_sacrificed_items_run.append(item)
	_sync_player_equipment_stats(false, true)
	var revived_hp := player_node.health_component.revive(int(heal_info["total"]))
	if player_node.has_method("revive_visual"):
		player_node.revive_visual()
	AudioManager.play_buff_sfx(heal_sfx)
	player_node.play_level_up_effect()
	_spawn_heal_number(revived_hp, player_node)
	var extra_note := " (DOBRO da Paçoquita!)" if bool(heal_info.get("is_pacoquita", false)) else ""
	ui.log_heal("[color=gold]TRAÇO SACRIFICADO![/color] [color=#%s]%s[/color] foi destruído! Você voltou com %d HP (%d + 1d%d[%d]%s)!" % [
		item.get_rarity_hex(),
		item.item_name,
		revived_hp,
		int(heal_info["base"]),
		int(heal_info["sides"]),
		int(heal_info["dice_roll"]),
		extra_note
	])
	_player_petrified_turns = 0
	if is_instance_valid(player_node) and player_node.sprite != null:
		player_node.sprite.modulate = Color.WHITE
	_refresh_status_badges()
	_refresh_elite_mechanic_hint()
	_enter_phase(Phase.PLAYER)

func _finalize_player_death() -> void:
	if not battle_active:
		return
	battle_active = false
	_enter_phase(Phase.FINISHED)
	# Captura resumo antes da permadeath limpar o estado da run
	var lost_items: Array[ItemData] = []
	for eq in GameState.get_equipped_list():
		if eq != null:
			lost_items.append(eq)
	for bag_item in GameState.inventory:
		if bag_item != null:
			lost_items.append(bag_item)
	var defeat_summary := {
		"class_name": GameState.selected_class.display_name if GameState.selected_class != null else "Herói",
		"level": GameState.current_level,
		"victories": GameState.encounters_won,
		"sacrificed_items": _sacrificed_items_run.duplicate(),
		"lost_items": lost_items,
	}
	# Persist permadeath before any animation or navigation.
	if not SaveManager.clear_active_run():
		ui.log_str(SaveManager.last_error)
	GameState.complete_run(false)
	GameState.reset_run()
	GameState.load_inventory_from_save()
	ui.log_damage("Você foi derrotado. Personagem, equipamentos e mochila foram perdidos (apenas o Baú sobreviveu).")
	player_node.play_dead()
	await get_tree().create_timer(1.5).timeout
	if ui != null and ui.has_method("show_game_over_modal"):
		ui.show_game_over_modal(defeat_summary)
	battle_finished.emit(false)


func return_to_menu_from_defeat() -> void:
	if ui != null and ui.has_method("hide_game_over_modal"):
		ui.hide_game_over_modal()
	GameState.returning_from_battle = true
	GameState.shop_has_new_items = true
	SceneTransition.change_scene_void("res://Scenes/3D/lobby_3d.tscn")

func _sync_player_equipment_stats(adjust_current_hp: bool = false, keep_dead_zero: bool = false) -> void:
	if not is_instance_valid(player_node):
		return
	var equipped := GameState.get_equipped_list()
	player_node.stats_component.set_equipment_bonuses(equipped)
	var target_max_hp := player_node.stats_component.get_value("max_hp")
	if keep_dead_zero:
		player_node.health_component.max_hp = maxi(1, target_max_hp)
	elif adjust_current_hp:
		player_node.health_component.set_max_hp(target_max_hp, true)
	else:
		player_node.health_component.setup(target_max_hp)
	if ui.has_method("update_equipped_traits"):
		ui.update_equipped_traits(GameState.equipped_items)

func _on_player_shield_changed(current_shield: int) -> void:
	if ui.has_method("update_player_shield"):
		ui.update_player_shield(current_shield)

func _on_player_health_changed(current: int, maximum: int) -> void:
	ui.update_player_health(current, maximum)

func _on_enemy_health_changed(current: int, maximum: int) -> void:
	ui.update_enemy_health(current, maximum)


func _on_player_level_up(new_level: int) -> void:
	var str_roll = dice_roller.roll(4)
	var int_roll = dice_roller.roll(4)
	var fai_roll = dice_roller.roll(4)
	var agi_roll = dice_roller.roll(4)

	player_node.stats_component.apply_level_up(str_roll, int_roll, fai_roll, agi_roll)
	player_node.health_component.increase_max_hp(str_roll)

	if not GameState.rolled_attributes.is_empty():
		GameState.rolled_attributes["strength"] += str_roll
		GameState.rolled_attributes["intelligence"] += int_roll
		GameState.rolled_attributes["faith"] += fai_roll
		GameState.rolled_attributes["agility"] += agi_roll

	level_up_queue.append({
		"level": new_level,
		"bonuses": [str_roll, int_roll, fai_roll, agi_roll],
		"attributes": GameState.rolled_attributes.duplicate(true),
	})

	ui.log_str("[color=yellow]LEVEL UP! Você alcançou o Nível %d![/color]" % new_level)
	ui.log_str("Atributos aumentaram: %s+%d, %s+%d, %s+%d, %s+%d" % [
		StatTheme.bbcode_stat("strength", "FOR"), str_roll,
		StatTheme.bbcode_stat("intelligence", "INT"), int_roll,
		StatTheme.bbcode_stat("faith", "FÉ"), fai_roll,
		StatTheme.bbcode_stat("agility", "AGI"), agi_roll
	])



# --- Utils ---

func _get_player_attack_damage_color(attack_data: AttackData = null) -> Color:
	if player_node == null or player_node.stats_component == null:
		return StatTheme.COLOR_STRENGTH
	# Se houver um buff ativo no atributo de ataque, prioriza a cor do atributo buffado
	if player_node.stats_component.get_modifier("attack") > 0:
		var buff_key := str(player_node.stats_component.active_buff.get("stat", "")).to_lower().strip_edges()
		if buff_key == "primary_stat":
			buff_key = player_node.stats_component.primary_stat.to_lower().strip_edges()
		if buff_key in ["strength", "intelligence", "faith", "agility", "defense"]:
			return StatTheme.color_for(buff_key)
	# Caso contrário, usa a cor do atributo principal da classe do jogador
	var primary := player_node.stats_component.primary_stat.to_lower().strip_edges()
	if not primary.is_empty():
		return StatTheme.color_for(primary)
	if attack_data != null and attack_data.damage_type == "magic":
		return StatTheme.COLOR_INTELLIGENCE
	return StatTheme.COLOR_STRENGTH

func _spawn_combat_number(
	amount: int,
	actor: Node3D,
	is_critical: bool = false,
	custom_color: Color = Color(0, 0, 0, 0),
	prefix: String = ""
) -> void:
	if damage_text_scene == null or actor == null or main_camera == null:
		return
	var text_node = damage_text_scene.instantiate()
	ui.add_child(text_node)
	var spawn_pos := main_camera.unproject_position(actor.global_position) + Vector2(0, -30)
	text_node.start(amount, spawn_pos, is_critical, custom_color, prefix)

func _spawn_item_damage_popup(
	amount: int,
	actor: Node3D,
	label_name: String,
	color: Color,
	index: int = 0,
	icon_tex: Texture2D = null
) -> void:
	if amount <= 0 or damage_text_scene == null or actor == null or main_camera == null:
		return
	var text_node = damage_text_scene.instantiate()
	ui.add_child(text_node)
	var side := 1.0 if (index % 2 == 0) else -1.0
	var lateral_offset := Vector2(side * 105.0, -56.0 - float(index) * 34.0)
	var spawn_pos := main_camera.unproject_position(actor.global_position) + lateral_offset
	if text_node.has_method("start_item_effect"):
		var display_txt := "+%d" % amount if icon_tex != null else "+%d %s" % [amount, label_name]
		text_node.start_item_effect(display_txt, spawn_pos, color, side * 34.0, 1.15, icon_tex)
	else:
		text_node.start(amount, spawn_pos, false, color, "+")

func _spawn_heal_number(amount: int, actor: Node3D) -> void:
	if amount <= 0 or damage_text_scene == null or actor == null or main_camera == null:
		return
	var text_node = damage_text_scene.instantiate()
	ui.add_child(text_node)
	var spawn_pos := main_camera.unproject_position(actor.global_position) + Vector2(0, -30)
	text_node.start_heal(amount, spawn_pos)

func _spawn_miss_text(actor: Node3D) -> void:
	if damage_text_scene == null or actor == null or main_camera == null:
		return
	var text_node = damage_text_scene.instantiate()
	ui.add_child(text_node)
	var spawn_pos := main_camera.unproject_position(actor.global_position) + Vector2(0, -34)
	text_node.start_miss(spawn_pos)

func trigger_hit_pause(duration: float = 0.05) -> void:
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func trigger_camera_shake(intensity: float, duration: float) -> void:
	if not main_camera: return

	var tween = create_tween()
	var orig_h_offset = main_camera.h_offset
	var orig_v_offset = main_camera.v_offset

	# No 3D, sacudir o h_offset e v_offset da câmera é mais suave que rotacioná-la
	tween.tween_property(main_camera, "h_offset", intensity, duration * 0.2)
	tween.tween_property(main_camera, "v_offset", intensity, duration * 0.2)
	tween.tween_property(main_camera, "h_offset", -intensity, duration * 0.2)
	tween.tween_property(main_camera, "v_offset", -intensity, duration * 0.2)

	# Retorna ao eixo original
	tween.tween_property(main_camera, "h_offset", orig_h_offset, duration * 0.2)
	tween.tween_property(main_camera, "v_offset", orig_v_offset, duration * 0.2)
