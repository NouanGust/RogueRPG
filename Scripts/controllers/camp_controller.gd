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

var stash_items: Array[ItemData] = []
var _slot_style: StyleBoxTexture
var _slot_hover_style: StyleBoxTexture
var _equipped_box: VBoxContainer
var _equipped_row: HBoxContainer

func _get_slot_style(hovered: bool = false) -> StyleBoxTexture:
	if _slot_style == null:
		_slot_style = StyleBoxTexture.new()
		_slot_style.texture = GUI_ATLAS
		_slot_style.region_rect = Rect2(0, 96, 32, 32)
		_slot_style.texture_margin_left = 4.0
		_slot_style.texture_margin_top = 4.0
		_slot_style.texture_margin_right = 4.0
		_slot_style.texture_margin_bottom = 4.0
		_slot_hover_style = _slot_style.duplicate()
		_slot_hover_style.modulate_color = Color(1.25, 1.25, 1.35, 1.0)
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
	for slot in GameState.EQUIPMENT_SLOTS:
		var slot_col := VBoxContainer.new()
		slot_col.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_col.add_theme_constant_override("separation", 2)

		var lbl := Label.new()
		lbl.text = slot_labels[slot]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.85, 0.82, 0.72, 1.0))
		slot_col.add_child(lbl)

		var item: ItemData = GameState.get_equipped_item(slot)
		if item != null:
			var btn := _create_item_button(item)
			btn.tooltip_text = tr("%s\n\n[Clique para desequipar e guardar no Baú]") % item.get_full_tooltip()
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
		btn.pressed.connect(_on_backpack_item_clicked.bind(item))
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
		btn.pressed.connect(_on_stash_item_clicked.bind(item))
		stash_grid.add_child(btn)
		


func _create_item_button(item: ItemData) -> Button:
	var btn = Button.new()
	btn.icon = item.icon
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	btn.custom_minimum_size = Vector2(64, 64)
	btn.add_theme_constant_override("icon_max_width", 36)
	btn.add_theme_stylebox_override("normal", _get_slot_style(false))
	btn.add_theme_stylebox_override("hover", _get_slot_style(true))
	btn.add_theme_stylebox_override("pressed", _get_slot_style(true))
	btn.tooltip_text = item.get_full_tooltip()
	if item.is_equipment():
		btn.modulate = item.get_rarity_color().lerp(Color.WHITE, 0.55)
	
	btn.pivot_offset = Vector2(32, 32)
	btn.pivot_offset = Vector2(32, 32)
	btn.scale = Vector2.ZERO
	
	var tween = create_tween()
	tween.tween_property(btn, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return btn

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
			card.setup(offer_item, self)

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
		AudioManager.play_ui_cancel()
		trigger_ui_error(coins_label)
		trigger_ui_error(card_node)
		return false

	if item.item_type == "backpack_upgrade":
		if not SaveManager.can_upgrade_backpack():
			$MarginContainer/VBoxContainer/Status.text = tr("Sua mochila já está na capacidade máxima.")
			AudioManager.play_ui_cancel()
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
		var previous_data_eq := SaveManager.profile_data.duplicate(true)
		SaveManager.profile_data.coins -= item.cost
		if GameState.has_equipped_slot_free(item.item_type):
			GameState.equip_item(item)
			$MarginContainer/VBoxContainer/Status.text = tr("Você comprou e equipou %s!") % tr(item.item_name)
		else:
			stash_items.append(item)
			$MarginContainer/VBoxContainer/Status.text = tr("Slot ocupado! %s foi guardado no Baú.") % tr(item.item_name)
		if not SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items):
			SaveManager.profile_data = previous_data_eq
			refresh_from_profile()
			return false
		_update_ui()
		_update_equipped_ui()
		_update_stash_ui()
		AudioManager.play_ui_choose()
		return true

	if not GameState.has_inventory_space():
		$MarginContainer/VBoxContainer/Status.text = tr("Mochila cheia. Guarde um item no baú para liberar espaço.")
		AudioManager.play_ui_cancel()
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
	
	AudioManager.play_ui_choose()
	return true


func _on_reroll_button_pressed() -> void:
	var reroll_cost = 10
	if SaveManager.spend_coins(reroll_cost):
		AudioManager.play_ui_click()
		_generate_shop()
		_update_ui()
	else:
		AudioManager.play_ui_cancel()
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
	AudioManager.play_ui_click()
	stash_items.append(removed)
	SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
	$MarginContainer/VBoxContainer/Status.text = tr("%s desequipado e guardado no Baú.") % tr(removed.item_name)
	_update_equipped_ui()
	_update_stash_ui()

func _on_backpack_item_clicked(item: ItemData) -> void:
	AudioManager.play_ui_click()
	if item.is_equipment():
		GameState.inventory.erase(item)
		var prev := GameState.equip_item(item)
		if prev != null:
			stash_items.append(prev)
		SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
		$MarginContainer/VBoxContainer/Status.text = tr("%s equipado no slot de %s.") % [tr(item.item_name), item.get_slot_label()]
		_update_equipped_ui()
		_update_backpack_ui()
		_update_stash_ui()
		return
	var previous_backpack := GameState.inventory.duplicate()
	var previous_stash := stash_items.duplicate()
	GameState.inventory.erase(item)
	stash_items.append(item)
	
	if not SaveManager.save_inventory(GameState.inventory, stash_items):
		GameState.inventory = previous_backpack
		stash_items = previous_stash
		SaveManager.profile_data.backpack_items = SaveManager._item_paths(previous_backpack)
		SaveManager.profile_data.stash_items = SaveManager._item_paths(previous_stash)
	
	_update_backpack_ui()
	_update_stash_ui()


func _on_stash_item_clicked(item: ItemData) -> void:
	if item.is_equipment():
		AudioManager.play_ui_click()
		stash_items.erase(item)
		var prev := GameState.equip_item(item)
		if prev != null:
			stash_items.append(prev)
		SaveManager.save_inventory(GameState.inventory, stash_items, GameState.equipped_items)
		$MarginContainer/VBoxContainer/Status.text = tr("%s equipado no slot de %s!") % [tr(item.item_name), item.get_slot_label()]
		_update_equipped_ui()
		_update_stash_ui()
		return
	if not GameState.has_inventory_space():
		$MarginContainer/VBoxContainer/Status.text = tr("Mochila cheia. Guarde um item no baú para liberar espaço.")
		AudioManager.play_ui_cancel()
		trigger_ui_error(backpack_grid)
		return
	
	AudioManager.play_ui_click()
	var previous_backpack := GameState.inventory.duplicate()
	var previous_stash := stash_items.duplicate()
	stash_items.erase(item)
	GameState.inventory.append(item)
	
	if not SaveManager.save_inventory(GameState.inventory, stash_items):
		GameState.inventory = previous_backpack
		stash_items = previous_stash
		SaveManager.profile_data.backpack_items = SaveManager._item_paths(previous_backpack)
		SaveManager.profile_data.stash_items = SaveManager._item_paths(previous_stash)
	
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
