class_name InventoryPanel
extends PanelContainer

const FONT_ITEM_NAME: FontFile = preload("res://Assets/Fonts/Amarante-Regular.ttf")
const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")

signal item_selected(item: ItemData)

@onready var title_label: Label = $Panel/MarginContainer/VBoxContainer/Label
@onready var item_grid: GridContainer = $Panel/MarginContainer/VBoxContainer/Scroll/SlotsGrids
@onready var close_button: Button = $Panel/MarginContainer/VBoxContainer/CloseBtn

func _ready() -> void:
	hide()
	var inner_panel := get_node_or_null("Panel") as Panel
	if inner_panel != null:
		inner_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	KenneyUI.apply_ornate_panel(self, KenneyUI.TEX_BORDER_024, KenneyUI.COL_BORDER_SUBTLE, KenneyUI.COL_BG_DEEP, 18, 18)
	if close_button:
		KenneyUI.style_framed_button(close_button, 19, false)
		close_button.pressed.connect(close_panel)

func open_panel() -> void:
	refresh_items()
	show()
	call_deferred("_focus_first_control")

func _focus_first_control() -> void:
	if not visible:
		return
	for child in item_grid.get_children():
		if child is Button and not child.disabled:
			child.grab_focus()
			return
	if close_button != null and close_button.is_visible_in_tree():
		close_button.grab_focus()

func close_panel() -> void:
	AudioManager.play_unpause()
	hide()

func refresh_items() -> void:
	if title_label:
		title_label.text = tr("MOCHILA (%d / %d)") % [GameState.inventory.size(), GameState.get_max_inventory_slots()]

	for child in item_grid.get_children():
		child.queue_free()

	if GameState.inventory.is_empty():
		var empty_label := Label.new()
		empty_label.text = tr("Mochila vazia.")
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_grid.add_child(empty_label)
		return

	for item in GameState.inventory:
		if item == null:
			continue
		var rarity_col := item.get_rarity_color()
		var btn := Button.new()
		btn.text = ""
		btn.custom_minimum_size = Vector2(0, 62)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.tooltip_text = item.get_full_tooltip(true)
		btn.pressed.connect(_on_item_button_pressed.bind(item))

		var normal_sb := _make_item_button_style(rarity_col, false)
		var hover_sb := _make_item_button_style(rarity_col, true)
		btn.add_theme_stylebox_override("normal", normal_sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", hover_sb)
		btn.add_theme_stylebox_override("focus", hover_sb)

		var margin := MarginContainer.new()
		margin.set_anchors_preset(Control.PRESET_FULL_RECT)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(margin)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		margin.add_child(row)

		var icon_rect := TextureRect.new()
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.texture = item.icon
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(40, 40)
		icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon_rect)

		var info := VBoxContainer.new()
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info.add_theme_constant_override("separation", 2)
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.text = tr(item.item_name)
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.add_theme_font_override("font", FONT_ITEM_NAME)
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", rarity_col.lightened(0.14))
		info.add_child(name_lbl)

		var meta_lbl := Label.new()
		meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var action_hint := tr("Equipar") if item.is_equipment() else tr("Usar")
		meta_lbl.text = "%s • d%d • %s" % [item.get_slot_label(), item.get_dice_sides(), action_hint]
		meta_lbl.add_theme_font_size_override("font_size", 13)
		meta_lbl.add_theme_color_override("font_color", Color(0.80, 0.84, 0.90, 0.92))
		info.add_child(meta_lbl)

		var rarity_pill := PanelContainer.new()
		rarity_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rarity_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pill_sb := StatTheme.make_rounded_style(
			Color(rarity_col.r * 0.26, rarity_col.g * 0.26, rarity_col.b * 0.26, 0.95),
			rarity_col,
			6,
			1,
			8.0,
			3.0
		)
		rarity_pill.add_theme_stylebox_override("panel", pill_sb)
		row.add_child(rarity_pill)

		var rarity_lbl := Label.new()
		rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rarity_lbl.text = item.get_rarity_label().to_upper()
		rarity_lbl.add_theme_font_size_override("font_size", 12)
		rarity_lbl.add_theme_color_override("font_color", rarity_col.lightened(0.28))
		rarity_pill.add_child(rarity_lbl)

		item_grid.add_child(btn)

func _make_item_button_style(rarity_col: Color, hovered: bool) -> StyleBox:
	return KenneyUI.make_item_slot_style(rarity_col, hovered)

func _on_item_button_pressed(item: ItemData) -> void:
	AudioManager.play_ui_click()
	item_selected.emit(item)
