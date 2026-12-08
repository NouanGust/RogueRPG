class_name AttributeRoll3D
extends Control

signal roll_confirmed
signal back_requested

@export var visual_dice: AnimatedSprite2D

@onready var selected_class_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/SelectedClassLabel
@onready var instruction_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/InstructionsLabel

@onready var strength_panel: Control = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/StrengthPanel
@onready var strength_dice_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/StrengthPanel/MarginContainer/StrengthVBox/StrengthDiceLabel
@onready var strength_value_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/StrengthPanel/MarginContainer/StrengthVBox/StrengtValueLabel
@onready var strength_roll_button: Button = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/StrengthPanel/MarginContainer/StrengthVBox/StrengthRollButton

@onready var intelligence_panel: Control = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/IntelligencePanel
@onready var intelligence_dice_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/IntelligencePanel/MarginContainer/IntelligenceVBox/IntelligenceDiceLabel
@onready var intelligence_value_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/IntelligencePanel/MarginContainer/IntelligenceVBox/IntelligenceValueLabel
@onready var intelligence_roll_button: Button = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/IntelligencePanel/MarginContainer/IntelligenceVBox/IntelligenceRollButton

@onready var faith_panel: Control = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/FaithPanel
@onready var faith_dice_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/FaithPanel/MarginContainer/FaithVBox/FaithDiceLabel
@onready var faith_value_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/FaithPanel/MarginContainer/FaithVBox/FaithValueLabel
@onready var faith_roll_button: Button = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/FaithPanel/MarginContainer/FaithVBox/FaithRollButton

@onready var agility_panel: Control = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/AgilityPanel
@onready var agility_dice_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/AgilityPanel/MarginContainer/AgilityVBox/AgilityDiceLabel
@onready var agility_value_label: Label = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/AgilityPanel/MarginContainer/AgilityVBox/AgilityValueLabel
@onready var agility_roll_button: Button = $MarginContainer/VBoxContainer/ClassInfoPanel/ClassInfoMargin/ClassInfoVBox/AttributeGrid/AgilityPanel/MarginContainer/AgilityVBox/AgilityRollButton

@onready var back_button: Button = $MarginContainer/VBoxContainer/BottomBar/BackButton
@onready var roll_all_button: Button = $MarginContainer/VBoxContainer/BottomBar/RollAllButton
@onready var confirm_button: Button = $MarginContainer/VBoxContainer/BottomBar/ConfirmButton
@onready var test_3d_button: Button = $MarginContainer/VBoxContainer/BottomBar/Test3DButton

var is_rolling: bool = false
var has_general_reroll:bool = true

var selected_class: ClassData
var rolled_attributes := {
	"strength": null,
	"intelligence": null,
	"faith": null,
	"agility": null
}

func _ready() -> void:
	visual_dice.hide()
	test_3d_button.hide()
	back_button.pressed.connect(func():
		if not is_rolling:
			back_requested.emit())
	roll_all_button.pressed.connect(_on_roll_all_button_pressed)
	confirm_button.pressed.connect(_on_confirm_button_pressed)
	strength_roll_button.pressed.connect(_roll_single.bind("strength"))
	intelligence_roll_button.pressed.connect(_roll_single.bind("intelligence"))
	faith_roll_button.pressed.connect(_roll_single.bind("faith"))
	agility_roll_button.pressed.connect(_roll_single.bind("agility"))
	_apply_attribute_colors()
	_update_button_states()

func _apply_attribute_colors() -> void:
	var entries := [
		{"key": "strength", "panel": strength_panel, "dice": strength_dice_label, "val": strength_value_label, "name_path": "MarginContainer/StrengthVBox/StrengthNameLabel"},
		{"key": "intelligence", "panel": intelligence_panel, "dice": intelligence_dice_label, "val": intelligence_value_label, "name_path": "MarginContainer/IntelligenceVBox/IntelligenceNameLabel"},
		{"key": "faith", "panel": faith_panel, "dice": faith_dice_label, "val": faith_value_label, "name_path": "MarginContainer/FaithVBox/FaithNameLabel"},
		{"key": "agility", "panel": agility_panel, "dice": agility_dice_label, "val": agility_value_label, "name_path": "MarginContainer/AgilityVBox/AgilityNameLabel"},
	]
	for e in entries:
		var key: String = e["key"]
		var col: Color = StatTheme.color_for(key)
		var panel: Control = e["panel"]
		if panel is PanelContainer:
			(panel as PanelContainer).add_theme_stylebox_override("panel", StatTheme.make_stat_card_style(key, StatTheme.RADIUS_DEFAULT))
		if panel != null:
			var name_lbl := panel.get_node_or_null(e["name_path"]) as Label
			if name_lbl != null:
				name_lbl.add_theme_stylebox_override("normal", StatTheme.make_stat_pill_style(key, StatTheme.RADIUS_SMALL))
				name_lbl.add_theme_color_override("font_color", col.lightened(0.32))
				name_lbl.add_theme_font_size_override("font_size", 18)
				var vbox := name_lbl.get_parent()
				if vbox != null and vbox.get_node_or_null("StatIcon") == null:
					var tex := StatTheme.icon_for(key)
					if tex != null:
						var icon_rect := TextureRect.new()
						icon_rect.name = "StatIcon"
						icon_rect.texture = tex
						icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
						icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
						icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
						icon_rect.custom_minimum_size = Vector2(40, 40)
						icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
						vbox.add_child(icon_rect)
						vbox.move_child(icon_rect, 0)
		var dice_lbl: Label = e["dice"]
		if dice_lbl != null:
			dice_lbl.add_theme_color_override("font_color", col.lightened(0.22))
			dice_lbl.add_theme_font_size_override("font_size", 18)
		var val_lbl: Label = e["val"]
		if val_lbl != null:
			val_lbl.add_theme_color_override("font_color", col.lightened(0.18))
			val_lbl.add_theme_font_size_override("font_size", 36)

func _current_class_roll_key() -> String:
	if selected_class == null:
		return ""
	return selected_class.resource_path if not selected_class.resource_path.is_empty() else selected_class.display_name

func _save_roll_session() -> void:
	var key := _current_class_roll_key()
	if not key.is_empty():
		GameState.pending_roll_by_class[key] = rolled_attributes.duplicate(true)
	GameState.pending_roll_reroll_available = has_general_reroll

func prepare_roll() -> void:
	selected_class = GameState.selected_class
	if selected_class == null:
		return
	var key := _current_class_roll_key()
	if GameState.pending_roll_by_class.has(key):
		rolled_attributes = (GameState.pending_roll_by_class[key] as Dictionary).duplicate(true)
	else:
		rolled_attributes = {"strength": null, "intelligence": null, "faith": null, "agility": null}
	is_rolling = false
	has_general_reroll = GameState.pending_roll_reroll_available
	selected_class_label.text = tr("Classe escolhida: %s") % tr(selected_class.display_name)
	strength_dice_label.text = tr("Dado: d%d") % selected_class.strength_dice
	intelligence_dice_label.text = tr("Dado: d%d") % selected_class.intelligence_dice
	faith_dice_label.text = tr("Dado: d%d") % selected_class.faith_dice
	agility_dice_label.text = tr("Dado: d%d") % selected_class.agility_dice
	_reset_attribute_visuals()
	_refresh_values()
	_update_button_states()

func _roll_single(attribute: String) -> void:
	if is_rolling or selected_class == null or rolled_attributes[attribute] != null:
		return
	is_rolling = true
	_update_button_states()
	await _roll_attribute(attribute)
	is_rolling = false
	_update_button_states()

func _roll_attribute(attribute: String) -> void:
	var sides: int = selected_class.get(attribute + "_dice")
	var result := randi_range(1, maxi(1, sides))
	AudioManager.play_single_dice()
	visual_dice.show()
	visual_dice.play_animation(result)
	await visual_dice.animation_finished
	visual_dice.hide()
	rolled_attributes[attribute] = result
	_save_roll_session()
	_refresh_values()
	_play_roll_juice(attribute, result, sides)

func _all_rolled() -> bool:
	return not rolled_attributes.values().has(null)

func _on_roll_all_button_pressed() -> void:
	if is_rolling or selected_class == null:
		return
	if _all_rolled():
		if not has_general_reroll:
			return
		has_general_reroll = false
		for attribute in rolled_attributes:
			rolled_attributes[attribute] = null
		_save_roll_session()
		_reset_attribute_visuals()
	is_rolling = true
	_refresh_values()
	_update_button_states()
	for attribute in rolled_attributes:
		if rolled_attributes[attribute] == null:
			await _roll_attribute(attribute)
	is_rolling = false
	_update_button_states()

func _refresh_values() -> void:
	strength_value_label.text = str(rolled_attributes.strength) if rolled_attributes.strength != null else "-"
	intelligence_value_label.text = str(rolled_attributes.intelligence) if rolled_attributes.intelligence != null else "-"
	faith_value_label.text = str(rolled_attributes.faith) if rolled_attributes.faith != null else "-"
	agility_value_label.text = str(rolled_attributes.agility) if rolled_attributes.agility != null else "-"

func _update_button_states() -> void:
	strength_roll_button.disabled = is_rolling or rolled_attributes.strength != null
	intelligence_roll_button.disabled = is_rolling or rolled_attributes.intelligence != null
	faith_roll_button.disabled = is_rolling or rolled_attributes.faith != null
	agility_roll_button.disabled = is_rolling or rolled_attributes.agility != null
	back_button.disabled = is_rolling
	confirm_button.disabled = is_rolling or not _all_rolled()
	roll_all_button.text = tr("Rerrolagem Geral (1)") if _all_rolled() else tr("Rolar Todos")
	roll_all_button.disabled = is_rolling or (_all_rolled() and not has_general_reroll)

func _on_confirm_button_pressed() -> void:
	if is_rolling or not _all_rolled():
		return
	AudioManager.play_ui_click()
	GameState.pending_roll_by_class.clear()
	GameState.pending_roll_reroll_available = true
	GameState.set_rolled_attributes(rolled_attributes)
	roll_confirmed.emit()

func _get_attribute_panel(attribute: String) -> Control:
	match attribute:
		"strength":
			return strength_panel
		"intelligence":
			return intelligence_panel
		"faith":
			return faith_panel
		"agility":
			return agility_panel
	return null

func _get_attribute_value_label(attribute: String) -> Label:
	match attribute:
		"strength":
			return strength_value_label
		"intelligence":
			return intelligence_value_label
		"faith":
			return faith_value_label
		"agility":
			return agility_value_label
	return null

func _reset_attribute_visuals() -> void:
	for attribute in ["strength", "intelligence", "faith", "agility"]:
		var panel: Control = _get_attribute_panel(attribute)
		var label: Label = _get_attribute_value_label(attribute)
		if panel != null:
			panel.modulate = Color.WHITE
			panel.scale = Vector2.ONE
			panel.rotation = 0.0
		if label != null:
			label.add_theme_color_override("font_color", StatTheme.color_for(attribute).lightened(0.18))
			label.remove_theme_color_override("font_outline_color")
			label.remove_theme_constant_override("outline_size")
			label.scale = Vector2.ONE

func _play_roll_juice(attribute: String, result: int, sides: int) -> void:
	var panel: Control = _get_attribute_panel(attribute)
	var label: Label = _get_attribute_value_label(attribute)
	if panel == null or label == null:
		return

	panel.pivot_offset = panel.size * 0.5
	label.pivot_offset = label.size * 0.5

	if sides > 1 and result == sides:
		# Sucesso Crítico (valor máximo do dado)
		AudioManager.play_sfx(AudioManager.ui_choose, false, 1.25)
		label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28, 1.0))
		label.add_theme_color_override("font_outline_color", Color(0.28, 0.16, 0.0, 1.0))
		label.add_theme_constant_override("outline_size", 4)

		var tween: Tween = create_tween()
		panel.modulate = Color(1.55, 1.38, 0.72, 1.0)
		tween.set_parallel(true)
		tween.tween_property(panel, "scale", Vector2(1.1, 1.1), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(label, "scale", Vector2(1.4, 1.4), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "modulate", Color(1.14, 1.06, 0.8, 1.0), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.chain().set_parallel(true)
		tween.tween_property(panel, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(label, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

		_spawn_roll_banner(panel, tr("SUCESSO MÁXIMO!"), Color(1.0, 0.88, 0.28, 1.0), Color(0.25, 0.14, 0.0, 1.0), false)
		_spawn_roll_particles(panel, true)
	elif result == 1:
		# Falha Crítica (1 no dado)
		AudioManager.play_sfx(AudioManager.ui_cancel_sfx, false, 0.72)
		label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3, 1.0))
		label.add_theme_color_override("font_outline_color", Color(0.22, 0.02, 0.02, 1.0))
		label.add_theme_constant_override("outline_size", 4)

		panel.modulate = Color(1.5, 0.45, 0.45, 1.0)
		var tween: Tween = create_tween()
		tween.tween_property(panel, "rotation", -0.055, 0.045)
		tween.tween_property(panel, "rotation", 0.055, 0.045)
		tween.tween_property(panel, "rotation", -0.04, 0.045)
		tween.tween_property(panel, "rotation", 0.04, 0.045)
		tween.tween_property(panel, "rotation", -0.02, 0.04)
		tween.tween_property(panel, "rotation", 0.0, 0.05)

		var color_tween: Tween = create_tween()
		color_tween.set_parallel(true)
		color_tween.tween_property(panel, "modulate", Color(1.06, 0.8, 0.8, 1.0), 0.45)
		label.scale = Vector2(1.3, 1.3)
		color_tween.tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		_spawn_roll_banner(panel, tr("FALHA CRÍTICA!"), Color(1.0, 0.32, 0.32, 1.0), Color(0.2, 0.02, 0.02, 1.0), true)
		_spawn_roll_particles(panel, false)
	else:
		# Rolagem normal: pop sutil no número
		label.scale = Vector2(1.25, 1.25)
		var tween: Tween = create_tween()
		tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _spawn_roll_banner(panel: Control, text: String, fill_color: Color, outline_color: Color, shake: bool) -> void:
	var banner := Label.new()
	banner.text = text
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 50
	banner.add_theme_font_size_override("font_size", 20)
	banner.add_theme_color_override("font_color", fill_color)
	banner.add_theme_color_override("font_outline_color", outline_color)
	banner.add_theme_constant_override("outline_size", 5)
	add_child(banner)

	var rect: Rect2 = panel.get_global_rect()
	var banner_size: Vector2 = banner.get_combined_minimum_size()
	var start_pos: Vector2 = Vector2(
		rect.position.x + (rect.size.x - banner_size.x) * 0.5,
		rect.position.y - 8.0
	)
	banner.global_position = start_pos
	banner.pivot_offset = banner_size * 0.5
	banner.scale = Vector2(0.45, 0.45)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(banner, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(banner, "global_position:y", start_pos.y - 34.0, 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if shake:
		var shake_tween: Tween = create_tween()
		shake_tween.tween_property(banner, "global_position:x", start_pos.x - 6.0, 0.04)
		shake_tween.tween_property(banner, "global_position:x", start_pos.x + 6.0, 0.04)
		shake_tween.tween_property(banner, "global_position:x", start_pos.x - 4.0, 0.04)
		shake_tween.tween_property(banner, "global_position:x", start_pos.x + 4.0, 0.04)
		shake_tween.tween_property(banner, "global_position:x", start_pos.x, 0.04)
	tween.chain().set_parallel(true)
	tween.tween_property(banner, "scale", Vector2.ONE, 0.15)
	tween.tween_property(banner, "modulate:a", 0.0, 0.45).set_delay(0.55)
	tween.finished.connect(banner.queue_free)

func _spawn_roll_particles(panel: Control, is_success: bool) -> void:
	var particles := CPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = 24 if is_success else 18
	particles.lifetime = 0.75 if is_success else 0.65
	particles.z_index = 45
	particles.direction = Vector2(0.0, -1.0)
	particles.spread = 180.0
	particles.initial_velocity_min = 90.0 if is_success else 55.0
	particles.initial_velocity_max = 210.0 if is_success else 130.0
	particles.gravity = Vector2(0.0, 160.0 if is_success else 360.0)
	particles.scale_amount_min = 4.0
	particles.scale_amount_max = 8.0 if is_success else 6.0
	if is_success:
		particles.color = Color(1.0, 0.88, 0.3, 1.0)
	else:
		particles.color = Color(0.95, 0.25, 0.25, 1.0)
	add_child(particles)
	var rect: Rect2 = panel.get_global_rect()
	particles.global_position = rect.position + rect.size * 0.5
	particles.emitting = true
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free())
