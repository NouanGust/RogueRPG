class_name CampController
extends Control

@export var all_items: Array[ItemData] = []
@export var item_card_scene: PackedScene
@export var backpack_upgrade_item: ItemData = preload("res://Scripts/resources/Items/backpack_slot.tres")
@export_range(0.0, 1.0) var backpack_upgrade_shop_chance: float = 0.15

@onready var profile_name_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/ProfileNameLabel
@onready var coins_label: Label = $MarginContainer/VBoxContainer/HBoxContainer/CoinsLabel
@onready var start_button: Button = $MarginContainer/VBoxContainer/HBoxContainer3/StartButton
@onready var reroll_button: Button = $MarginContainer/VBoxContainer/HBoxContainer3/RerollShopButton
@onready var shop_grid: GridContainer = $MarginContainer/VBoxContainer/HBoxContainer2/Shop/VBoxContainer/Scroll/GridContainer
@onready var backpack_grid: GridContainer = $MarginContainer/VBoxContainer/HBoxContainer2/Bag/VBoxContainer/Scroll/GridContainer
@onready var stash_grid: GridContainer = $MarginContainer/VBoxContainer/HBoxContainer2/Stash/VBoxContainer/Scroll/GridContainer

const GUI_ATLAS: Texture2D = preload("res://Assets/UI/GUI_4x.png")
const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")
const ShiftTooltipButton = preload("res://Scripts/ui/shift_tooltip_button.gd")

var stash_items: Array[ItemData] = []
var _slot_style: StyleBox
var _slot_hover_style: StyleBox
var _equipped_box: VBoxContainer
var _equipped_row: HBoxContainer
var _action_overlay: Control = null

func _get_slot_style(hovered: bool = false) -> StyleBox:
	if _slot_style == null:
		_slot_style = KenneyUI.make_item_slot_style(KenneyUI.COL_BORDER_SUBTLE, false)
		_slot_hover_style = KenneyUI.make_item_slot_style(KenneyUI.COL_BORDER_BRIGHT, true)
	return _slot_hover_style if hovered else _slot_style
func _ready() -> void:
	_build_equipped_slots_section()
	refresh_from_profile()
	
	
	start_button.pressed.connect(_on_start_button_pressed)
	reroll_button.pressed.connect(_on_reroll_button_pressed)
	if LocalizationManager != null:
		LocalizationManager.language_changed.connect(func(_loc: String):
			refresh_from_profile()
			_generate_shop())
	
	_generate_shop()

func _build_equipped_slots_section() -> void:
	var bag_vbox := $MarginContainer/VBoxContainer/HBoxContainer2/Bag/VBoxContainer
	if bag_vbox == null or _equipped_box != null:
		return
	_equipped_box = VBoxContainer.new()
	_equipped_box.add_theme_constant_override("separation", 6)
	var eq_title := Label.new()
	eq_title.name = "EquipTitle"
	eq_title.text = "EQUIPADOS / TRAÇOS (0 / 3)"
	eq_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eq_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45, 1.0))
	_equipped_box.add_child(eq_title)

	_equipped_row = HBoxContainer.new()
	_equipped_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_equipped_row.add_theme_constant_override("separation", 10)
	_equipped_box.add_child(_equipped_row)

	bag_vbox.add_child(_equipped_box)
	bag_vbox.move_child(_equipped_box, 0)

func refresh_from_profile() -> void:
	stash_items = SaveManager.get_saved_stash()
	_update_ui()
	_update_equipped_ui()
	_update_backpack_ui()
	_update_stash_ui()

func _update_equipped_ui() -> void:
	if _equipped_box == null or _equipped_row == null:
		return
	var title_lbl := _equipped_box.get_node_or_null("EquipTitle") as Label
	if title_lbl:
		title_lbl.text = tr("EQUIPADOS / TRAÇOS (%d / 3)") % GameState.get_equipped_count()
	for child in _equipped_row.get_children():
		child.queue_free()

	var slot_labels := {"defense": tr("DEFESA"), "attack": tr("ATAQUE"), "special": tr("ESPECIAL")}
	var slot_colors := {"defense": StatTheme.COLOR_DEFENSE, "attack": StatTheme.COLOR_STRENGTH, "special": StatTheme.COLOR_FAITH}
	for slot in GameState.EQUIPMENT_SLOTS:
		var slot_col := VBoxContainer.new()
		slot_col.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_col.add_theme_constant_override("separation", 4)

		var lbl := Label.new()
		lbl.text = slot_labels[slot]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", slot_colors.get(slot, StatTheme.COLOR_NEUTRAL))
		slot_col.add_child(lbl)

		var item: ItemData = GameState.get_equipped_item(slot)
		if item != null:
			var btn := _create_item_button(item, tr("Clique para desequipar e guardar no Baú"))
			btn.pressed.connect(_on_equipped_slot_clicked.bind(slot))
			slot_col.add_child(btn)
		else:
			var empty_slot := Panel.new()
			empty_slot.custom_minimum_size = Vector2(64, 64)
			empty_slot.add_theme_stylebox_override("panel", _get_slot_style(false))
			empty_slot.modulate.a = 0.45
			empty_slot.tooltip_text = tr("Slot de %s vazio.\nClique em um item de %s no Baú ou Mochila para equipar.") % [slot_labels[slot], slot_labels[slot]]
			slot_col.add_child(empty_slot)

		_equipped_row.add_child(slot_col)

func _update_ui() -> void:
	profile_name_label.text = tr("Perfil: %s") % SaveManager.current_profile_name
	coins_label.text = tr("Moedas: %d") % SaveManager.get_coins()

func _update_backpack_ui() -> void:
	$MarginContainer/VBoxContainer/HBoxContainer2/Bag/VBoxContainer/Label.text = tr("MOCHILA (%d / %d)") % [GameState.inventory.size(), GameState.get_max_inventory_slots()]
	for child in backpack_grid.get_children():
		child.queue_free()
		
	for item in GameState.inventory:
		var btn = _create_item_button(item)
		_bind_item_slot_interactions(btn, item, "backpack")
		backpack_grid.add_child(btn)
		
	var max_size = SaveManager.get_backpack_limit()
	for i in range(max_size - GameState.inventory.size()):
		var empty_slot = Panel.new()
		empty_slot.custom_minimum_size = Vector2(64, 64)
		empty_slot.add_theme_stylebox_override("panel", _get_slot_style(false))
		empty_slot.modulate.a = 0.45
		backpack_grid.add_child(empty_slot)

func _update_stash_ui() -> void:
	$MarginContainer/VBoxContainer/HBoxContainer2/Stash/VBoxContainer/Label.text = tr("BAÚ (%d)") % stash_items.size()
	for child in stash_grid.get_children():
		child.queue_free()
	
	for item in stash_items:
		var btn = _create_item_button(item)
		_bind_item_slot_interactions(btn, item, "stash")
		stash_grid.add_child(btn)
		


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.keycode == KEY_SHIFT and not event.echo:
		_refresh_all_slot_tooltips(event.pressed)

func _refresh_all_slot_tooltips(shift_held: bool) -> void:
	for container in [backpack_grid, stash_grid, _equipped_row]:
		if container == null:
			continue
		_refresh_container_tooltips(container, shift_held)

func _refresh_container_tooltips(node: Node, shift_held: bool) -> void:
	for child in node.get_children():
		if child is Button and child.has_meta("_item_data"):
			var it := child.get_meta("_item_data") as ItemData
			var hint := str(child.get_meta("_action_hint", ""))
			if it != null:
				child.tooltip_text = _format_slot_tooltip(it, hint, shift_held)
		elif child.get_child_count() > 0:
			_refresh_container_tooltips(child, shift_held)

func _format_slot_tooltip(item: ItemData, action_hint: String, detailed: bool) -> String:
	var base := item.get_full_tooltip(detailed)
	if action_hint.is_empty():
		return base
	return "%s\n[%s]" % [base, action_hint]

func _create_item_button(item: ItemData, custom_hint: String = "") -> Button:
	var btn := ShiftTooltipButton.new()
	btn.icon = item.icon
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.custom_minimum_size = Vector2(64, 64)
	btn.add_theme_constant_override("icon_max_width", 36)
	var rarity_col := item.get_rarity_color() if item.has_rarity_and_dice() else KenneyUI.COL_BORDER_SUBTLE
	btn.add_theme_stylebox_override("normal", KenneyUI.make_item_slot_style(rarity_col, false))
	btn.add_theme_stylebox_override("hover", KenneyUI.make_item_slot_style(rarity_col, true))
	btn.add_theme_stylebox_override("pressed", KenneyUI.make_item_slot_style(rarity_col, true))
	var action_hint := custom_hint if not custom_hint.is_empty() else (tr("Esq: Equipar • Dir: Mover • Segurar: Opções") if item.is_equipment() else tr("Esq/Dir: Mover • Segurar: Opções"))
	btn.set_meta("_item_data", item)
	btn.set_meta("_action_hint", action_hint)
	btn.set_shift_tooltips(_format_slot_tooltip(item, action_hint, false), _format_slot_tooltip(item, action_hint, true))
	if item.has_rarity_and_dice():
		btn.modulate = rarity_col.lerp(Color.WHITE, 0.72)
	
	btn.pivot_offset = Vector2(32, 32)
	btn.scale = Vector2.ZERO
	
	var tween = create_tween()
	tween.tween_property(btn, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return btn

func _bind_item_slot_interactions(btn: Button, item: ItemData, source: String) -> void:
	btn.gui_input.connect(func(event: InputEvent):
		if not (event is InputEventMouseButton):
			return
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			btn.accept_event()
			_quick_transfer_item(item, source)
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var token := int(btn.get_meta("_hold_token", 0)) + 1
				btn.set_meta("_hold_token", token)
				btn.set_meta("_hold_fired", false)
				get_tree().create_timer(0.35).timeout.connect(func():
					if not is_instance_valid(btn) or int(btn.get_meta("_hold_token", 0)) != token:
						return
					if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
						btn.set_meta("_hold_fired", true)
						AudioManager.play_ui_click()
						_show_inventory_action_modal(item, source))
			else:
				btn.set_meta("_hold_token", int(btn.get_meta("_hold_token", 0)) + 1)
				if bool(btn.get_meta("_hold_fired", false)):
					btn.set_meta("_hold_fired", false)
					btn.accept_event()
					return
				btn.accept_event()
				_quick_left_click_item(item, source))

func _quick_transfer_item(item: ItemData, source: String) -> void:
	if source == "backpack":
		if move_backpack_to_stash(item):
			$MarginContainer/VBoxContainer/Status.text = tr("%s guardado no Baú!") % tr(item.item_name)
	else:
		if move_stash_to_backpack(item):
			$MarginContainer/VBoxContainer/Status.text = tr("%s guardado na Mochila!") % tr(item.item_name)
		else:
			$MarginContainer/VBoxContainer/Status.text = tr("Mochila cheia. Guarde um item no baú para liberar espaço.")
			AudioManager.play_ui_denied()
			trigger_ui_error(backpack_grid)

func _quick_left_click_item(item: ItemData, source: String) -> void:
	if item.is_equipment():
		_equip_item_from_camp(item, source)
	else:
		_quick_transfer_item(item, source)

func _equip_item_from_camp(item: ItemData, source: String) -> void:
	AudioManager.play_equip()
	if source == "backpack":
		GameState.inventory.erase(item)
	else:
		stash_items.erase(item)
	var prev := GameState.equip_item(item)
	if prev != null:
		if source == "backpack" and GameState.has_inventory_space():
			GameState.inventory.append(prev)
		else:
			stash_items.append(prev)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	$MarginContainer/VBoxContainer/Status.text = tr("%s equipado no slot de %s!") % [tr(item.item_name), item.get_slot_label()]
	_update_equipped_ui()
	_update_backpack_ui()
	_update_stash_ui()

func _generate_shop() -> void: 
	for child in shop_grid.get_children():
		child.queue_free()
	if all_items.is_empty():
		push_warning("CampController: Lista de itens vazia")
		return

	var upgrade_slot := -1
	if backpack_upgrade_item != null and SaveManager.can_upgrade_backpack() and randf() <= backpack_upgrade_shop_chance:
		upgrade_slot = randi_range(0, 2)

	for i in range(3):
		var offer_item: ItemData = backpack_upgrade_item if i == upgrade_slot else _roll_item_rng()
		if offer_item and item_card_scene:
			var card = item_card_scene.instantiate() as ItemCard
			shop_grid.add_child(card)
			card.setup(offer_item, self, true)

func _roll_item_rng() -> ItemData:
	var catalog_item := ItemCatalog.roll_shop_item()
	if catalog_item != null:
		return catalog_item
	var pool: Array[ItemData] = []
	
	for item in all_items:
		if item.item_type not in ["potion", "elixir"]:
			continue
		pool.append(item)
	
	if pool.is_empty():
		return null
	
	return pool.pick_random()

func buy_item(item: ItemData, card_node: Control) -> bool:
	if SaveManager.get_coins() < item.cost:
		$MarginContainer/VBoxContainer/Status.text = tr("Moedas insuficientes para esta compra.")
		AudioManager.play_ui_denied()
		trigger_ui_error(coins_label)
		trigger_ui_error(card_node)
		return false

	if item.item_type == "backpack_upgrade":
		if not SaveManager.can_upgrade_backpack():
			$MarginContainer/VBoxContainer/Status.text = tr("Sua mochila já está na capacidade máxima.")
			AudioManager.play_ui_denied()
			trigger_ui_error(card_node)
			return false
		var previous_data := SaveManager.profile_data.duplicate(true)
		SaveManager.profile_data.coins -= item.cost
		if not SaveManager.upgrade_backpack(maxi(1, item.effect_value)):
			SaveManager.profile_data = previous_data
			return false
		$MarginContainer/VBoxContainer/Status.text = tr("Capacidade da mochila aumentada para %d espaços.") % SaveManager.get_backpack_limit()
		_update_ui()
		_update_backpack_ui()
		AudioManager.play_ui_choose()
		return true

	if item.is_equipment():
		_show_shop_equipment_modal(item, card_node)
		return false

	if not GameState.has_inventory_space():
		$MarginContainer/VBoxContainer/Status.text = tr("Mochila cheia. Guarde um item no baú para liberar espaço.")
		AudioManager.play_ui_denied()
		trigger_ui_error(coins_label)
		trigger_ui_error(card_node)
		return false
	
	var previous_data := SaveManager.profile_data.duplicate(true)
	SaveManager.profile_data.coins -= item.cost
	GameState.inventory.append(item)
	if not SaveManager.save_inventory(GameState.inventory, stash_items):
		GameState.inventory.pop_back()
		SaveManager.profile_data = previous_data
		return false
	
	var tween = create_tween()
	var original_pos = card_node.position
	
	tween.tween_property(card_node, "position:y", original_pos.y - 15, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_node, "scale", Vector2(1.05, 1.05), 0.1)
	
	tween.tween_property(card_node, "position:y", original_pos.y, 0.15).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(card_node, "scale", Vector2.ONE, 0.15)
	
	
	_update_ui()
	_update_backpack_ui()
	
	AudioManager.play_buy_sell()
	return true


func _on_reroll_button_pressed() -> void:
	var reroll_cost = 10
	if SaveManager.spend_coins(reroll_cost):
		AudioManager.play_buy_sell()
		_generate_shop()
		_update_ui()
	else:
		AudioManager.play_ui_denied()
		trigger_ui_error(coins_label)
		trigger_ui_error(reroll_button)

func _on_start_button_pressed() -> void:
	if get_parent() == get_tree().root:
		GameState.returning_from_battle = SaveManager.current_profile_name != ""
		SceneTransition.change_scene("res://Scenes/3D/lobby_3d.tscn")

func _on_equipped_slot_clicked(slot: String) -> void:
	var removed := GameState.unequip_slot(slot)
	if removed == null:
		return
	AudioManager.play_unequip()
	stash_items.append(removed)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	$MarginContainer/VBoxContainer/Status.text = tr("%s desequipado e guardado no Baú.") % tr(removed.item_name)
	_update_equipped_ui()
	_update_stash_ui()

func _on_backpack_item_clicked(item: ItemData) -> void:
	_show_inventory_action_modal(item, "backpack")


func _on_stash_item_clicked(item: ItemData) -> void:
	_show_inventory_action_modal(item, "stash")

func _get_sell_price(item: ItemData) -> int:
	return maxi(1, int(item.cost / 2))

func _close_action_modal() -> void:
	if is_instance_valid(_action_overlay):
		_action_overlay.queue_free()
	_action_overlay = null

func _create_action_modal_shell(item: ItemData, subtitle_text: String) -> VBoxContainer:
	_close_action_modal()
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.05, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_action_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	var inner_pad := KenneyUI.apply_ornate_panel(panel, KenneyUI.TEX_BORDER_024, item.get_rarity_color(), KenneyUI.COL_BG_DEEP, 28, 24)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	inner_pad.add_child(vbox)

	var title := Label.new()
	title.text = item.get_display_title()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", KenneyUI.FONT_TITLE)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", item.get_rarity_color().lightened(0.15))
	vbox.add_child(title)

	var meta := Label.new()
	meta.text = subtitle_text
	meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta.add_theme_font_size_override("font_size", 15)
	meta.add_theme_color_override("font_color", KenneyUI.COL_TEXT_MUTED)
	vbox.add_child(meta)

	return vbox

func _add_modal_button(vbox: VBoxContainer, label_text: String, cb: Callable, primary: bool = false, disabled: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 44)
	btn.disabled = disabled
	KenneyUI.style_framed_button(btn, 18, primary)
	if primary and not disabled:
		btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.55, 1.0))
	btn.pressed.connect(func():
		_close_action_modal()
		cb.call())
	vbox.add_child(btn)
	return btn

func _show_shop_equipment_modal(item: ItemData, card_node: Control) -> void:
	var sub := "%s • %s • d%d\n%s" % [item.get_slot_label(), item.get_rarity_label(), item.get_dice_sides(), tr(item.description)]
	var vbox := _create_action_modal_shell(item, sub)
	_add_modal_button(vbox, tr("Equipar agora (%s)") % item.get_slot_label(), func():
		_complete_equipment_purchase(item, card_node, "equip"), true)
	var bag_full := not GameState.has_inventory_space()
	_add_modal_button(vbox, tr("Levar na Mochila") if not bag_full else tr("Levar na Mochila (Cheia)"), func():
		_complete_equipment_purchase(item, card_node, "backpack"), false, bag_full)
	_add_modal_button(vbox, tr("Guardar no Baú"), func():
		_complete_equipment_purchase(item, card_node, "stash"))
	_add_modal_button(vbox, tr("Cancelar"), func():
		AudioManager.play_ui_cancel())

func _complete_equipment_purchase(item: ItemData, card_node: Control, destination: String) -> void:
	if SaveManager.get_coins() < item.cost:
		$MarginContainer/VBoxContainer/Status.text = tr("Moedas insuficientes para esta compra.")
		AudioManager.play_ui_denied()
		return
	var previous_data_eq := SaveManager.profile_data.duplicate(true)
	SaveManager.profile_data.coins -= item.cost
	match destination:
		"equip":
			var prev := GameState.equip_item(item)
			if prev != null:
				if GameState.has_inventory_space():
					GameState.inventory.append(prev)
					$MarginContainer/VBoxContainer/Status.text = tr("Equipou %s! %s foi para a Mochila.") % [tr(item.item_name), tr(prev.item_name)]
				else:
					stash_items.append(prev)
					$MarginContainer/VBoxContainer/Status.text = tr("Equipou %s! %s foi guardado no Baú.") % [tr(item.item_name), tr(prev.item_name)]
			else:
				$MarginContainer/VBoxContainer/Status.text = tr("Você comprou e equipou %s!") % tr(item.item_name)
		"backpack":
			if not GameState.has_inventory_space():
				SaveManager.profile_data = previous_data_eq
				AudioManager.play_ui_denied()
				return
			GameState.inventory.append(item)
			$MarginContainer/VBoxContainer/Status.text = tr("%s guardado na Mochila!") % tr(item.item_name)
		_:
			stash_items.append(item)
			$MarginContainer/VBoxContainer/Status.text = tr("%s guardado no Baú!") % tr(item.item_name)

	if not SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items):
		SaveManager.profile_data = previous_data_eq
		refresh_from_profile()
		return
	if is_instance_valid(card_node) and card_node.has_method("mark_purchased"):
		card_node.mark_purchased()
	_update_ui()
	_update_equipped_ui()
	_update_backpack_ui()
	_update_stash_ui()
	AudioManager.play_buy_sell()

func _show_inventory_action_modal(item: ItemData, source: String) -> void:
	var sell_price := _get_sell_price(item)
	var calc := item.get_calculation_details()
	var sub := "%s - %s\n%s" % [item.get_slot_label(), item.get_rarity_label(), tr(item.description)]
	if item.has_rarity_and_dice():
		sub = "%s - %s • d%d\n%s" % [item.get_slot_label(), item.get_rarity_label(), item.get_dice_sides(), tr(item.description)]
	if not calc.is_empty():
		sub += "\n\n" + calc
	var vbox := _create_action_modal_shell(item, sub)

	if item.is_equipment():
		_add_modal_button(vbox, tr("Equipar (%s)") % item.get_slot_label(), func():
			AudioManager.play_equip()
			if source == "backpack":
				GameState.inventory.erase(item)
			else:
				stash_items.erase(item)
			var prev := GameState.equip_item(item)
			if prev != null:
				if source == "backpack" and GameState.has_inventory_space():
					GameState.inventory.append(prev)
				else:
					stash_items.append(prev)
			SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
			$MarginContainer/VBoxContainer/Status.text = tr("%s equipado no slot de %s!") % [tr(item.item_name), item.get_slot_label()]
			_update_equipped_ui()
			_update_backpack_ui()
			_update_stash_ui(), true)

	if source == "backpack":
		_add_modal_button(vbox, tr("Guardar no Baú"), func():
			move_backpack_to_stash(item))
	else:
		var bag_full := not GameState.has_inventory_space()
		_add_modal_button(vbox, tr("Levar na Mochila") if not bag_full else tr("Levar na Mochila (Cheia)"), func():
			move_stash_to_backpack(item), false, bag_full)

	_add_modal_button(vbox, tr("Vender (+%d moedas)") % sell_price, func():
		_sell_item(item, source))

	_add_modal_button(vbox, tr("Cancelar"), func():
		AudioManager.play_ui_cancel())

func move_backpack_to_stash(item: ItemData) -> bool:
	if item == null or item not in GameState.inventory:
		return false
	AudioManager.play_ui_click()
	GameState.inventory.erase(item)
	stash_items.append(item)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	_update_backpack_ui()
	_update_stash_ui()
	return true

func move_stash_to_backpack(item: ItemData) -> bool:
	if item == null or item not in stash_items or not GameState.has_inventory_space():
		return false
	AudioManager.play_ui_click()
	stash_items.erase(item)
	GameState.inventory.append(item)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	_update_backpack_ui()
	_update_stash_ui()
	return true

func _sell_item(item: ItemData, source: String) -> void:
	var sell_price := _get_sell_price(item)
	if source == "backpack":
		GameState.inventory.erase(item)
	else:
		stash_items.erase(item)
	SaveManager.add_coins(sell_price)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	AudioManager.play_buy_sell()
	$MarginContainer/VBoxContainer/Status.text = tr("Vendeu %s por +%d moedas.") % [tr(item.item_name), sell_price]
	_update_ui()
	_update_backpack_ui()
	_update_stash_ui()

func trigger_ui_error(control: Control) -> void:
	if not is_instance_valid(control): return
	
	var tween = create_tween()
	var original_x = control.position.x
	var original_color = control.modulate
	
	control.modulate = Color.RED
	tween.tween_property(control, "position:x", original_x - 6, 0.04)
	tween.tween_property(control, "position:x", original_x + 6, 0.04)
	tween.tween_property(control, "position:x", original_x - 4, 0.04)
	tween.tween_property(control, "position:x", original_x + 4, 0.04)
	tween.tween_property(control, "position:x", original_x, 0.04)
	
	tween.parallel().tween_property(control, "modulate", original_color, 0.25)
