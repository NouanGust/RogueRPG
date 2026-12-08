class_name ClassCard
extends PanelContainer

const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")

signal class_chosen(class_data: ClassData)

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
	_shine_material.set_shader_parameter("shine_color", Color(0.28, 0.28, 0.24, 0.55))
	_shine_material.set_shader_parameter("shine_speed", 0.45)
	_shine_material.set_shader_parameter("shine_width", 0.12)
	_shine_material.set_shader_parameter("shine_angle", 38.0)

	confirm_button.pressed.connect(_on_selected_button_pressed)
	confirm_button.mouse_entered.connect(_on_selected_button_hovered)
	_apply_card_frame(false)
	KenneyUI.style_framed_button(confirm_button, 19, false)
	if class_data != null:
		setup(class_data)


func _apply_card_frame(selected: bool) -> void:
	var accent := StatTheme.color_for(class_data.main_attribute) if class_data != null else KenneyUI.COL_BORDER_BRIGHT
	var border_tex := KenneyUI.TEX_BORDER_011 if selected else KenneyUI.TEX_BORDER_007
	var border_col := accent.lerp(Color.WHITE, 0.35) if selected else KenneyUI.COL_BORDER_SUBTLE
	var bg_col := Color(0.08, 0.105, 0.145, 0.96) if selected else Color(0.04, 0.055, 0.075, 0.90)
	KenneyUI.apply_ornate_panel(self, border_tex, border_col, bg_col, 14, 14)


func set_selected(selected: bool, has_any_selection: bool = true) -> void:
	_is_selected = selected
	pivot_offset = size * 0.5
	z_index = 2 if selected else 0
	material = null
	_apply_card_frame(selected)
	var tween: Tween = create_tween()
	tween.set_parallel(true)

	if selected:
		portrait_rect.material = _shine_material
		confirm_button.text = tr("SELECIONADA")
		KenneyUI.style_cta_button(confirm_button, 19)
		tween.tween_property(self, "modulate", Color.WHITE, 0.14)
		tween.tween_property(self, "scale", Vector2(1.03, 1.03), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		portrait_rect.material = null
		confirm_button.text = tr("ESCOLHER")
		KenneyUI.style_framed_button(confirm_button, 19, false)
		var target_modulate: Color = Color(0.80, 0.82, 0.86, 1.0) if has_any_selection else Color.WHITE
		tween.tween_property(self, "modulate", target_modulate, 0.14)
		tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _crop_to_visible(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	var used := img.get_used_rect()
	if not used.has_area():
		return tex
	return ImageTexture.create_from_image(img.get_region(used))


func setup(data: ClassData) -> void:
	class_data = data
	name_label.text = tr(class_data.display_name)
	var main_col := StatTheme.color_for(class_data.main_attribute)
	name_label.add_theme_color_override("font_color", main_col.lightened(0.18))
	var first_frame = class_data.sprite.get_frame_texture("Idle", 0)
	portrait_rect.texture = _crop_to_visible(first_frame)
	portrait_rect.custom_minimum_size = Vector2(120, 110)
	portrait_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stats_label.bbcode_enabled = true
	stats_label.fit_content = true
	stats_label.scroll_active = false
	var raw_stats := (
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
	stats_label.text = StatTheme.colorize_bbcode(raw_stats)

func _on_selected_button_pressed() -> void:
	AudioManager.play_ui_choose()
	class_chosen.emit(class_data)
	
func _on_selected_button_hovered() -> void:
	AudioManager.play_ui_hover()
