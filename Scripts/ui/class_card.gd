class_name ClassCard
extends PanelContainer

signal class_chosen(class_data: ClassData)

const STYLE_CHOSE: StyleBox = preload("res://Assets/Themes/chose_button.tres")
const STYLE_CHOSE_HOVER: StyleBox = preload("res://Assets/Themes/chose_button_hover.tres")
const STYLE_CONFIRM: StyleBox = preload("res://Assets/Themes/confirm_button.tres")
const STYLE_CONFIRM_HOVER: StyleBox = preload("res://Assets/Themes/confirm_button_hover.tres")
const SHINE_SHADER: Shader = preload("res://Assets/Shadders/sweep_shine.gdshader")

@export var class_data: ClassData

@onready var name_label: Label = $MarginContainer/VBoxContainer/NameLabel
@onready var portrait_rect: TextureRect = $MarginContainer/VBoxContainer/PortraitRect
@onready var description_label: Label = $MarginContainer/VBoxContainer/DescriptionLabel
@onready var stats_label: RichTextLabel = $MarginContainer/VBoxContainer/StatsLabel
@onready var confirm_button: Button = $MarginContainer/VBoxContainer/ConfirmButton

var _shine_material: ShaderMaterial
var _is_selected: bool = false


func _ready() -> void:
	_shine_material = ShaderMaterial.new()
	_shine_material.shader = SHINE_SHADER
	_shine_material.set_shader_parameter("shine_color", Color(0.35, 0.3, 0.16, 1.0))
	_shine_material.set_shader_parameter("shine_speed", 0.55)
	_shine_material.set_shader_parameter("shine_width", 0.14)
	_shine_material.set_shader_parameter("shine_angle", 38.0)

	confirm_button.pressed.connect(_on_selected_button_pressed)
	confirm_button.mouse_entered.connect(_on_selected_button_hovered)
	if class_data != null:
		setup(class_data)


func set_selected(selected: bool, has_any_selection: bool = true) -> void:
	_is_selected = selected
	pivot_offset = size * 0.5
	z_index = 2 if selected else 0
	var tween: Tween = create_tween()
	tween.set_parallel(true)

	if selected:
		material = _shine_material
		portrait_rect.material = _shine_material
		confirm_button.text = tr("SELECIONADA")
		confirm_button.add_theme_stylebox_override("normal", STYLE_CONFIRM)
		confirm_button.add_theme_stylebox_override("hover", STYLE_CONFIRM_HOVER)
		confirm_button.add_theme_stylebox_override("pressed", STYLE_CONFIRM_HOVER)
		tween.tween_property(self, "modulate", Color.WHITE, 0.14)
		tween.tween_property(self, "scale", Vector2(1.06, 1.06), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		material = null
		portrait_rect.material = null
		confirm_button.text = tr("ESCOLHER")
		confirm_button.add_theme_stylebox_override("normal", STYLE_CHOSE)
		confirm_button.add_theme_stylebox_override("hover", STYLE_CHOSE_HOVER)
		confirm_button.add_theme_stylebox_override("pressed", STYLE_CHOSE_HOVER)
		var target_modulate: Color = Color(0.76, 0.76, 0.8, 1.0) if has_any_selection else Color.WHITE
		tween.tween_property(self, "modulate", target_modulate, 0.14)
		tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func setup(data: ClassData) -> void:
	class_data = data
	name_label.text = tr(class_data.display_name)
	var first_frame = class_data.sprite.get_frame_texture("Idle", 0)
	portrait_rect.texture = first_frame
	stats_label.text = (
		tr("HP Base: %d\nAtaque Base: %d\nDefesa Base: %d\n\nForça d%d\nInteligência d%d\nFé d%d\nAgilidade d%d")
		% [
			class_data.base_hp,
			class_data.base_attack,
			class_data.base_defense,
			class_data.strength_dice,
			class_data.intelligence_dice,
			class_data.faith_dice,
			class_data.agility_dice
		]
	)

func _on_selected_button_pressed() -> void:
	AudioManager.play_ui_choose()
	class_chosen.emit(class_data)
	
func _on_selected_button_hovered() -> void:
	AudioManager.play_ui_hover()
