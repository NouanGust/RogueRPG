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
	if description_label != null:
		description_label.hide()

	stats_label.hide()
	var vbox := stats_label.get_parent() as VBoxContainer
	if vbox != null:
		var stats_hbox := vbox.get_node_or_null("StatsHBox") as HBoxContainer
		if stats_hbox == null:
			stats_hbox = HBoxContainer.new()
			stats_hbox.name = "StatsHBox"
			stats_hbox.add_theme_constant_override("separation", 12)
			vbox.add_child(stats_hbox)
			vbox.move_child(stats_hbox, stats_label.get_index() + 1)

		var base_rtl := stats_hbox.get_node_or_null("BaseStatsLabel") as RichTextLabel
		if base_rtl == null:
			base_rtl = RichTextLabel.new()
			base_rtl.name = "BaseStatsLabel"
			base_rtl.bbcode_enabled = true
			base_rtl.fit_content = true
			base_rtl.scroll_active = false
			base_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			base_rtl.add_theme_font_size_override("normal_font_size", 16)
			stats_hbox.add_child(base_rtl)

		var dice_rtl := stats_hbox.get_node_or_null("DiceStatsLabel") as RichTextLabel
		if dice_rtl == null:
			dice_rtl = RichTextLabel.new()
			dice_rtl.name = "DiceStatsLabel"
			dice_rtl.bbcode_enabled = true
			dice_rtl.fit_content = true
			dice_rtl.scroll_active = false
			dice_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dice_rtl.add_theme_font_size_override("normal_font_size", 16)
			stats_hbox.add_child(dice_rtl)

		var base_raw := (
			tr("HP Base: %d\nAtaque Base: %d\nDefesa Base: %d")
			% [class_data.base_hp, class_data.base_attack, class_data.base_defense]
		)
		var dice_raw := (
			tr("Força d%d\nInteligência d%d\nFé d%d\nAgilidade d%d")
			% [class_data.strength_dice, class_data.intelligence_dice, class_data.faith_dice, class_data.agility_dice]
		)
		base_rtl.text = StatTheme.colorize_bbcode(base_raw)
		dice_rtl.text = StatTheme.colorize_bbcode(dice_raw)

	_populate_starting_kit(class_data)

func _populate_starting_kit(data: ClassData) -> void:
	var vbox := stats_label.get_parent() as VBoxContainer
	if vbox == null or data == null:
		return
	var kit_box := vbox.get_node_or_null("StartingKitBox") as VBoxContainer
	if kit_box == null:
		kit_box = VBoxContainer.new()
		kit_box.name = "StartingKitBox"
		kit_box.add_theme_constant_override("separation", 4)
		vbox.add_child(kit_box)
		vbox.move_child(kit_box, confirm_button.get_index())
	for child in kit_box.get_children():
		child.queue_free()

	var all_keys: Array[String] = []
	for k in data.starting_equipment_keys:
		all_keys.append(k)
	for k in data.starting_backpack_keys:
		all_keys.append(k)
	if all_keys.is_empty():
		kit_box.hide()
		return
	kit_box.show()

	var header := Label.new()
	header.text = tr("Kit Inicial:")
	header.add_theme_font_size_override("font_size", 14)
	header.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 0.95))
	kit_box.add_child(header)

	for key in all_keys:
		var item := ItemCatalog.parse_key(key)
		if item == null:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.tooltip_text = item.get_full_tooltip()
		kit_box.add_child(row)

		var icon_rect := TextureRect.new()
		icon_rect.texture = item.icon
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(22, 22)
		row.add_child(icon_rect)

		var lbl := Label.new()
		lbl.text = tr(item.item_name)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", item.get_rarity_color().lightened(0.16))
		row.add_child(lbl)

func _on_selected_button_pressed() -> void:
	AudioManager.play_ui_choose()
	class_chosen.emit(class_data)
	
func _on_selected_button_hovered() -> void:
	AudioManager.play_ui_hover()
