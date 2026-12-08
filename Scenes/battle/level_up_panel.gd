extends Control

const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")
const ARROW_ICON: Texture2D = preload("res://Assets/UI/Right-Arrow.png")

signal confirmed

@onready var card: PanelContainer = $Card
@onready var content: VBoxContainer = $Card/Content
@onready var eyebrow_label: Label = $Card/Content/Eyebrow
@onready var title_label: Label = $Card/Content/Title
@onready var subtitle_label: Label = $Card/Content/Subtitle
@onready var stats_box: HBoxContainer = $Card/Content/Stats
@onready var detail_label: Label = $Card/Content/Detail
@onready var continue_button: Button = $Card/Content/Continue

func _ready() -> void:
	hide()
	continue_button.pressed.connect(_confirm)
	if subtitle_label != null:
		subtitle_label.hide()
	_apply_stat_theme()

func _apply_stat_theme() -> void:
	card.offset_top = -236.0
	card.offset_bottom = 236.0
	KenneyUI.apply_ornate_panel(card, KenneyUI.TEX_BORDER_024, KenneyUI.COL_BORDER_SUBTLE, KenneyUI.COL_BG_DEEP, 34, 28)
	if eyebrow_label != null:
		eyebrow_label.add_theme_color_override("font_color", KenneyUI.COL_SAGE_GREEN)
	if title_label != null:
		title_label.add_theme_color_override("font_color", KenneyUI.COL_TEXT_WHITE)
	KenneyUI.style_cta_button(continue_button, 22)

	var keys := ["strength", "intelligence", "faith", "agility"]
	var nodes := ["Strength", "Intelligence", "Faith", "Agility"]
	for index in range(4):
		var stat_key: String = keys[index]
		var stat_col: Color = StatTheme.color_for(stat_key)
		var panel := stats_box.get_node_or_null(nodes[index]) as PanelContainer
		if panel != null:
			KenneyUI.apply_ornate_panel(
				panel,
				KenneyUI.TEX_BORDER_007,
				Color(stat_col.r, stat_col.g, stat_col.b, 0.72),
				Color(0.07, 0.095, 0.13, 0.90),
				14,
				14
			)
		var vbox := panel.find_child("VBox", true, false) if panel != null else null
		var name_lbl := vbox.get_node_or_null("Name") as Label if vbox != null else null
		if name_lbl != null:
			name_lbl.label_settings = null
			name_lbl.add_theme_stylebox_override("normal", StatTheme.make_stat_pill_style(stat_key, 4))
			name_lbl.add_theme_color_override("font_color", stat_col.lightened(0.32))
			name_lbl.add_theme_font_size_override("font_size", 15)
			if vbox.get_node_or_null("StatIcon") == null:
				var tex := StatTheme.icon_for(stat_key)
				if tex != null:
					var icon_rect := TextureRect.new()
					icon_rect.name = "StatIcon"
					icon_rect.texture = tex
					icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
					icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
					icon_rect.custom_minimum_size = Vector2(36, 36)
					icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					vbox.add_child(icon_rect)
					vbox.move_child(icon_rect, 0)
		var bonus_lbl := vbox.get_node_or_null("Bonus") as Label if vbox != null else null
		if bonus_lbl != null:
			bonus_lbl.add_theme_color_override("font_color", stat_col.lightened(0.18))
			bonus_lbl.add_theme_font_size_override("font_size", 40)
		var value_lbl := vbox.get_node_or_null("Value") as Label if vbox != null else null
		if value_lbl != null:
			value_lbl.hide()
			if vbox.get_node_or_null("ValueRow") == null:
				var vrow := HBoxContainer.new()
				vrow.name = "ValueRow"
				vrow.alignment = BoxContainer.ALIGNMENT_CENTER
				vrow.add_theme_constant_override("separation", 6)
				var old_lbl := Label.new()
				old_lbl.name = "OldVal"
				old_lbl.add_theme_font_size_override("font_size", 20)
				old_lbl.add_theme_color_override("font_color", KenneyUI.COL_TEXT_MUTED)
				vrow.add_child(old_lbl)
				var arrow_rect := TextureRect.new()
				arrow_rect.name = "ArrowIcon"
				arrow_rect.texture = ARROW_ICON
				arrow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				arrow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				arrow_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				arrow_rect.custom_minimum_size = Vector2(18, 18)
				arrow_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				vrow.add_child(arrow_rect)
				var new_lbl := Label.new()
				new_lbl.name = "NewVal"
				new_lbl.add_theme_font_size_override("font_size", 21)
				new_lbl.add_theme_color_override("font_color", KenneyUI.COL_TEXT_WHITE)
				vrow.add_child(new_lbl)
				vbox.add_child(vrow)

func _confirm() -> void:
	if not visible or continue_button.disabled:
		return
	continue_button.disabled = true
	AudioManager.play_ui_choose()
	confirmed.emit()

func present(growth: Dictionary) -> void:
	title_label.text = tr("Nível %d alcançado") % growth.level
	if subtitle_label != null:
		subtitle_label.hide()
	var keys := ["strength", "intelligence", "faith", "agility"]
	var nodes := ["Strength", "Intelligence", "Faith", "Agility"]
	var anim_items: Array[Dictionary] = []
	for index in range(4):
		var panel := stats_box.get_node(nodes[index])
		var stat_card := panel.find_child("VBox", true, false)
		var bonus: int = growth.bonuses[index]
		var total: int = growth.attributes[keys[index]]
		var old_val: int = total - bonus
		var bonus_lbl := stat_card.get_node("Bonus") as Label
		var value_row := stat_card.get_node("ValueRow") as HBoxContainer
		var old_lbl := value_row.get_node("OldVal") as Label
		var new_lbl := value_row.get_node("NewVal") as Label
		bonus_lbl.text = "+0"
		old_lbl.text = "%d" % old_val
		new_lbl.text = "%d" % old_val
		bonus_lbl.modulate.a = 0.0
		value_row.modulate.a = 0.0
		anim_items.append({
			"bonus_lbl": bonus_lbl,
			"value_row": value_row,
			"new_lbl": new_lbl,
			"old_val": old_val,
			"bonus": bonus,
			"total": total,
		})
	detail_label.text = tr("Vida máxima +%d - Seu poder foi atualizado") % growth.bonuses[0]
	continue_button.disabled = true
	card.modulate.a = 0.0
	show()

	var tween := create_tween()
	tween.tween_property(card, "modulate:a", 1.0, 0.24)
	await tween.finished

	var num_tween := create_tween().set_parallel(true)
	for i in range(anim_items.size()):
		var item: Dictionary = anim_items[i]
		var b_lbl: Label = item["bonus_lbl"]
		var v_row: HBoxContainer = item["value_row"]
		var n_lbl: Label = item["new_lbl"]
		var old_v: int = item["old_val"]
		var b_val: int = item["bonus"]
		var tot_v: int = item["total"]
		var delay := i * 0.07

		b_lbl.pivot_offset = b_lbl.size * 0.5
		b_lbl.scale = Vector2(0.7, 0.7)
		num_tween.tween_property(b_lbl, "modulate:a", 1.0, 0.20).set_delay(delay)
		num_tween.tween_property(b_lbl, "scale", Vector2.ONE, 0.26).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		num_tween.tween_method(
			func(val: float):
				b_lbl.text = "+%d" % int(round(val)),
			0.0,
			float(b_val),
			0.28
		).set_delay(delay)

		num_tween.tween_property(v_row, "modulate:a", 1.0, 0.20).set_delay(delay + 0.06)
		num_tween.tween_method(
			func(val: float):
				n_lbl.text = "%d" % int(round(val)),
			float(old_v),
			float(tot_v),
			0.30
		).set_delay(delay + 0.06)
	await num_tween.finished

	continue_button.disabled = false
	continue_button.grab_focus()
	await confirmed
	tween = create_tween()
	tween.tween_property(card, "modulate:a", 0.0, 0.18)
	await tween.finished
	hide()
