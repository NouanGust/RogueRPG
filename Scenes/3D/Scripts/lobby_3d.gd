class_name LobbyController3D
extends Node3D

@onready var camera: Camera3D = $DynamicCamera

#========================
# Markers 
#========================
@onready var pos_main: Marker3D = $CameraStations/PosMain
@onready var pos_stash: Marker3D = $CameraStations/PosStash
@onready var pos_creation: Marker3D = $CameraStations/PosCreation


#========================
# UI
#========================
@onready var main_ui: Control = $UILayer/MainUI
@onready var title_ui: Control = $UILayer/TitleMenuUI
@onready var stash_ui: Control = $UILayer/StashUI
@onready var creation_ui: Control = $UILayer/CreationUI
@onready var roll_ui: Control = $UILayer/AtrributesScene
@onready var save_ui: Control = $UILayer/SaveUI

@onready var battle_button: Button = $UILayer/MainUI/MarginContainer/HBoxContainer/BattleButton
@onready var stash_button: Button = $UILayer/MainUI/MarginContainer/HBoxContainer/StashButton
@onready var stash_back_button: Button = $UILayer/StashUI/MarginContainer/VBoxContainer/HBoxContainer3/StartButton
@onready var fade_sceen: ColorRect = $UILayer/TransitionLayer
@onready var profile_label: Label = $UILayer/MainUI/MarginContainer/ProfileNameLabel
@onready var stats_label: RichTextLabel = $UILayer/MainUI/MarginContainer/HBoxContainer2/Panel/MarginContainer/PlayerActorInfos


const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")

@onready var player_node: PlayerActor3D = $PlayerActor3D
var is_moving: bool = false
var settings_ui: Control
var settings_return_ui: Control
var menu_back_button: Button
var achievements_ui: AchievementsPanel
var _stash_new_badge: PanelContainer
var _inspect_ui: Control
var _inspect_rtl: RichTextLabel
var _pos_inspect: Marker3D
var _player_click_area: Area3D

func _ready() -> void:
	
	title_ui.play_now_requested.connect(_on_play_now_requested)
	title_ui.new_game_requested.connect(_on_new_game_requested)
	title_ui.load_game_requested.connect(_on_load_game_requested)
	title_ui.config_requested.connect(_on_settings_requested)
	creation_ui.class_confirmed.connect(_on_class_confirmed_in_lobby)
	creation_ui.back_requested.connect(_on_class_back_requested)
	roll_ui.roll_confirmed.connect(_on_roll_confirmed_in_lobby)
	roll_ui.back_requested.connect(func(): _switch_ui(creation_ui))
	save_ui.load_confirmed.connect(_on_save_selected_in_lobby)
	save_ui.back_requested.connect(_on_load_back_requested)
	battle_button.pressed.connect(_on_start_battle_pressed)
	stash_button.pressed.connect(_open_stash)
	stash_back_button.pressed.connect(func(): move_to_station(pos_main, main_ui))
	_setup_stash_new_badge()
	_setup_character_inspection()
	AudioManager.play_menu_music()
	fade_sceen.hide()
	settings_ui = preload("res://Scenes/main/SettingsScene.tscn").instantiate()
	$UILayer.add_child(settings_ui)
	settings_ui.hide()
	settings_ui.back_requested.connect(func(): _switch_ui(settings_return_ui if settings_return_ui else title_ui))
	achievements_ui = preload("res://Scenes/ui/achievements_panel.tscn").instantiate() as AchievementsPanel
	$UILayer.add_child(achievements_ui)
	achievements_ui.hide()
	var navigation := HBoxContainer.new()
	navigation.position = Vector2(24, 24)
	navigation.theme = preload("res://Scenes/ui/adventure_theme.tres")
	navigation.add_theme_constant_override("separation", 12)
	main_ui.add_child(navigation)
	menu_back_button = Button.new()
	menu_back_button.text = "Voltar ao menu"
	menu_back_button.custom_minimum_size = Vector2(150, 40)
	menu_back_button.add_theme_stylebox_override("normal", preload("res://Assets/Themes/quit_button.tres"))
	menu_back_button.add_theme_stylebox_override("hover", preload("res://Assets/Themes/quit_button_hover.tres"))
	menu_back_button.add_theme_stylebox_override("pressed", preload("res://Assets/Themes/quit_button_hover.tres"))
	navigation.add_child(menu_back_button)
	menu_back_button.pressed.connect(_return_to_title)
	KeyboardNav.attach_key_hint(menu_back_button, "ESC")
	KeyboardNav.attach_key_hint(battle_button, "R")
	KeyboardNav.attach_key_hint(stash_button, "E")
	KeyboardNav.attach_key_hint(stash_back_button, "ESC")
	var config_button := Button.new()
	config_button.text = "Configurações"
	config_button.custom_minimum_size = Vector2(150, 40)
	navigation.add_child(config_button)
	config_button.pressed.connect(_on_settings_requested)
	KeyboardNav.attach_key_hint(config_button, "G")
	var achievements_button := Button.new()
	achievements_button.text = "Conquistas"
	achievements_button.custom_minimum_size = Vector2(150, 40)
	navigation.add_child(achievements_button)
	KeyboardNav.attach_key_hint(achievements_button, "C")
	achievements_button.pressed.connect(func():
		if AudioManager.has_method("play_ui_click"):
			AudioManager.play_ui_click()
		if achievements_ui:
			achievements_ui.open_panel())

	if LocalizationManager != null:
		LocalizationManager.language_changed.connect(_on_language_changed)
	
	if GameState.get("returning_from_battle"):
		GameState.returning_from_battle = false
		_handle_return_from_battle()
		
	else:
		_switch_ui(title_ui)
		title_ui.modulate.a = 0.0
		camera.global_position = pos_main.global_position + Vector3(0, 2.0, 3.0)
		camera.global_rotation = pos_main.global_rotation
		camera.rotation_degrees.x -= 15
	
		_play_intro()

func _unhandled_input(event: InputEvent) -> void:
	if _inspect_ui != null and _inspect_ui.visible:
		if event is InputEventKey and event.pressed and not event.echo and event.is_action_pressed("ui_cancel"):
			move_to_station(pos_main, main_ui)
			get_viewport().set_input_as_handled()
		return
	if main_ui != null and main_ui.visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _try_click_player_sprite(event.position):
			get_viewport().set_input_as_handled()
			return
	if is_moving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit:
		return
	if achievements_ui != null and achievements_ui.visible:
		return
	if settings_ui != null and settings_ui.visible:
		if event.is_action_pressed("ui_cancel"):
			_switch_ui(settings_return_ui if settings_return_ui else title_ui)
			get_viewport().set_input_as_handled()
		return
	if stash_ui != null and stash_ui.visible:
		if event.is_action_pressed("ui_cancel") or event.keycode == KEY_E:
			move_to_station(pos_main, main_ui)
			get_viewport().set_input_as_handled()
		return
	if main_ui != null and main_ui.visible:
		match event.keycode:
			KEY_R:
				_on_start_battle_pressed()
				get_viewport().set_input_as_handled()
			KEY_E:
				_open_stash()
				get_viewport().set_input_as_handled()
			KEY_C:
				if AudioManager.has_method("play_ui_click"):
					AudioManager.play_ui_click()
				if achievements_ui:
					achievements_ui.open_panel()
				get_viewport().set_input_as_handled()
			KEY_G:
				_on_settings_requested()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				_return_to_title()
				get_viewport().set_input_as_handled()

func _on_language_changed(_locale: String) -> void:
	if main_ui != null and main_ui.visible:
		_update_main_ui_info()
	if stash_ui != null and stash_ui.visible and stash_ui.has_method("refresh_from_profile"):
		stash_ui.refresh_from_profile()


func _update_main_ui_info() -> void:
	if SaveManager.current_profile_name != "":
		profile_label.text = tr("Perfil Ativo: %s") % SaveManager.current_profile_name
	else:
		profile_label.text = tr("Nenhum Perfil")

	if GameState.selected_class != null:
		player_node.stats_component.set_equipment_bonuses(GameState.get_equipped_list())
		var eq_max_hp := player_node.stats_component.get_value("max_hp")
		if player_node.health_component.max_hp != eq_max_hp:
			player_node.health_component.setup(eq_max_hp)
		var char_class := tr(GameState.selected_class.display_name)
		var attrs = GameState.rolled_attributes
		var current_level = GameState.current_level
		
		var info_text := _build_character_info_bbcode()
		stats_label.text = info_text
		if _inspect_rtl != null:
			_inspect_rtl.text = info_text
	else:
		var empty_msg := tr("Nenhum herói vivo.")
		stats_label.text = empty_msg
		if _inspect_rtl != null:
			_inspect_rtl.text = empty_msg

func _build_character_info_bbcode() -> String:
	var char_class := tr(GameState.selected_class.display_name)
	var attrs = GameState.rolled_attributes
	var current_level = GameState.current_level

	var info_text = "[b][color=#f5d76e]%s[/color][/b] %s (%s)\n" % [tr("Classe:"), char_class, tr("Nível %d") % current_level]
	info_text += "[b][color=#94d2bd]XP:[/color][/b] %d / %d\n\n" % [GameState.current_xp, GameState.get_xp_required()]

	var current_hp = player_node.health_component.current_hp
	var max_hp = player_node.health_component.max_hp
	var base_hp = GameState.selected_class.base_hp
	var bonus_hp = max_hp - base_hp
	var hp_tooltip = tr("Base: %d | Modificador: %d") % [base_hp, bonus_hp]
	if bonus_hp >= 0: hp_tooltip = tr("Base: %d | Modificador: +%d") % [base_hp, bonus_hp]
	info_text += "[hint=%s][b][color=#%s]HP:[/color][/b] %d/%d[/hint]\n" % [hp_tooltip, StatTheme.HEX_AGILITY, current_hp, max_hp]

	var primary_stat = GameState.selected_class.main_attribute
	var main_stat_value = attrs.get(primary_stat, 0)
	var class_base_atk = GameState.selected_class.base_attack
	var total_base_atk = class_base_atk + main_stat_value
	var agi_value = attrs.get("agility", 0)
	var class_base_def = GameState.selected_class.base_defense
	var total_base_def = class_base_def + int(agi_value / 2)
	var mod_atk = 0
	var mod_def = 0
	if player_node.stats_component.has_method("get_modifier"):
		mod_atk = player_node.stats_component.get_modifier("attack")
		mod_def = player_node.stats_component.get_modifier("defense")

	var stat_names = {
		"strength": tr("Força"),
		"intelligence": tr("Inteligência"),
		"faith": tr("Fé"),
		"agility": tr("Agilidade")
	}
	var stat_name_loc: String = str(stat_names.get(primary_stat, primary_stat.capitalize()))
	var atk_tooltip = tr("Ataque da Classe: %d | Bónus (%s): +%d | Modificadores: %d") % [class_base_atk, stat_name_loc, main_stat_value, mod_atk]
	if mod_atk > 0: atk_tooltip = tr("Ataque da Classe: %d | Bónus (%s): +%d | Modificadores: +%d") % [class_base_atk, stat_name_loc, main_stat_value, mod_atk]
	var def_tooltip = tr("Defesa da Classe: %d | Bónus (Agilidade): +%d | Modificadores: %d") % [class_base_def, int(agi_value / 2), mod_def]
	if mod_def > 0: def_tooltip = tr("Defesa da Classe: %d | Bónus (Agilidade): +%d | Modificadores: +%d") % [class_base_def, int(agi_value / 2), mod_def]

	var total_mdef := player_node.stats_component.get_value("magic_defense")
	info_text += "[hint=%s][b][color=#%s]%s[/color][/b] %d[/hint]\n" % [atk_tooltip, StatTheme.HEX_STRENGTH, tr("Dano:"), total_base_atk + mod_atk]
	info_text += "[hint=%s][b][color=#%s]%s[/color][/b] %d[/hint]\n" % [def_tooltip, StatTheme.HEX_DEFENSE, tr("Defesa Física:"), total_base_def + mod_def]
	info_text += "[b][color=#%s]%s[/color][/b] %d\n\n" % [StatTheme.HEX_INTELLIGENCE, tr("Defesa Mágica:"), total_mdef]

	for stat_key in stat_names.keys():
		var base_val = attrs.get(stat_key, 0)
		var mod_val = 0
		if player_node.stats_component.has_method("get_modifier"):
			mod_val = player_node.stats_component.get_modifier(stat_key)
		var total_val = base_val + mod_val
		var stat_tooltip = tr("Valor Base (Dado): %d | Modificador: %d") % [base_val, mod_val]
		if mod_val >= 0: stat_tooltip = tr("Valor Base (Dado): %d | Modificador: +%d") % [base_val, mod_val]
		info_text += "[hint=%s][color=#%s]%s:[/color] %d[/hint]\n" % [stat_tooltip, StatTheme.color_for(stat_key).to_html(false), stat_names[stat_key], total_val]

	info_text += "\n[b][color=#f5d76e]%s[/color][/b]\n" % (tr("Traços Equipados (%d/3):") % GameState.get_equipped_count())
	var slot_pt := {"defense": tr("Def"), "attack": tr("Atq"), "special": tr("Esp")}
	for slot in GameState.EQUIPMENT_SLOTS:
		var eq_item: ItemData = GameState.get_equipped_item(slot)
		if eq_item != null:
			info_text += "[color=#%s]%s: %s (d%d)[/color]\n" % [eq_item.get_rarity_hex(), slot_pt[slot], tr(eq_item.item_name), eq_item.get_dice_sides()]
		else:
			info_text += "[color=#7f8c9a]%s: —[/color]\n" % slot_pt[slot]
	return info_text

func _open_stash() -> void:
	GameState.shop_has_new_items = false
	_update_stash_badge()
	move_to_station(pos_stash, stash_ui)

func _setup_stash_new_badge() -> void:
	if stash_button == null or _stash_new_badge != null:
		return
	_stash_new_badge = PanelContainer.new()
	_stash_new_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stash_new_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_stash_new_badge.offset_left = -56
	_stash_new_badge.offset_top = -12
	_stash_new_badge.offset_right = 8
	_stash_new_badge.offset_bottom = 12
	var sb := StatTheme.make_rounded_style(Color(0.88, 0.24, 0.18, 0.96), Color(1.0, 0.84, 0.35, 1.0), 8, 2, 6.0, 1.0)
	_stash_new_badge.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = tr("NOVO!")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.85, 1.0))
	_stash_new_badge.add_child(lbl)
	stash_button.add_child(_stash_new_badge)
	_update_stash_badge()

func _update_stash_badge() -> void:
	if _stash_new_badge != null:
		_stash_new_badge.visible = GameState.shop_has_new_items

func _setup_character_inspection() -> void:
	if main_ui != null:
		main_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mc := main_ui.get_node_or_null("MarginContainer") as Control
		if mc != null:
			mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hbox1 := main_ui.get_node_or_null("MarginContainer/HBoxContainer") as Control
		if hbox1 != null:
			hbox1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hbox2 := main_ui.get_node_or_null("MarginContainer/HBoxContainer2") as Control
		if hbox2 != null:
			hbox2.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var old_panel := $UILayer/MainUI/MarginContainer/HBoxContainer2/Panel as Control
	if old_panel != null:
		old_panel.hide()
		var hint_lbl := Label.new()
		hint_lbl.text = tr("Clique no herói para ver a ficha")
		hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint_lbl.add_theme_font_size_override("font_size", 14)
		hint_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.95, 0.62))
		hint_lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.05, 0.85))
		hint_lbl.add_theme_constant_override("shadow_offset_x", 1)
		hint_lbl.add_theme_constant_override("shadow_offset_y", 1)
		$UILayer/MainUI/MarginContainer/HBoxContainer2.add_child(hint_lbl)

	if player_node != null:
		_pos_inspect = Marker3D.new()
		_pos_inspect.name = "PosInspect"
		$CameraStations.add_child(_pos_inspect)
		_pos_inspect.global_position = player_node.global_position + Vector3(0.48, 0.08, 1.45)
		_pos_inspect.global_rotation = pos_main.global_rotation

		_player_click_area = Area3D.new()
		_player_click_area.input_ray_pickable = true
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.1, 1.6, 0.5)
		shape.shape = box
		shape.position = Vector3(0.0, 0.15, 0.0)
		_player_click_area.add_child(shape)
		player_node.add_child(_player_click_area)
		_player_click_area.input_event.connect(_on_player_area_input)
		_player_click_area.mouse_entered.connect(func():
			if main_ui != null and main_ui.visible and player_node.sprite != null:
				player_node.sprite.modulate = Color(1.12, 1.12, 1.12, 1.0))
		_player_click_area.mouse_exited.connect(func():
			if player_node.sprite != null:
				player_node.sprite.modulate = Color.WHITE)

	_inspect_ui = Control.new()
	_inspect_ui.name = "InspectUI"
	_inspect_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inspect_ui.theme = preload("res://Scenes/ui/adventure_theme.tres")
	_inspect_ui.hide()
	$UILayer.add_child(_inspect_ui)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	_inspect_ui.add_child(margin)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var inner_pad := KenneyUI.apply_ornate_panel(panel, KenneyUI.TEX_BORDER_024, KenneyUI.COL_BORDER_SUBTLE, KenneyUI.COL_BG_DEEP, 26, 24)
	margin.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	inner_pad.add_child(vbox)

	var title := Label.new()
	title.text = tr("FICHA DO HERÓI")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", KenneyUI.FONT_TITLE)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 1.0))
	vbox.add_child(title)

	_inspect_rtl = RichTextLabel.new()
	_inspect_rtl.bbcode_enabled = true
	_inspect_rtl.fit_content = true
	_inspect_rtl.scroll_active = false
	_inspect_rtl.custom_minimum_size = Vector2(360, 0)
	_inspect_rtl.add_theme_font_size_override("normal_font_size", 17)
	_inspect_rtl.add_theme_color_override("default_color", KenneyUI.COL_TEXT_WHITE)
	vbox.add_child(_inspect_rtl)

	var back_btn := Button.new()
	back_btn.text = tr("Voltar")
	back_btn.custom_minimum_size = Vector2(0, 44)
	KenneyUI.style_framed_button(back_btn, 19, true)
	KeyboardNav.attach_key_hint(back_btn, "ESC")
	back_btn.pressed.connect(func():
		AudioManager.play_ui_cancel()
		move_to_station(pos_main, main_ui))
	vbox.add_child(back_btn)

func _try_click_player_sprite(screen_pos: Vector2) -> bool:
	if is_moving or main_ui == null or not main_ui.visible or GameState.selected_class == null:
		return false
	if camera == null or player_node == null or not player_node.visible:
		return false
	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_dir := camera.project_ray_normal(screen_pos)
	var center := player_node.global_position + Vector3(0.0, 0.15, 0.0)
	if is_equal_approx(ray_dir.z, 0.0):
		return false
	var t := (center.z - ray_origin.z) / ray_dir.z
	if t <= 0.0:
		return false
	var hit := ray_origin + ray_dir * t
	if absf(hit.x - center.x) <= 0.75 and absf(hit.y - center.y) <= 1.05:
		AudioManager.play_ui_click()
		_update_main_ui_info()
		move_to_station(_pos_inspect, _inspect_ui)
		return true
	return false

func _on_player_area_input(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if is_moving or main_ui == null or not main_ui.visible or GameState.selected_class == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		AudioManager.play_ui_click()
		_update_main_ui_info()
		move_to_station(_pos_inspect, _inspect_ui)

func _play_intro() -> void:
	var tween = create_tween().set_parallel(true)
	tween.tween_property(fade_sceen, "color:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	
	tween.tween_property(camera, "global_position", pos_main.global_position, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera, "global_rotation", pos_main.global_rotation, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	
	tween.tween_property(title_ui, "modulate:a", 1.0, 0.55).set_delay(0.15).set_trans(Tween.TRANS_SINE)
	
	await tween.finished
	fade_sceen.hide()

func _on_play_now_requested() -> void:
	AudioManager.play_ui_click()
	if not GameState.prepare_quick_start():
		_show_save_error()
		return
	GameState.encounters_won = 0
	SceneTransition.change_scene("res://Scenes/3D/battle_scene_3d.tscn")

func _on_new_game_requested() -> void:
	_on_load_game_requested()
	save_ui.new_profile_input.grab_focus()

func _on_settings_requested() -> void:
	settings_return_ui = main_ui if main_ui.visible else title_ui
	_switch_ui(settings_ui)

func _return_to_title() -> void:
	if is_moving:
		return
	if GameState.can_enter_battle() and not SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes):
		_show_save_error()
		return
	move_to_station(pos_main, title_ui)


func _on_load_game_requested() -> void:
	AudioManager.play_ui_click()
	if save_ui.has_method("refresh_save_list"):
		save_ui.refresh_save_list()
		
	_switch_ui(save_ui)


func _on_load_back_requested() -> void:
	AudioManager.play_ui_cancel()
	_switch_ui(title_ui)
	
	
func _on_class_confirmed_in_lobby() -> void:
	_show_attribute_roll_ui()

func _on_class_back_requested() -> void:
	move_to_station(pos_main, title_ui)

func _on_save_selected_in_lobby(save_filename: String) -> void:
	if not SaveManager.load_profile(save_filename):
		save_ui.show_error(SaveManager.last_error)
		return

	if GameState.selected_class != null:
		if player_node:
			player_node.show()
			if player_node.has_method("setup"):
				player_node.setup(GameState.selected_class, GameState.rolled_attributes)
		_switch_ui(main_ui)
	
		
	else:
		GameState.start_new_run()
		creation_ui.prepare_selection()
		move_to_station(pos_creation, creation_ui)


func _on_start_battle_pressed() -> void:
	if not GameState.can_enter_battle():
		return
	AudioManager.play_ui_click()
	if not SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes):
		_show_save_error()
		return
	GameState.encounters_won = 0
	SceneTransition.change_scene("res://Scenes/3D/battle_scene_3d.tscn")

func _handle_return_from_battle() -> void:
	
	if GameState.selected_class != null:
		_snap_camera_to(pos_main)
		if player_node:
			player_node.show()
			if player_node.has_method("setup"):
				player_node.setup(GameState.selected_class, GameState.rolled_attributes)
		_switch_ui(main_ui)
	else:
		if SaveManager.current_profile_name != "":
			GameState.start_new_run()
			creation_ui.prepare_selection()
			_snap_camera_to(pos_creation)
			_switch_ui(creation_ui)
		else:
			_snap_camera_to(pos_main)
			_switch_ui(title_ui)

func _show_attribute_roll_ui() -> void:
	if roll_ui.has_method("prepare_roll"):
		roll_ui.prepare_roll()
	
	roll_ui.show()
	roll_ui.modulate.a = 0.0
	
	var screen_height := get_viewport().get_visible_rect().size.y
	
	var tween := create_tween().set_parallel(true)
	tween.tween_property(creation_ui, "position:y", -screen_height, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(roll_ui, "modulate:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_delay(0.2)
	
	await tween.finished
	
	creation_ui.hide()
	creation_ui.position.y = 0


func _on_roll_confirmed_in_lobby() -> void:
	GameState.grant_starting_kit_for_class(GameState.selected_class)
	if not SaveManager.save_active_run(GameState.selected_class, GameState.rolled_attributes):
		_show_save_error()
		return
	if player_node:
		player_node.show()
		
		if player_node.has_method("setup"):
			player_node.setup(GameState.selected_class, GameState.rolled_attributes)
	
	roll_ui.hide()
	move_to_station(pos_main, main_ui)


func move_to_station(target_marker: Marker3D, target_ui: Control):
	if is_moving: return
	is_moving = true
	
	_switch_ui(null)
	
	var tween = create_tween().set_parallel(true)
	var transition_time = 0.8
	tween.tween_property(camera, "global_position", target_marker.global_position, transition_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	
	var start_quat = camera.global_transform.basis.get_rotation_quaternion()
	var target_quat = target_marker.global_transform.basis.get_rotation_quaternion()
	
	tween.tween_property(camera, "quaternion", target_quat, transition_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	is_moving = false
	
	_switch_ui(target_ui)


func _switch_ui(active_ui: Control) -> void:
	if settings_ui: settings_ui.hide()
	if title_ui: title_ui.hide()
	if stash_ui: stash_ui.hide()
	if creation_ui: creation_ui.hide()
	if main_ui: main_ui.hide()
	if roll_ui: roll_ui.hide()
	if save_ui: save_ui.hide()
	if _inspect_ui: _inspect_ui.hide()
	
	if active_ui:
		active_ui.show()
		active_ui.modulate.a = 1.0
		if active_ui == main_ui:
			_update_main_ui_info()
			_update_stash_badge()
		elif active_ui == _inspect_ui:
			_update_main_ui_info()
		elif active_ui == stash_ui:
			stash_ui.refresh_from_profile()

func _show_save_error() -> void:
	var dialog := AcceptDialog.new()
	dialog.dialog_text = SaveManager.last_error
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.popup_centered()


func _snap_camera_to(marker: Marker3D) -> void:
	camera.global_position = marker.global_position
	camera.global_rotation = marker.global_rotation
