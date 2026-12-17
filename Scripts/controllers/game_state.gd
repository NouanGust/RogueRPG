class_name GameStateClass
extends Node

const Progression = preload("res://Scripts/resources/progression_rules.gd")

signal run_started
signal run_reset
signal class_selected(class_data: ClassData)
signal attributes_rolled(attributes: Dictionary)
signal level_changed(new_level: int)
signal xp_changed(current_xp: int)
signal enemy_selected(enemy_data: EnemyData)
signal run_finished(victory: bool)
signal visual_settings_changed(settings: Dictionary)

const VISUAL_SETTINGS_PATH := "user://visual_settings.cfg"
const DEFAULT_VISUAL_SETTINGS := {
	"gamma": 1.18,
	"contrast": 1.12,
	"saturation": 1.16,
	"brightness": 1.0,
	"vignette_strength": 0.28,
	"tree_sway": 1.0,
	"post_process": 1.0,
}

var visual_settings: Dictionary = DEFAULT_VISUAL_SETTINGS.duplicate()
var _fps_layer: CanvasLayer = null
var _fps_label: Label = null

func _ready() -> void:
	load_visual_settings()
	_apply_global_shader_settings()
	_setup_fps_overlay()

func _setup_fps_overlay() -> void:
	_fps_layer = CanvasLayer.new()
	_fps_layer.name = "FPSOverlayLayer"
	_fps_layer.layer = 128
	add_child(_fps_layer)

	var panel := PanelContainer.new()
	panel.name = "FPSPanel"
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.08, 0.72)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.95, 0.85, 0.45, 0.6)
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
	_fps_layer.add_child(panel)

	_fps_label = Label.new()
	_fps_label.name = "FPSLabel"
	_fps_label.text = "FPS: 0"
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fps_label.add_theme_font_size_override("font_size", 16)
	_fps_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.65, 1.0))
	panel.add_child(_fps_label)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F7:
		if _fps_label != null and _fps_label.get_parent() is Control:
			var panel: Control = _fps_label.get_parent()
			panel.visible = not panel.visible
			if panel.visible:
				_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if _fps_label != null and _fps_label.get_parent() is Control and _fps_label.get_parent().visible:
		_fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

func _apply_global_shader_settings() -> void:
	RenderingServer.global_shader_parameter_set("foliage_sway_enabled", float(visual_settings.get("tree_sway", 1.0)))

func get_visual_settings() -> Dictionary:
	return visual_settings.duplicate()

func set_visual_setting(key: String, value: float, persist: bool = true) -> void:
	if not DEFAULT_VISUAL_SETTINGS.has(key):
		return
	visual_settings[key] = value
	_apply_global_shader_settings()
	visual_settings_changed.emit(visual_settings.duplicate())
	if persist:
		save_visual_settings()

func reset_visual_settings() -> void:
	visual_settings = DEFAULT_VISUAL_SETTINGS.duplicate()
	_apply_global_shader_settings()
	visual_settings_changed.emit(visual_settings.duplicate())
	save_visual_settings()

func load_visual_settings() -> void:
	visual_settings = DEFAULT_VISUAL_SETTINGS.duplicate()
	var cfg := ConfigFile.new()
	if cfg.load(VISUAL_SETTINGS_PATH) != OK:
		_apply_global_shader_settings()
		return
	for key in DEFAULT_VISUAL_SETTINGS.keys():
		visual_settings[key] = float(cfg.get_value("visual", key, DEFAULT_VISUAL_SETTINGS[key]))
	_apply_global_shader_settings()

func save_visual_settings() -> void:
	var cfg := ConfigFile.new()
	for key in DEFAULT_VISUAL_SETTINGS.keys():
		cfg.set_value("visual", key, float(visual_settings.get(key, DEFAULT_VISUAL_SETTINGS[key])))
	cfg.save(VISUAL_SETTINGS_PATH)

const EQUIPMENT_SLOTS := ["defense", "attack", "special"]
var inventory: Array[ItemData] = []
var equipped_items: Dictionary = {
	"defense": null,
	"attack": null,
	"special": null,
}

signal equipment_changed(equipped: Dictionary)

var selected_class: ClassData
var rolled_attributes: Dictionary = {}
var pending_roll_by_class: Dictionary = {}
var pending_roll_reroll_available: bool = true
var equipped_attacks: Array[AttackData] = []
var current_enemy: EnemyData
var current_level: int = 1
var current_xp: int = 0
var run_active: bool = false

var returning_from_battle: bool = false
var encounters_won: int = 0
var is_quick_start_tutorial: bool = false
var shop_has_new_items: bool = true

const DEFAULT_QUICK_START_CLASS_PATH := "res://Scripts/resources/Warrior.tres"

func start_new_run() -> void:
	reset_run()
	load_inventory_from_save()
	run_active = true
	run_started.emit()
	

func reset_run() -> void:
	inventory.clear()
	equipped_items = {"defense": null, "attack": null, "special": null}
	encounters_won = 0
	returning_from_battle = false
	is_quick_start_tutorial = false
	shop_has_new_items = true
	selected_class = null
	rolled_attributes = {}
	pending_roll_by_class.clear()
	pending_roll_reroll_available = true
	equipped_attacks.clear()
	current_enemy = null
	current_level = 1
	current_xp = 0
	run_active = false
	equipment_changed.emit(equipped_items.duplicate())
	run_reset.emit()
	
	

func set_selected_class(value: ClassData) -> void:
	selected_class = value
	equipped_attacks.clear()
	if selected_class != null:
		for atk in selected_class.attacks:
			if atk != null:
				equipped_attacks.append(atk)
	class_selected.emit(selected_class)

func get_equipped_attacks() -> Array[AttackData]:
	if equipped_attacks.is_empty() and selected_class != null:
		for atk in selected_class.attacks:
			if atk != null:
				equipped_attacks.append(atk)
	return equipped_attacks

func get_random_unlearned_attack() -> AttackData:
	if selected_class == null or selected_class.unlockable_attacks.is_empty():
		return null
	var known_ids: Array[StringName] = []
	for atk in get_equipped_attacks():
		if atk != null:
			known_ids.append(atk.id)
	var pool: Array[AttackData] = []
	for candidate in selected_class.unlockable_attacks:
		if candidate != null and candidate.id not in known_ids:
			pool.append(candidate)
	if pool.is_empty():
		return null
	return pool.pick_random()

func replace_attack(slot_index: int, new_attack: AttackData) -> bool:
	if new_attack == null:
		return false
	var current := get_equipped_attacks()
	if current.size() < 4:
		current.append(new_attack)
		return true
	if slot_index < 0 or slot_index >= current.size():
		return false
	current[slot_index] = new_attack
	return true
	

func set_rolled_attributes(value: Dictionary) -> void:
	rolled_attributes = value.duplicate(true)
	attributes_rolled.emit(rolled_attributes)
	

func set_current_enemy(value: EnemyData) -> void:
	current_enemy = value
	enemy_selected.emit(current_enemy)
	
func add_xp(amount: int) -> void:
	current_xp += maxi(0, amount)
	_check_level_up()
	xp_changed.emit(current_xp)

func _check_level_up() -> void:
	while current_xp >= get_xp_required():
		current_xp -= get_xp_required()
		advance_level()

func get_xp_required() -> int:
	return Progression.xp_required(current_level)

func advance_level() -> void:
	current_level += 1
	level_changed.emit(current_level)

func complete_run(victory: bool) -> void:
	run_active = false
	run_finished.emit(victory)


func has_selected_class() -> bool:
	return selected_class != null


func has_rolled_attributes() -> bool:
	for key in ["strength", "intelligence", "faith", "agility"]:
		if not rolled_attributes.get(key) is int or rolled_attributes[key] < 1:
			return false
	return true

#func is_last_level() -> bool:
	#return current_level >= MAX_LEVEL

func can_enter_battle() -> bool:
	return run_active and selected_class != null and has_rolled_attributes() and SaveManager.current_profile_name != ""

func prepare_quick_start(preferred_class: ClassData = null) -> bool:
	if not SaveManager.ensure_quick_start_profile():
		return false
	if can_enter_battle():
		is_quick_start_tutorial = false
		return true

	var cls: ClassData = preferred_class
	if cls == null and ResourceLoader.exists(DEFAULT_QUICK_START_CLASS_PATH):
		cls = load(DEFAULT_QUICK_START_CLASS_PATH) as ClassData
	if cls == null:
		return false

	start_new_run()
	set_selected_class(cls)

	var attrs := {
		"strength": randi_range(1, maxi(1, cls.strength_dice)),
		"intelligence": randi_range(1, maxi(1, cls.intelligence_dice)),
		"faith": randi_range(1, maxi(1, cls.faith_dice)),
		"agility": randi_range(1, maxi(1, cls.agility_dice)),
	}
	# Garante um valor mínimo justo no atributo principal para a batalha introdutória
	var main_attr: String = cls.main_attribute
	if attrs.has(main_attr):
		var main_sides: int = maxi(1, int(cls.get(main_attr + "_dice")))
		attrs[main_attr] = maxi(mini(main_sides, 3), int(attrs[main_attr]))
	set_rolled_attributes(attrs)
	grant_starting_kit_for_class(cls)
	is_quick_start_tutorial = true

	if not SaveManager.save_active_run(selected_class, rolled_attributes):
		is_quick_start_tutorial = false
		return false
	return can_enter_battle()
	


#===================
# Inventário
#===================

func get_max_inventory_slots() -> int:
	return SaveManager.get_backpack_limit()

func has_inventory_space() -> bool:
	return inventory.size() < get_max_inventory_slots()


func add_item(item: ItemData) -> bool:
	if item != null and has_inventory_space():
		inventory.append(item)
		sync_inventory_to_save()
		return true
	return false

func remove_item(item: ItemData) -> void:
	var index = inventory.find(item)
	if index != -1:
		inventory.remove_at(index)
		sync_inventory_to_save()

func sync_inventory_to_save() -> void:
	SaveManager.save_backpack(inventory)

func load_inventory_from_save() -> void:
	inventory = SaveManager.get_saved_backpack()
	equipped_items = SaveManager.get_saved_equipped()
	equipment_changed.emit(equipped_items.duplicate())

func grant_starting_kit_for_class(cls: ClassData) -> void:
	if cls == null:
		return
	for key in cls.starting_equipment_keys:
		var item := ItemCatalog.parse_key(key)
		if item == null:
			continue
		if item.is_equipment() and has_equipped_slot_free(item.item_type):
			equip_item(item)
		elif has_inventory_space():
			add_item(item)
	for key in cls.starting_backpack_keys:
		var item := ItemCatalog.parse_key(key)
		if item == null:
			continue
		if has_inventory_space():
			add_item(item)

#===================
# Equipamentos (3 slots fixos: Defesa, Ataque, Especial)
#===================

func equip_item(item: ItemData) -> ItemData:
	if item == null or not item.is_equipment():
		return null
	var slot := item.item_type
	var previous: ItemData = equipped_items.get(slot, null)
	equipped_items[slot] = item
	SaveManager.save_equipped(equipped_items)
	equipment_changed.emit(equipped_items.duplicate())
	return previous

func unequip_slot(slot: String) -> ItemData:
	if slot not in EQUIPMENT_SLOTS:
		return null
	var previous: ItemData = equipped_items.get(slot, null)
	if previous == null:
		return null
	equipped_items[slot] = null
	SaveManager.save_equipped(equipped_items)
	equipment_changed.emit(equipped_items.duplicate())
	return previous

func sacrifice_equipped_item(slot: String) -> ItemData:
	return unequip_slot(slot)

func get_equipped_item(slot: String) -> ItemData:
	return equipped_items.get(slot, null)

func get_equipped_list() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for slot in EQUIPMENT_SLOTS:
		var item: ItemData = equipped_items.get(slot, null)
		if item != null:
			result.append(item)
	return result

func get_equipped_count() -> int:
	return get_equipped_list().size()

func has_equipped_slot_free(slot: String) -> bool:
	return slot in EQUIPMENT_SLOTS and equipped_items.get(slot, null) == null
