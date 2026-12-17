class_name ItemCard
extends PanelContainer

const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")

@onready var item_icon: TextureRect = $Row/ItemIcon
@onready var name_label: Label = $Row/Info/NameLabel
@onready var desc_label: RichTextLabel = $Row/Info/DescLabel
@onready var buy_button: Button = $Row/BuyButton

var current_item: ItemData
var shop_reference: CampController

func setup(item_data: ItemData, shop: CampController, show_new_badge: bool = false) -> void:
	current_item = item_data
	shop_reference = shop
	
	var rarity_col := current_item.get_rarity_color()
	if current_item.has_rarity_and_dice():
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.045 + rarity_col.r * 0.08, 0.055 + rarity_col.g * 0.08, 0.075 + rarity_col.b * 0.08, 0.92)
		card_sb.border_width_left = 2
		card_sb.border_width_top = 2
		card_sb.border_width_right = 2
		card_sb.border_width_bottom = 2
		card_sb.border_color = rarity_col.lerp(Color.WHITE, 0.15)
		card_sb.corner_radius_top_left = 8
		card_sb.corner_radius_top_right = 8
		card_sb.corner_radius_bottom_left = 8
		card_sb.corner_radius_bottom_right = 8
		card_sb.content_margin_left = 12
		card_sb.content_margin_top = 10
		card_sb.content_margin_right = 12
		card_sb.content_margin_bottom = 10
		add_theme_stylebox_override("panel", card_sb)
	name_label.text = current_item.get_display_title()
	name_label.add_theme_color_override("font_color", rarity_col.lightened(0.14))
	
	var info_box := name_label.get_parent()
	if info_box != null:
		var meta_row := info_box.get_node_or_null("MetaRow") as HBoxContainer
		if meta_row == null:
			meta_row = HBoxContainer.new()
			meta_row.name = "MetaRow"
			meta_row.add_theme_constant_override("separation", 6)
			info_box.add_child(meta_row)
			info_box.move_child(meta_row, name_label.get_index() + 1)
		for c in meta_row.get_children():
			c.queue_free()
		if show_new_badge:
			meta_row.add_child(KenneyUI.make_meta_badge(tr("NOVO"), Color(1.0, 0.82, 0.24, 1.0)))
		meta_row.add_child(KenneyUI.make_meta_badge(current_item.get_slot_label().to_upper(), KenneyUI.COL_TEXT_MUTED))
		if current_item.has_rarity_and_dice():
			meta_row.add_child(KenneyUI.make_meta_badge(current_item.get_rarity_label().to_upper(), rarity_col))
			meta_row.add_child(KenneyUI.make_meta_badge("d%d" % current_item.get_dice_sides(), Color(0.84, 0.89, 0.96, 1.0)))
	
	desc_label.bbcode_enabled = true
	desc_label.fit_content = true
	desc_label.scroll_active = false
	desc_label.text = StatTheme.colorize_bbcode(tr(current_item.description))
	
	if current_item.icon:
		item_icon.texture = current_item.icon
	buy_button.text = tr("%d Moedas") % current_item.cost
	KenneyUI.style_framed_button(buy_button, 18, true)
	if not buy_button.pressed.is_connected(_on_buy_pressed):
		buy_button.pressed.connect(_on_buy_pressed)

func mark_purchased() -> void:
	buy_button.disabled = true
	buy_button.text = tr("Comprado")
	modulate.a = 0.5

func _on_buy_pressed() -> void:
	var success = shop_reference.buy_item(current_item, self)
	if success:
		mark_purchased()
