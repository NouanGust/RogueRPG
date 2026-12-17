class_name BattleUI
extends Control

signal attack_pressed
signal attack_selected(attack_index: int)
signal escape_pressed
signal loot_decision_made(decision: String, item: ItemData)
signal _learn_attack_decided(slot_index: int)

const STYLE_CONFIRM: StyleBox = preload("res://Assets/Themes/confirm_button.tres")
const STYLE_CONFIRM_HOVER: StyleBox = preload("res://Assets/Themes/confirm_button_hover.tres")
const STYLE_CONFIRM_DISABLED: StyleBox = preload("res://Assets/Themes/confirm_button_disable.tres")
const STYLE_CHOSE: StyleBox = preload("res://Assets/Themes/chose_button.tres")
const STYLE_CHOSE_HOVER: StyleBox = preload("res://Assets/Themes/chose_button_hover.tres")
const STYLE_QUIT: StyleBox = preload("res://Assets/Themes/quit_button.tres")
const STYLE_QUIT_HOVER: StyleBox = preload("res://Assets/Themes/quit_button_hover.tres")
const COIN_ICON: Texture2D = preload("res://Assets/Images/UI/coin_pouch.png")
const FONT_SUBTITLE: FontFile = preload("res://Assets/Fonts/Amarante-Regular.ttf")
const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")
const ShiftTooltipButton = preload("res://Scripts/ui/shift_tooltip_button.gd")

@onready var title_label: Label = $MarginContainer/VBoxContainer/PanelContainer/TopHeader/TitleLabel
@onready var expedition_dots: HBoxContainer = $MarginContainer/VBoxContainer/PanelContainer/TopHeader/ExpeditionRow/ExpeditionDots
@onready var expedition_label: Label = $MarginContainer/VBoxContainer/PanelContainer/TopHeader/ExpeditionRow/ExpeditionLabel
@onready var log_container: PanelContainer = $MarginContainer/VBoxContainer/LogPanel
@onready var log_label: RichTextLabel = $MarginContainer/VBoxContainer/LogPanel/LogPanel
@onready var player_status_panel: VBoxContainer = $PlayerStatusPanel
@onready var enemy_status_panel: VBoxContainer = $EnemyStatusPanel
@onready var history_button: Button = $MarginContainer/VBoxContainer/Actions/HBoxContainer/StatusSection/HistoryButton

@onready var player_hp_label: Label = $MarginContainer/VBoxContainer/Actions/HBoxContainer/PanelContainer/ProgressBar/PlayerHPLAbel
@onready var enemy_hp_label: Label = $MarginContainer/VBoxContainer/EnemyPanel/EnemyHPBar/HPLabel

@onready var actions_row: HBoxContainer = $MarginContainer/VBoxContainer/Actions/HBoxContainer/ActionsRow
@onready var attack_button: Button = $MarginContainer/VBoxContainer/Actions/HBoxContainer/ActionsRow/AttackButton
@onready var item_button: Button = $MarginContainer/VBoxContainer/Actions/HBoxContainer/ActionsRow/ItemButton
@onready var escape_button: Button = $MarginContainer/VBoxContainer/Actions/HBoxContainer/ActionsRow/EscapeButton

@onready var player_hp_bar: ProgressBar = $MarginContainer/VBoxContainer/Actions/HBoxContainer/PanelContainer/ProgressBar
@onready var enemy_hp_bar: ProgressBar = $MarginContainer/VBoxContainer/EnemyPanel/EnemyHPBar

@onready var inventory_panel: InventoryPanel = $InventoryPanel
@onready var loot_panel: PanelContainer = $LootPanel
@onready var loot_label: Label = $LootPanel/MarginContainer/VBoxContainer/Label
@onready var backpack_button: Button = $LootPanel/MarginContainer/VBoxContainer/BagButton
@onready var stash_button: Button = $LootPanel/MarginContainer/VBoxContainer/StashButton
@onready var sell_button: Button = $LootPanel/MarginContainer/VBoxContainer/SellButton
@onready var item_sprite: TextureRect = $LootPanel/MarginContainer/VBoxContainer/ItemSprite
@onready var level_up_panel: Control = $LevelUpPanel

var controller
var current_loot: ItemData
var camp_back_button: Button
var progress_box: VBoxContainer
var progress_label: Label
var xp_bar: ProgressBar
var coin_counter_label: Label
var enemy_info_label: Label
var elite_mechanic_label: Label
var moves_container: HBoxContainer
var moves_grid: GridContainer
var move_buttons: Array[Button] = []
var current_attacks: Array[AttackData] = []
var _elite_intro_overlay: Control = null
var _elite_intro_prompt_tween: Tween = null
var _current_shield: int = 0
var _last_player_hp: int = 0
var _last_player_max_hp: int = 1
var _traits_hud_box: VBoxContainer = null
var _sacrifice_overlay: Control = null
var _game_over_overlay: Control = null
var _loot_equip_button: Button = null
var _settings_ui: Control = null

func _ready() -> void:
	camp_back_button = Button.new()
	camp_back_button.text = "Voltar ao acampamento"
	camp_back_button.position = Vector2(24, 58)
	camp_back_button.custom_minimum_size = Vector2(210, 40)
	camp_back_button.theme = preload("res://Scenes/ui/adventure_theme.tres")
	camp_back_button.add_theme_stylebox_override("normal", STYLE_QUIT)
	camp_back_button.add_theme_stylebox_override("hover", STYLE_QUIT_HOVER)
	camp_back_button.add_theme_stylebox_override("pressed", STYLE_QUIT_HOVER)
	add_child(camp_back_button)
	camp_back_button.hide()
	camp_back_button.pressed.connect(func():
		if controller.phase == controller.Phase.CAMP:
			controller._finish_expedition()
			controller.player_escape())

	_build_player_progress_hud()
	_build_enemy_info_label()
	_build_equipped_traits_hud()
	_build_loot_equip_button()
	GameState.xp_changed.connect(func(_xp: int): _update_progress())
	GameState.level_changed.connect(func(_lvl: int): _update_progress())
	_update_progress(false)
	update_coin_counter(false)
	_build_moves_menu()
	attack_button.pressed.connect(_on_attack_button_pressed)
	item_button.pressed.connect(_on_item_button_pressed)
	escape_button.pressed.connect(func(): escape_pressed.emit())
	if history_button:
		history_button.pressed.connect(_on_history_button_pressed)
	KeyboardNav.attach_key_hint(attack_button, "A")
	KeyboardNav.attach_key_hint(item_button, "I")
	KeyboardNav.attach_key_hint(escape_button, "F")
	if history_button:
		KeyboardNav.attach_key_hint(history_button, "H")
	if log_container:
		log_container.hide()
	log_label.text = ""
	update_status_badges({}, {})
	update_expedition_progress(GameState.encounters_won, false)
	
	inventory_panel.item_selected.connect(_on_inventory_item_selected)
	loot_panel.hide()
	backpack_button.pressed.connect(func(): _on_loot_chosen("backpack"))
	stash_button.pressed.connect(func(): _on_loot_chosen("stash"))
	sell_button.pressed.connect(func(): _on_loot_chosen("sell"))
	_settings_ui = preload("res://Scenes/main/SettingsScene.tscn").instantiate()
	_settings_ui.z_index = 50
	if _settings_ui.has_node("Shade"):
		_settings_ui.get_node("Shade").mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_settings_ui)
	_settings_ui.hide()
	_settings_ui.back_requested.connect(_close_settings_menu)
	if LocalizationManager != null:
		LocalizationManager.language_changed.connect(_on_language_changed)
	_apply_kenney_battle_theme()

func _apply_kenney_battle_theme() -> void:
	# 1) Top header: gradient banner without box border + fade dividers flanking title_label
	var top_panel := get_node_or_null("MarginContainer/VBoxContainer/PanelContainer") as PanelContainer
	if top_panel != null:
		top_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		top_panel.custom_minimum_size = Vector2(580, 0)
		top_panel.add_theme_stylebox_override("panel", KenneyUI.make_gradient_stylebox(true, 0.84, 32.0, 10.0, true))
	if title_label != null and title_label.get_parent() != null and title_label.get_parent().name != "TitleBannerRow":
		var parent_box := title_label.get_parent()
		var idx := title_label.get_index()
		var row := HBoxContainer.new()
		row.name = "TitleBannerRow"
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 16)
		parent_box.add_child(row)
		parent_box.move_child(row, idx)
		var div_l := TextureRect.new()
		div_l.texture = KenneyUI.TEX_DIV_005
		div_l.custom_minimum_size = Vector2(104, 24)
		div_l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		div_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(div_l)
		title_label.reparent(row, false)
		title_label.add_theme_font_override("font", KenneyUI.FONT_TITLE)
		title_label.add_theme_font_size_override("font_size", 28)
		title_label.add_theme_color_override("font_color", KenneyUI.COL_TEXT_WHITE)
		var div_r := TextureRect.new()
		div_r.texture = KenneyUI.TEX_DIV_005
		div_r.flip_h = true
		div_r.custom_minimum_size = Vector2(104, 24)
		div_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		div_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(div_r)

	# 2) Hide empty center EnemyPanel box
	var enemy_panel := get_node_or_null("MarginContainer/VBoxContainer/EnemyPanel") as Control
	if enemy_panel != null:
		enemy_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	# 3) Bottom Battle HUD: seamless full-width edge-to-edge bottom gradient (Octopath-style) + borderless Actions container
	if get_node_or_null("BattleBottomGradient") == null:
		var bottom_grad := KenneyUI.make_edge_fade_rect(true, 195.0, 0.92)
		bottom_grad.name = "BattleBottomGradient"
		add_child(bottom_grad)
		move_child(bottom_grad, 0)
	if get_node_or_null("BattleTopGradient") == null:
		var top_grad := KenneyUI.make_edge_fade_rect(false, 115.0, 0.62)
		top_grad.name = "BattleTopGradient"
		add_child(top_grad)
		move_child(top_grad, 0)
	var actions_panel := get_node_or_null("MarginContainer/VBoxContainer/Actions") as PanelContainer
	if actions_panel != null:
		var empty_actions := StyleBoxEmpty.new()
		empty_actions.content_margin_left = 12
		empty_actions.content_margin_right = 12
		empty_actions.content_margin_top = 12
		empty_actions.content_margin_bottom = 8
		actions_panel.add_theme_stylebox_override("panel", empty_actions)
	if attack_button != null:
		KenneyUI.style_cta_button(attack_button, 22)
	if item_button != null:
		KenneyUI.style_framed_button(item_button, 20, true)
	if escape_button != null:
		KenneyUI.style_framed_button(escape_button, 20, false)
	if history_button != null:
		KenneyUI.style_framed_button(history_button, 18, false)
		if history_button.get_parent() != self:
			history_button.reparent(self, false)
		history_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		history_button.offset_left = -168.0
		history_button.offset_right = -18.0
		history_button.offset_top = -66.0
		history_button.offset_bottom = -18.0
	if camp_back_button != null:
		KenneyUI.style_framed_button(camp_back_button, 18, false)

	# 3.5) Crisp geometric HP & XP bars (matching Octopath + Kenney sharp corners)
	KenneyUI.style_bar(player_hp_bar, Color(0.42, 0.76, 0.48, 0.96))
	KenneyUI.style_bar(enemy_hp_bar, Color(0.84, 0.26, 0.32, 0.96))
	KenneyUI.style_bar(xp_bar, Color(0.36, 0.68, 0.92, 0.95))

	# 4) Loot modal: centered ornate 024 dark card + styled item icon slot
	if loot_panel != null:
		loot_panel.set_anchors_preset(Control.PRESET_CENTER)
		loot_panel.offset_left = -290
		loot_panel.offset_right = 290
		loot_panel.offset_top = -240
		loot_panel.offset_bottom = 240
		KenneyUI.apply_ornate_panel(loot_panel, KenneyUI.TEX_BORDER_024, KenneyUI.COL_BORDER_SUBTLE, KenneyUI.COL_BG_DEEP, 32, 26)
	if item_sprite != null and item_sprite.get_parent() != null and item_sprite.get_parent().name != "LootIconSlot":
		var sprite_parent := item_sprite.get_parent()
		var s_idx := item_sprite.get_index()
		var icon_slot := PanelContainer.new()
		icon_slot.name = "LootIconSlot"
		icon_slot.custom_minimum_size = Vector2(96, 96)
		icon_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_slot.add_theme_stylebox_override("panel", KenneyUI.make_item_slot_style(KenneyUI.COL_BORDER_BRIGHT, true))
		sprite_parent.add_child(icon_slot)
		sprite_parent.move_child(icon_slot, s_idx)
		item_sprite.reparent(icon_slot, false)
	if backpack_button != null:
		KenneyUI.style_cta_button(backpack_button, 20)
	if stash_button != null:
		KenneyUI.style_framed_button(stash_button, 19, true)
	if sell_button != null:
		KenneyUI.style_ghost_button(sell_button, 18)
	if _loot_equip_button != null:
		KenneyUI.style_cta_button(_loot_equip_button, 20)

func _build_moves_menu() -> void:
	moves_container = HBoxContainer.new()
	moves_container.theme = preload("res://Scenes/ui/adventure_theme.tres")
	moves_container.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	moves_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	moves_container.add_theme_constant_override("separation", 10)
	moves_container.hide()

	moves_grid = GridContainer.new()
	moves_grid.columns = 2
	moves_grid.add_theme_constant_override("h_separation", 8)
	moves_grid.add_theme_constant_override("v_separation", 8)
	moves_container.add_child(moves_grid)

	for i in range(4):
		var btn := ShiftTooltipButton.new()
		btn.custom_minimum_size = Vector2(288, 76)
		btn.clip_text = false
		btn.pressed.connect(_on_move_button_pressed.bind(i))
		_build_move_card_contents(btn)
		moves_grid.add_child(btn)
		KeyboardNav.attach_key_hint(btn, str(i + 1))
		move_buttons.append(btn)

	var back_btn := Button.new()
	back_btn.text = "VOLTAR"
	back_btn.custom_minimum_size = Vector2(118, 76)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	KenneyUI.style_framed_button(back_btn, 18, false)
	back_btn.pressed.connect(_close_moves_menu)
	moves_container.add_child(back_btn)
	KeyboardNav.attach_key_hint(back_btn, "ESC")

	var parent_box := actions_row.get_parent()
	parent_box.add_child(moves_container)
	parent_box.move_child(moves_container, actions_row.get_index() + 1)

func _on_history_button_pressed() -> void:
	if log_container:
		log_container.visible = not log_container.visible
		if log_container.visible and AudioManager.has_method("play_pause"):
			AudioManager.play_pause()
		elif not log_container.visible and AudioManager.has_method("play_unpause"):
			AudioManager.play_unpause()

func _on_language_changed(_locale: String) -> void:
	_update_progress(false)
	update_coin_counter(false)
	_refresh_player_hp_text()
	update_equipped_traits(GameState.equipped_items)
	if not current_attacks.is_empty():
		var uses: Array[int] = []
		if controller != null and controller.get("attack_uses_remaining") != null:
			uses = controller.attack_uses_remaining
		setup_attacks(current_attacks, uses)


func update_status_badges(player_buffs, enemy_buffs) -> void:
	_populate_status_panel(player_status_panel, tr("HERÓI"), player_buffs)
	_populate_status_panel(enemy_status_panel, tr("INIMIGO"), enemy_buffs)
	refresh_attack_cards()

func refresh_attack_cards() -> void:
	for i in range(mini(move_buttons.size(), current_attacks.size())):
		var atk := current_attacks[i]
		var btn := move_buttons[i]
		if atk == null or not is_instance_valid(btn):
			continue
		var summary_lbl := btn.get_node_or_null("CardMargin/CardVBox/SummaryLabel") as RichTextLabel
		if summary_lbl != null:
			summary_lbl.text = StatTheme.colorize_bbcode(_format_attack_summary(atk))
		if btn is ShiftTooltipButton:
			(btn as ShiftTooltipButton).set_shift_tooltips(_format_attack_tooltip(atk, false), _format_attack_tooltip(atk, true))

func _populate_status_panel(panel: VBoxContainer, owner_title: String, buffs_input) -> void:
	if panel == null:
		return
	for child in panel.get_children():
		child.queue_free()

	var buffs_list: Array[Dictionary] = []
	if buffs_input is Array:
		for item in buffs_input:
			if item is Dictionary and int(item.get("turns", 0)) > 0:
				buffs_list.append(item)
	elif buffs_input is Dictionary and int(buffs_input.get("turns", 0)) > 0:
		buffs_list.append(buffs_input)

	if buffs_list.is_empty():
		panel.hide()
		return

	var header := Label.new()
	header.text = owner_title
	header.theme = preload("res://Scenes/ui/adventure_theme.tres")
	header.add_theme_font_override("font", FONT_SUBTITLE)
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 0.95))
	header.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	header.add_theme_constant_override("outline_size", 4)
	if panel == enemy_status_panel:
		header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(header)

	for buff in buffs_list:
		panel.add_child(_make_status_badge(buff))
	panel.show()

func _make_status_badge(buff: Dictionary) -> PanelContainer:
	var amount: int = int(buff.get("amount", 0))
	var turns: int = int(buff.get("turns", 0))
	var stat_key: String = str(buff.get("stat", ""))
	var is_debuff := amount < 0

	var stat_pt: String = StatTheme.display_name(stat_key)
	var sign_str := "+" if amount > 0 else ""

	var badge := PanelContainer.new()
	badge.theme = preload("res://Scenes/ui/adventure_theme.tres")
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stat_color := _color_for_stat(stat_key)
	var bg_col := Color(0.18, 0.05, 0.08, 0.92) if is_debuff else Color(0.04, 0.055, 0.08, 0.92)
	var border_col := Color(stat_color.r, stat_color.g, stat_color.b, 0.88)
	var style := StyleBoxFlat.new()
	style.bg_color = bg_col
	style.border_color = border_col
	style.border_width_left = 3
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.corner_radius_top_left = 1
	style.corner_radius_top_right = 1
	style.corner_radius_bottom_right = 1
	style.corner_radius_bottom_left = 1
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0

	badge.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	badge.add_child(row)

	var stat_icon := StatTheme.icon_for(stat_key)
	if stat_icon != null:
		var icon_rect := TextureRect.new()
		icon_rect.texture = stat_icon
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon_rect)

	var lbl := Label.new()
	lbl.theme = preload("res://Scenes/ui/adventure_theme.tres")
	var tag := "DEBUFF" if is_debuff else "BUFF"
	var stacks: int = int(buff.get("stacks", 1))
	var stack_suffix := " ×%d" % stacks if stacks > 1 else ""
	lbl.text = "%s: %s %s%d%s (%dt)" % [tag, stat_pt, sign_str, amount, stack_suffix, turns]
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", stat_color.lightened(0.22))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 3)
	row.add_child(lbl)
	return badge

func _color_for_stat(stat_key: String) -> Color:
	return StatTheme.color_for(stat_key)

func update_expedition_progress(encounters_won: int, in_camp: bool, elite_ahead_or_active: bool = false) -> void:
	if expedition_dots == null or expedition_label == null:
		return
	for child in expedition_dots.get_children():
		child.queue_free()

	const CAMP_INTERVAL := 5
	var cycle_wins := encounters_won % CAMP_INTERVAL
	var stage_index := int(encounters_won / CAMP_INTERVAL) + 1

	for i in range(CAMP_INTERVAL):
		var dot := Panel.new()
		var st := StyleBoxFlat.new()
		var is_done := in_camp or i < cycle_wins
		var is_current := (not in_camp) and i == cycle_wins
		dot.custom_minimum_size = Vector2(14, 14) if is_current else Vector2(11, 11)
		st.corner_radius_top_left = 7
		st.corner_radius_top_right = 7
		st.corner_radius_bottom_right = 7
		st.corner_radius_bottom_left = 7
		st.border_width_left = 2
		st.border_width_top = 2
		st.border_width_right = 2
		st.border_width_bottom = 2
		if is_done:
			st.bg_color = Color(0.92, 0.72, 0.24, 1.0)
			st.border_color = Color(1.0, 0.9, 0.55, 1.0)
		elif is_current and elite_ahead_or_active:
			st.bg_color = Color(0.78, 0.22, 0.95, 1.0)
			st.border_color = Color(1.0, 0.85, 0.35, 1.0)
		elif is_current:
			st.bg_color = Color(0.95, 0.32, 0.28, 1.0)
			st.border_color = Color(1.0, 0.92, 0.72, 1.0)
		else:
			st.bg_color = Color(0.14, 0.16, 0.22, 0.9)
			st.border_color = Color(0.45, 0.42, 0.36, 0.85)
		dot.add_theme_stylebox_override("panel", st)
		expedition_dots.add_child(dot)

	var camp_badge := PanelContainer.new()
	var camp_style := StyleBoxFlat.new()
	camp_style.content_margin_left = 6.0
	camp_style.content_margin_top = 1.0
	camp_style.content_margin_right = 6.0
	camp_style.content_margin_bottom = 1.0
	camp_style.corner_radius_top_left = 5
	camp_style.corner_radius_top_right = 5
	camp_style.corner_radius_bottom_right = 5
	camp_style.corner_radius_bottom_left = 5
	camp_style.border_width_left = 1
	camp_style.border_width_top = 1
	camp_style.border_width_right = 1
	camp_style.border_width_bottom = 1
	if in_camp:
		camp_style.bg_color = Color(0.16, 0.52, 0.28, 1.0)
		camp_style.border_color = Color(0.55, 1.0, 0.68, 1.0)
	else:
		camp_style.bg_color = Color(0.12, 0.22, 0.16, 0.92)
		camp_style.border_color = Color(0.38, 0.75, 0.48, 0.85)
	camp_badge.add_theme_stylebox_override("panel", camp_style)
	var camp_lbl := Label.new()
	camp_lbl.text = "SEGURO"
	camp_lbl.add_theme_font_size_override("font_size", 11)
	camp_lbl.add_theme_color_override("font_color", Color(0.82, 1.0, 0.86, 1.0))
	camp_badge.add_child(camp_lbl)
	expedition_dots.add_child(camp_badge)

	if in_camp:
		if elite_ahead_or_active:
			expedition_label.text = tr("Área segura | ALERTA: Inimigo Elite à frente!")
		else:
			expedition_label.text = tr("Área segura alcançada (%d vitórias)") % encounters_won
	elif elite_ahead_or_active:
		expedition_label.text = tr("BATALHA ELITE | %d vitórias") % encounters_won
	else:
		var current_battle := cycle_wins + 1
		var remaining := CAMP_INTERVAL - cycle_wins
		var prefix := (tr("Trecho %d | ") % stage_index) if stage_index > 1 else ""
		if remaining == 1:
			expedition_label.text = tr("%sBatalha %d/%d | Área segura a seguir") % [prefix, current_battle, CAMP_INTERVAL]
		else:
			expedition_label.text = tr("%sBatalha %d/%d | Área segura em %d") % [prefix, current_battle, CAMP_INTERVAL, remaining]

const ICON_ROLE_PHYS: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1448.png")
const ICON_ROLE_MAGIC: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1712.png")
const ICON_ROLE_HEAL: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc276.png")
const ICON_ROLE_BUFF: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc854.png")
const ICON_ROLE_DEBUFF: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1694.png")
const ICON_ROLE_DRAIN: Texture2D = preload("res://Assets/2D/Itens/Separated Files/64x64/fc1849.png")

func _attack_role_icon(atk: AttackData) -> Texture2D:
	match atk.effect_type:
		"heal":
			return ICON_ROLE_HEAL
		"buff":
			return ICON_ROLE_BUFF
		"debuff":
			return ICON_ROLE_DEBUFF
		"drain":
			return ICON_ROLE_DRAIN
		_:
			var is_magic := atk.damage_type == "magic" or "mage_" in atk.resource_path.to_lower() or "cleric_" in atk.resource_path.to_lower() or "mage_" in String(atk.id).to_lower() or "cleric_" in String(atk.id).to_lower()
			return ICON_ROLE_MAGIC if is_magic else ICON_ROLE_PHYS

func _format_attack_tooltip(atk: AttackData, detailed: bool) -> String:
	var desc := tr(atk.description)
	if not detailed:
		return "%s\n\n[%s]" % [desc, tr("Shift: ver cálculo")]
	var parts: Array[String] = [desc, ""]
	var stats: StatsComponent = null
	if controller != null and is_instance_valid(controller.player_node):
		stats = controller.player_node.stats_component
	match atk.effect_type:
		"damage", "damage_debuff", "drain":
			var base_atk := stats.get_value("attack") if stats != null else 0
			var is_magic := atk.damage_type == "magic"
			var bonus_type := (stats.get_equipment_bonus("magic_damage") if is_magic else stats.get_equipment_bonus("physical_damage")) if stats != null else 0
			var raw_est := roundi((base_atk + bonus_type) * atk.power_multiplier) + atk.flat_bonus
			parts.append(tr("Cálculo: round((ATQ %d + Bônus %d) × %d%%) + %d = %d dano bruto") % [base_atk, bonus_type, roundi(atk.power_multiplier * 100.0), atk.flat_bonus, raw_est])
			if atk.ignore_defense_ratio > 0.0:
				parts.append(tr("Ignora %d%% da defesa inimiga") % roundi(atk.ignore_defense_ratio * 100.0))
			if atk.drain_ratio > 0.0:
				parts.append(tr("Drena %d%% do dano final como HP") % roundi(atk.drain_ratio * 100.0))
			if atk.debuff_stat != "none" and atk.debuff_amount > 0:
				parts.append(tr("Debuff: -%d %s (%d turnos)") % [atk.debuff_amount, _short_stat_label(atk.debuff_stat), atk.debuff_turns])
		"heal":
			var main_key := stats.primary_stat if (stats != null and stats.primary_stat != "") else "faith"
			var main_val := stats.get_value(main_key) if stats != null else 0
			var heal_est := maxi(1, roundi(main_val * atk.power_multiplier) + atk.flat_bonus)
			parts.append(tr("Cálculo: round(%s %d × %d%%) + %d = %d HP") % [_short_stat_label(main_key), main_val, roundi(atk.power_multiplier * 100.0), atk.flat_bonus, heal_est])
			if atk.buff_stat != "none" and atk.buff_amount > 0:
				parts.append(tr("Buff: +%d %s (%d turnos)") % [atk.buff_amount, _short_stat_label(atk.buff_stat), atk.buff_turns])
		"buff":
			if atk.buff_stat != "none" and atk.buff_amount > 0:
				parts.append(tr("Efeito: +%d %s por %d turnos") % [atk.buff_amount, _short_stat_label(atk.buff_stat), atk.buff_turns])
		"debuff":
			if atk.debuff_stat != "none" and atk.debuff_amount > 0:
				parts.append(tr("Efeito: -%d %s por %d turnos") % [atk.debuff_amount, _short_stat_label(atk.debuff_stat), atk.debuff_turns])
	parts.append(tr("Precisão: %d%%") % atk.accuracy)
	return "\n".join(parts)

func _build_move_card_contents(btn: Button) -> void:
	var margin := MarginContainer.new()
	margin.name = "CardMargin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.name = "CardVBox"
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.name = "TopRow"
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	var role_badge := Label.new()
	role_badge.name = "RoleBadge"
	role_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_badge.add_theme_font_size_override("font_size", 15)
	role_badge.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92, 1.0))
	role_badge.hide()
	top_row.add_child(role_badge)

	var name_lbl := Label.new()
	name_lbl.name = "NameLabel"
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color(0.98, 0.97, 0.94, 1.0))
	top_row.add_child(name_lbl)

	var uses_lbl := Label.new()
	uses_lbl.name = "UsesLabel"
	uses_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	uses_lbl.add_theme_font_size_override("font_size", 17)
	uses_lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.45, 0.95))
	top_row.add_child(uses_lbl)

	var summary_lbl := RichTextLabel.new()
	summary_lbl.name = "SummaryLabel"
	summary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_lbl.bbcode_enabled = true
	summary_lbl.fit_content = true
	summary_lbl.scroll_active = false
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	summary_lbl.add_theme_font_size_override("normal_font_size", 17)
	summary_lbl.add_theme_color_override("default_color", Color(0.86, 0.89, 0.94, 0.95))
	vbox.add_child(summary_lbl)

	var role_icon := TextureRect.new()
	role_icon.name = "RoleIcon"
	role_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	role_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	role_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	role_icon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	role_icon.offset_left = -32
	role_icon.offset_top = -32
	role_icon.offset_right = -10
	role_icon.offset_bottom = -10
	btn.add_child(role_icon)


func _attack_role_info(atk: AttackData) -> Dictionary:
	match atk.effect_type:
		"heal":
			return {"tag": tr("CURA"), "accent": StatTheme.COLOR_AGILITY, "bg": Color(0.10, 0.21, 0.14, 0.95)}
		"buff":
			var c := StatTheme.color_for(atk.buff_stat) if (atk.buff_stat != "" and atk.buff_stat != "none") else StatTheme.COLOR_FAITH
			return {"tag": tr("BUFF"), "accent": c, "bg": Color(0.07 + c.r * 0.11, 0.09 + c.g * 0.11, 0.13 + c.b * 0.11, 0.95)}
		"debuff":
			var c := StatTheme.color_for(atk.debuff_stat) if (atk.debuff_stat != "" and atk.debuff_stat != "none") else StatTheme.COLOR_DEFENSE
			return {"tag": tr("DEBUFF"), "accent": c, "bg": Color(0.12 + c.r * 0.09, 0.08 + c.g * 0.07, 0.14 + c.b * 0.09, 0.95)}
		"drain":
			return {"tag": tr("DRENO"), "accent": StatTheme.COLOR_FAITH, "bg": Color(0.10, 0.17, 0.22, 0.95)}
		"damage_debuff":
			var c := StatTheme.color_for(atk.debuff_stat) if (atk.debuff_stat != "" and atk.debuff_stat != "none") else StatTheme.COLOR_DEFENSE
			return {"tag": tr("DANO"), "accent": c, "bg": Color(0.21, 0.12, 0.10, 0.95)}
		_:
			var dmg_col := StatTheme.COLOR_INTELLIGENCE if atk.damage_type == "magic" else StatTheme.COLOR_STRENGTH
			return {"tag": tr("DANO"), "accent": dmg_col, "bg": Color(0.10 + dmg_col.r * 0.13, 0.09 + dmg_col.g * 0.09, 0.13 + dmg_col.b * 0.13, 0.95)}


func _short_stat_label(stat_key: String) -> String:
	match stat_key:
		"strength": return tr("FOR")
		"intelligence": return tr("INT")
		"faith": return tr("FÉ")
		"agility": return tr("AGI")
		"defense": return tr("DEF")
		"attack": return tr("ATQ")
		"primary_stat": return tr("ATQ")
		_: return stat_key.to_upper().substr(0, 3)


func _format_attack_summary(atk: AttackData) -> String:
	var parts: Array[String] = []
	var stats: StatsComponent = null
	if controller != null and is_instance_valid(controller.player_node):
		stats = controller.player_node.stats_component
	match atk.effect_type:
		"damage", "damage_debuff", "drain":
			if stats != null:
				var base_atk := stats.get_value("attack")
				var is_magic := atk.damage_type == "magic" or "mage_" in atk.resource_path.to_lower() or "cleric_" in atk.resource_path.to_lower()
				var bonus_type := stats.get_equipment_bonus("magic_damage") if is_magic else stats.get_equipment_bonus("physical_damage")
				var raw_est := roundi((base_atk + bonus_type) * atk.power_multiplier) + atk.flat_bonus
				parts.append("%d %s" % [raw_est, tr("Dano")])
			else:
				var pct := roundi(atk.power_multiplier * 100.0)
				var pwr := "%d%%" % pct
				if atk.flat_bonus > 0:
					pwr += " +%d" % atk.flat_bonus
				parts.append(pwr)
			if atk.accuracy < 100:
				parts.append(tr("Prec %d%%") % atk.accuracy)
			else:
				parts.append(tr("100% Prec"))
			if atk.ignore_defense_ratio > 0.0:
				parts.append(tr("Perfura %d%%") % roundi(atk.ignore_defense_ratio * 100.0))
			if atk.drain_ratio > 0.0:
				parts.append(tr("Drena %d%%") % roundi(atk.drain_ratio * 100.0))
			if atk.debuff_stat != "none" and atk.debuff_amount > 0:
				parts.append("-%d %s" % [atk.debuff_amount, _short_stat_label(atk.debuff_stat)])
		"heal":
			if stats != null:
				var main_key := stats.primary_stat if stats.primary_stat != "" else "faith"
				var main_val := stats.get_value(main_key)
				var heal_est := maxi(1, roundi(main_val * atk.power_multiplier) + atk.flat_bonus)
				parts.append("+%d HP" % heal_est)
			else:
				parts.append(tr("Restaura HP"))
			if atk.buff_stat != "none" and atk.buff_amount > 0:
				parts.append("+%d %s (%dt)" % [atk.buff_amount, _short_stat_label(atk.buff_stat), atk.buff_turns])
		"buff":
			if atk.buff_stat != "none" and atk.buff_amount > 0:
				parts.append("+%d %s (%dt)" % [atk.buff_amount, _short_stat_label(atk.buff_stat), atk.buff_turns])
			else:
				parts.append(tr("Fortalece"))
		"debuff":
			if atk.debuff_stat != "none" and atk.debuff_amount > 0:
				parts.append("-%d %s (%dt)" % [atk.debuff_amount, _short_stat_label(atk.debuff_stat), atk.debuff_turns])
			if atk.accuracy < 100:
				parts.append(tr("Prec %d%%") % atk.accuracy)
	return " • ".join(parts)


func _make_move_card_style(bg: Color, _accent: Color, hovered: bool = false, is_disabled: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if is_disabled:
		sb.bg_color = Color(0.04, 0.05, 0.07, 0.72)
	elif hovered:
		sb.bg_color = Color(0.08 + bg.r * 0.25, 0.10 + bg.g * 0.25, 0.14 + bg.b * 0.25, 0.94)
	else:
		sb.bg_color = Color(0.035 + bg.r * 0.15, 0.048 + bg.g * 0.15, 0.068 + bg.b * 0.15, 0.88)
	return sb


func _attach_move_card_border(btn: Button, accent: Color, is_disabled: bool) -> void:
	var frame := btn.get_node_or_null("_KenneyMoveBorder") as NinePatchRect
	if frame == null:
		frame = NinePatchRect.new()
		frame.name = "_KenneyMoveBorder"
		frame.draw_center = false
		frame.patch_margin_left = 14
		frame.patch_margin_top = 14
		frame.patch_margin_right = 14
		frame.patch_margin_bottom = 14
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.add_child(frame)
	frame.texture = KenneyUI.TEX_BORDER_007
	frame.modulate = Color(0.35, 0.39, 0.45, 0.55) if is_disabled else accent.lerp(Color.WHITE, 0.25)


func setup_attacks(attacks: Array[AttackData], uses_remaining: Array[int]) -> void:
	current_attacks = attacks
	for i in range(move_buttons.size()):
		var btn := move_buttons[i]
		if i < attacks.size() and attacks[i] != null:
			var atk := attacks[i]
			var role := _attack_role_info(atk)
			var accent: Color = role["accent"]
			var bg: Color = role["bg"]
			btn.text = ""
			var hover_sb := _make_move_card_style(bg, accent, true, false)
			btn.add_theme_stylebox_override("normal", _make_move_card_style(bg, accent, false, false))
			btn.add_theme_stylebox_override("hover", hover_sb)
			btn.add_theme_stylebox_override("pressed", hover_sb)
			btn.add_theme_stylebox_override("focus", hover_sb)
			btn.add_theme_stylebox_override("disabled", _make_move_card_style(bg, accent, false, true))
			_attach_move_card_border(btn, accent, false)

			var role_badge := btn.get_node_or_null("CardMargin/CardVBox/TopRow/RoleBadge") as Label
			if role_badge != null:
				role_badge.text = "[%s]" % role["tag"]
				role_badge.hide()
			var role_icon := btn.get_node_or_null("RoleIcon") as TextureRect
			if role_icon != null:
				role_icon.texture = _attack_role_icon(atk)
			var name_lbl := btn.get_node_or_null("CardMargin/CardVBox/TopRow/NameLabel") as Label
			if name_lbl != null:
				name_lbl.text = tr(atk.display_name)
			var summary_lbl := btn.get_node_or_null("CardMargin/CardVBox/SummaryLabel") as RichTextLabel
			if summary_lbl != null:
				summary_lbl.text = StatTheme.colorize_bbcode(_format_attack_summary(atk))

			btn.set_meta("_attack_data", atk)
			if btn is ShiftTooltipButton:
				(btn as ShiftTooltipButton).set_shift_tooltips(_format_attack_tooltip(atk, false), _format_attack_tooltip(atk, true))
			else:
				btn.tooltip_text = _format_attack_tooltip(atk, Input.is_key_pressed(KEY_SHIFT))
			btn.show()
		else:
			btn.hide()
	update_attack_uses(uses_remaining)

func update_attack_uses(uses_remaining: Array[int]) -> void:
	for i in range(mini(move_buttons.size(), current_attacks.size())):
		var atk := current_attacks[i]
		var btn := move_buttons[i]
		if atk == null:
			continue
		var uses_lbl := btn.get_node_or_null("CardMargin/CardVBox/TopRow/UsesLabel") as Label
		if atk.max_uses > 0:
			var left := uses_remaining[i] if i < uses_remaining.size() else 0
			if uses_lbl != null:
				uses_lbl.text = "%d/%d" % [left, atk.max_uses]
				uses_lbl.add_theme_color_override("font_color", Color(1.0, 0.35, 0.35, 1.0) if left <= 0 else Color(0.95, 0.85, 0.45, 0.95))
			btn.disabled = left <= 0
		else:
			if uses_lbl != null:
				uses_lbl.text = ""
			btn.disabled = false

func _on_attack_button_pressed() -> void:
	if controller != null and controller.phase == controller.Phase.CAMP:
		attack_pressed.emit()
		return
	if current_attacks.is_empty():
		attack_pressed.emit()
		return
	if AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	refresh_attack_cards()
	actions_row.hide()
	moves_container.show()
	if KeyboardNav.is_keyboard_mode():
		for btn in move_buttons:
			if btn.visible and not btn.disabled:
				btn.grab_focus()
				break

func _close_moves_menu() -> void:
	if moves_container != null:
		moves_container.hide()
	if actions_row != null:
		actions_row.show()
	if KeyboardNav.is_keyboard_mode() and attack_button != null and attack_button.is_visible_in_tree() and not attack_button.disabled:
		attack_button.grab_focus()

func _open_settings_menu() -> void:
	if _settings_ui == null:
		return
	_close_moves_menu()
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.close_panel()
	if AudioManager.has_method("play_pause"):
		AudioManager.play_pause()
	_settings_ui.show()
	if _settings_ui.has_node("Panel/VBox/Actions/Back"):
		_settings_ui.get_node("Panel/VBox/Actions/Back").grab_focus()

func _close_settings_menu() -> void:
	if _settings_ui == null:
		return
	if AudioManager.has_method("play_unpause"):
		AudioManager.play_unpause()
	_settings_ui.hide()
	if KeyboardNav.is_keyboard_mode() and attack_button != null and attack_button.is_visible_in_tree() and not attack_button.disabled:
		attack_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_SHIFT and not event.echo:
		for btn in move_buttons:
			if is_instance_valid(btn) and btn.visible:
				var a := btn.get_meta("_attack_data", null) as AttackData
				if a != null:
					btn.tooltip_text = _format_attack_tooltip(a, event.pressed)
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _elite_intro_overlay != null or _sacrifice_overlay != null:
		return
	if _settings_ui != null and _settings_ui.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_settings_menu()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel"):
		if inventory_panel != null and inventory_panel.visible:
			inventory_panel.close_panel()
			if item_button != null and item_button.is_visible_in_tree() and not item_button.disabled:
				item_button.grab_focus()
			get_viewport().set_input_as_handled()
		elif moves_container != null and moves_container.visible:
			if AudioManager.has_method("play_ui_cancel"):
				AudioManager.play_ui_cancel()
			_close_moves_menu()
			get_viewport().set_input_as_handled()
		elif log_container != null and log_container.visible:
			log_container.hide()
			get_viewport().set_input_as_handled()
		else:
			_open_settings_menu()
			get_viewport().set_input_as_handled()
		return

	var keycode: Key = event.keycode
	if keycode == KEY_H and history_button != null and history_button.is_visible_in_tree():
		_on_history_button_pressed()
		get_viewport().set_input_as_handled()
		return

	if (loot_panel != null and loot_panel.visible) or (level_up_panel != null and level_up_panel.visible):
		return

	if moves_container != null and moves_container.visible:
		var slot := -1
		match keycode:
			KEY_1: slot = 0
			KEY_2: slot = 1
			KEY_3: slot = 2
			KEY_4: slot = 3
		if slot >= 0 and slot < move_buttons.size():
			var mbtn := move_buttons[slot]
			if mbtn.visible and not mbtn.disabled:
				_on_move_button_pressed(slot)
				get_viewport().set_input_as_handled()
		return

	if inventory_panel != null and inventory_panel.visible:
		return

	match keycode:
		KEY_A:
			if attack_button != null and attack_button.is_visible_in_tree() and not attack_button.disabled:
				_on_attack_button_pressed()
				get_viewport().set_input_as_handled()
		KEY_I:
			if item_button != null and item_button.is_visible_in_tree() and not item_button.disabled:
				_on_item_button_pressed()
				get_viewport().set_input_as_handled()
		KEY_F:
			if escape_button != null and escape_button.is_visible_in_tree() and not escape_button.disabled:
				escape_pressed.emit()
				get_viewport().set_input_as_handled()

func _on_move_button_pressed(index: int) -> void:
	if AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	_close_moves_menu()
	attack_selected.emit(index)

func set_controller(value ) -> void:
	controller = value
	controller.turn_changed.connect(_on_turn_changed)
	controller.battle_finished.connect(_on_battle_finished)

func update_player_health(current: int, maximum: int) -> void:
	_last_player_hp = current
	_last_player_max_hp = maximum
	_refresh_player_hp_text()
	player_hp_bar.max_value = maximum
	var tween := create_tween()
	tween.tween_property(player_hp_bar, "value", current, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func update_player_shield(current_shield: int) -> void:
	_current_shield = maxi(0, current_shield)
	_refresh_player_hp_text()

func _refresh_player_hp_text() -> void:
	if _current_shield > 0:
		player_hp_label.text = tr("HP: %d/%d (+%d Escudo)") % [_last_player_hp, _last_player_max_hp, _current_shield]
	else:
		player_hp_label.text = "HP: %d/%d" % [_last_player_hp, _last_player_max_hp]

func update_enemy_health(current: int, maximum: int) -> void:
	enemy_hp_label.text = "HP: %d/%d" % [current, maximum]
	enemy_hp_bar.max_value = maximum
	var tween := create_tween()
	tween.tween_property(enemy_hp_bar, "value", current, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func log_str(message: String) -> void:
	log_label.append_text(StatTheme.colorize_bbcode(message) + "\n")
	log_label.scroll_to_line(log_label.get_line_count() - 1)

func log_damage(message: String) -> void:
	log_label.append_text("[color=#%s][shake rate=20.0 level=5 connected=1]" % StatTheme.HEX_STRENGTH + StatTheme.colorize_bbcode(message) + "[/shake][/color]\n")
	log_label.scroll_to_line(log_label.get_line_count() - 1)

func log_heal(message: String) -> void:
	log_label.append_text("[color=#%s][wave amp=20.0 freq=5.0 connected=1]" % StatTheme.HEX_AGILITY + StatTheme.colorize_bbcode(message) + "[/wave][/color]\n")
	log_label.scroll_to_line(log_label.get_line_count() - 1)



func _on_item_button_pressed() -> void:
	if inventory_panel == null:
		return
	if inventory_panel.visible:
		if inventory_panel.has_method("close_panel"):
			inventory_panel.close_panel()
		else:
			inventory_panel.hide()
		if KeyboardNav.is_keyboard_mode() and item_button != null and item_button.is_visible_in_tree() and not item_button.disabled:
			item_button.grab_focus()
		return
	if AudioManager.has_method("play_pause"):
		AudioManager.play_pause()
	inventory_panel.open_panel()

func _on_inventory_item_selected(item: ItemData) -> void:
	if inventory_panel.has_method("close_panel"):
		inventory_panel.close_panel()
	else:
		inventory_panel.hide()
	
	controller.use_item_from_inventory(item)
	


func _on_item_selected(id: int) -> void:
	controller.use_specific_item(id)

func show_loot_screen(item: ItemData) -> void:
	var tween = create_tween()
	current_loot = item
	var rarity_col := item.get_rarity_color()
	loot_label.text = tr("O inimigo dropou:\n%s") % item.get_display_title()
	loot_label.add_theme_color_override("font_color", rarity_col.lightened(0.12))
	loot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	loot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loot_label.custom_minimum_size = Vector2(380, 0)
	var loot_vbox := loot_label.get_parent()
	var icon_slot := loot_vbox.get_node_or_null("LootIconSlot") as PanelContainer
	if icon_slot != null:
		icon_slot.add_theme_stylebox_override("panel", KenneyUI.make_item_slot_style(rarity_col, true))
	var meta_row := loot_vbox.get_node_or_null("LootMetaRow") as HBoxContainer
	if meta_row == null:
		meta_row = HBoxContainer.new()
		meta_row.name = "LootMetaRow"
		meta_row.alignment = BoxContainer.ALIGNMENT_CENTER
		meta_row.add_theme_constant_override("separation", 8)
		loot_vbox.add_child(meta_row)
		loot_vbox.move_child(meta_row, loot_label.get_index() + 1)
	for child in meta_row.get_children():
		child.queue_free()
	meta_row.add_child(KenneyUI.make_meta_badge(item.get_slot_label().to_upper(), KenneyUI.COL_TEXT_MUTED))
	if item.has_rarity_and_dice():
		meta_row.add_child(KenneyUI.make_meta_badge(item.get_rarity_label().to_upper(), rarity_col))
		meta_row.add_child(KenneyUI.make_meta_badge("d%d" % item.get_dice_sides(), Color(0.84, 0.89, 0.96, 1.0)))
	var desc_rtl := loot_vbox.get_node_or_null("LootDescRich") as RichTextLabel
	if desc_rtl == null:
		desc_rtl = RichTextLabel.new()
		desc_rtl.name = "LootDescRich"
		desc_rtl.bbcode_enabled = true
		desc_rtl.fit_content = true
		desc_rtl.scroll_active = false
		desc_rtl.custom_minimum_size = Vector2(380, 0)
		desc_rtl.add_theme_font_size_override("normal_font_size", 18)
		desc_rtl.add_theme_color_override("default_color", Color(0.92, 0.93, 0.96, 1.0))
		loot_vbox.add_child(desc_rtl)
		loot_vbox.move_child(desc_rtl, meta_row.get_index() + 1)
	desc_rtl.text = "[center]%s[/center]" % StatTheme.colorize_bbcode(tr(item.description))
	if _loot_equip_button != null:
		_loot_equip_button.visible = item.is_equipment()
		if item.is_equipment():
			_loot_equip_button.text = tr("EQUIPAR (%s)") % item.get_slot_label().to_upper()
			KenneyUI.style_cta_button(_loot_equip_button, 20)
			KenneyUI.style_framed_button(backpack_button, 19, true)
		else:
			KenneyUI.style_cta_button(backpack_button, 20)
	
	backpack_button.disabled = not GameState.has_inventory_space()
	item_sprite.texture = item.icon
	item_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_sprite.custom_minimum_size = Vector2(88, 88)
	item_sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item_sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if backpack_button.disabled:
		backpack_button.text = tr("MOCHILA CHEIA!")
	else:
		backpack_button.text = tr("GUARDAR NA MOCHILA")
	
	sell_button.text = tr("VENDER (%d MOEDAS)") % max(1, item.cost/2)
	
	loot_panel.show()
	if _loot_equip_button != null and _loot_equip_button.visible:
		_loot_equip_button.grab_focus()
	elif not backpack_button.disabled:
		backpack_button.grab_focus()
	else:
		stash_button.grab_focus()
	
	item_sprite.pivot_offset = Vector2(44, 44)
	item_sprite.scale = Vector2.ZERO
	
	tween.tween_property(item_sprite, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _build_loot_equip_button() -> void:
	if _loot_equip_button != null or backpack_button == null:
		return
	var parent_vbox := backpack_button.get_parent()
	if parent_vbox == null:
		return
	_loot_equip_button = Button.new()
	_loot_equip_button.text = "EQUIPAR"
	_loot_equip_button.add_theme_stylebox_override("normal", STYLE_CONFIRM)
	_loot_equip_button.add_theme_stylebox_override("hover", STYLE_CONFIRM_HOVER)
	_loot_equip_button.add_theme_stylebox_override("pressed", STYLE_CONFIRM_HOVER)
	_loot_equip_button.pressed.connect(func(): _on_loot_chosen("equip"))
	parent_vbox.add_child(_loot_equip_button)
	parent_vbox.move_child(_loot_equip_button, backpack_button.get_index())
	_loot_equip_button.hide()

func _build_equipped_traits_hud() -> void:
	if _traits_hud_box != null:
		return
	_traits_hud_box = VBoxContainer.new()
	_traits_hud_box.position = Vector2(20, 62)
	_traits_hud_box.add_theme_constant_override("separation", 6)
	add_child(_traits_hud_box)
	update_equipped_traits(GameState.equipped_items)

func update_equipped_traits(equipped: Dictionary) -> void:
	if _traits_hud_box == null:
		return
	for child in _traits_hud_box.get_children():
		child.queue_free()
	var slot_short := {"defense": "DEF", "attack": "ATQ", "special": "ESP"}
	for slot in GameState.EQUIPMENT_SLOTS:
		var item: ItemData = equipped.get(slot, null)
		var pill := PanelContainer.new()
		pill.custom_minimum_size = Vector2(42, 42)
		var empty_slot_color := StatTheme.COLOR_DEFENSE if slot == "defense" else (StatTheme.COLOR_STRENGTH if slot == "attack" else StatTheme.COLOR_FAITH)
		var slot_tint := item.get_rarity_color() if item != null else Color(empty_slot_color.r, empty_slot_color.g, empty_slot_color.b, 0.78)
		var pad := KenneyUI.apply_ornate_panel(
			pill,
			KenneyUI.TEX_BORDER_011 if item != null else KenneyUI.TEX_BORDER_007,
			slot_tint,
			Color(0.035, 0.048, 0.068, 0.88),
			5,
			5
		)
		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		pad.add_child(inner)
		if item != null:
			var tex := TextureRect.new()
			tex.texture = item.icon
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.custom_minimum_size = Vector2(24, 24)
			inner.add_child(tex)
			pill.tooltip_text = tr("%s\n(Traço de %s — pode ser sacrificado ao chegar a 0 HP)") % [item.get_full_tooltip(), item.get_slot_label()]
		else:
			var lbl := Label.new()
			lbl.text = tr(slot_short[slot])
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", empty_slot_color.lightened(0.15))
			inner.add_child(lbl)
			pill.tooltip_text = tr("Slot de %s vazio") % tr(slot_short[slot])
		_traits_hud_box.add_child(pill)

func show_sacrifice_modal(equipped: Array[ItemData], max_hp: int) -> void:
	hide_sacrifice_modal()
	_close_moves_menu()
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.close_panel()
	var overlay := ColorRect.new()
	overlay.name = "SacrificeModal"
	overlay.color = Color(0.03, 0.02, 0.04, 0.78)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_sacrifice_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540, 0)
	panel.theme = preload("res://Scenes/ui/adventure_theme.tres")
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.12, 0.96)
	sb.border_width_left = 3
	sb.border_width_right = 3
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.border_color = Color(0.95, 0.68, 0.22, 1.0)
	sb.corner_radius_top_left = StatTheme.RADIUS_DEFAULT
	sb.corner_radius_top_right = StatTheme.RADIUS_DEFAULT
	sb.corner_radius_bottom_left = StatTheme.RADIUS_DEFAULT
	sb.corner_radius_bottom_right = StatTheme.RADIUS_DEFAULT
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 20
	sb.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "ÚLTIMO SUSPIRO — SACRIFICAR UM TRAÇO?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_SUBTITLE)
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25, 1.0))
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Sua vida chegou a 0! Escolha um item equipado para DESTRUIR permanentemente e voltar ao combate, ou aceite a derrota."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	var first_btn: Button = null
	for item in equipped:
		if item == null:
			continue
		var base_heal := maxi(1, roundi(float(max_hp) * item.get_sacrifice_heal_ratio()))
		var sides := item.get_dice_sides()
		var dice_txt := "2×(1d%d)" % sides if item.special_effect_id == &"pacoquita" else "1d%d" % sides
		var btn := Button.new()
		btn.text = tr("Sacrificar %s [%s | %s]\nRecupera %d + %s HP") % [tr(item.item_name), item.get_slot_label(), item.get_rarity_label(), base_heal, dice_txt]
		btn.icon = item.icon
		btn.expand_icon = true
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_constant_override("icon_max_width", 36)
		btn.add_theme_color_override("font_color", item.get_rarity_color())
		btn.pressed.connect(func():
			if AudioManager.has_method("play_ui_choose"):
				AudioManager.play_ui_choose()
			if controller != null and controller.has_method("resolve_sacrifice"):
				controller.resolve_sacrifice(item.item_type)
		)
		vbox.add_child(btn)
		if first_btn == null:
			first_btn = btn

	var give_up := Button.new()
	give_up.text = "ACEITAR DERROTA (Perder personagem, mochila e equipamentos)"
	give_up.custom_minimum_size = Vector2(0, 42)
	give_up.add_theme_stylebox_override("normal", STYLE_QUIT)
	give_up.add_theme_stylebox_override("hover", STYLE_QUIT_HOVER)
	give_up.add_theme_stylebox_override("pressed", STYLE_QUIT_HOVER)
	give_up.pressed.connect(func():
		if AudioManager.has_method("play_ui_cancel"):
			AudioManager.play_ui_cancel()
		if controller != null and controller.has_method("resolve_sacrifice"):
			controller.resolve_sacrifice("")
	)
	vbox.add_child(give_up)
	if first_btn != null:
		first_btn.grab_focus()
	else:
		give_up.grab_focus()


func hide_game_over_modal() -> void:
	if is_instance_valid(_game_over_overlay):
		_game_over_overlay.queue_free()
	_game_over_overlay = null


func show_game_over_modal(summary: Dictionary) -> void:
	hide_game_over_modal()
	hide_sacrifice_modal()
	_close_moves_menu()
	if inventory_panel != null and inventory_panel.visible:
		inventory_panel.close_panel()

	var overlay := ColorRect.new()
	overlay.name = "GameOverModal"
	overlay.color = Color(0.02, 0.01, 0.04, 0.86)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.modulate.a = 0.0
	add_child(overlay)
	_game_over_overlay = overlay

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 0)
	panel.theme = preload("res://Scenes/ui/adventure_theme.tres")
	center.add_child(panel)
	var panel_pad := KenneyUI.apply_ornate_panel(panel, KenneyUI.TEX_BORDER_024, KenneyUI.COL_BORDER_SUBTLE, KenneyUI.COL_BG_DEEP, 32, 26)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel_pad.add_child(vbox)

	var title := Label.new()
	title.text = tr("FIM DE JOGO")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_SUBTITLE)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.92, 0.44, 0.38, 1.0))
	vbox.add_child(title)

	var hero_class := tr(str(summary.get("class_name", "Herói")))
	var hero_level := int(summary.get("level", 1))
	var victories := int(summary.get("victories", 0))
	var stats_lbl := Label.new()
	stats_lbl.name = "HeroSummaryLabel"
	stats_lbl.text = tr("%s — Nível %d  •  %d vitórias") % [hero_class, hero_level, victories]
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_font_size_override("font_size", 18)
	stats_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.72, 1.0))
	vbox.add_child(stats_lbl)
	vbox.add_child(HSeparator.new())

	var sacrificed_items: Array = summary.get("sacrificed_items", [])
	var lost_items: Array = summary.get("lost_items", [])
	vbox.add_child(_build_game_over_item_section(tr("TRAÇOS SACRIFICADOS"), sacrificed_items, Color(0.96, 0.84, 0.50, 1.0)))
	vbox.add_child(_build_game_over_item_section(tr("ITENS PERDIDOS"), lost_items, Color(0.90, 0.54, 0.48, 1.0)))
	vbox.add_child(HSeparator.new())

	var note := Label.new()
	note.text = tr("Seus itens no Baú e moedas foram preservados.")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", Color(0.75, 0.82, 0.88, 0.85))
	vbox.add_child(note)

	var return_btn := Button.new()
	return_btn.name = "ReturnToMenuButton"
	return_btn.text = tr("VOLTAR AO MENU")
	return_btn.custom_minimum_size = Vector2(0, 50)
	KenneyUI.style_cta_button(return_btn, 20)
	return_btn.pressed.connect(func():
		return_btn.disabled = true
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.play_ui_click()
		if controller != null and controller.has_method("return_to_menu_from_defeat"):
			controller.return_to_menu_from_defeat()
		elif controller != null and controller.has_method("player_escape"):
			controller.player_escape()
	)
	vbox.add_child(return_btn)
	return_btn.grab_focus()

	var tw := create_tween()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _build_game_over_item_section(section_title: String, items: Array, title_color: Color) -> VBoxContainer:
	var sec := VBoxContainer.new()
	sec.add_theme_constant_override("separation", 6)

	var header := Label.new()
	header.text = "%s (%d)" % [section_title, items.size()]
	header.add_theme_font_size_override("font_size", 13)
	header.add_theme_color_override("font_color", title_color)
	sec.add_child(header)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	sec.add_child(flow)

	if items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = tr("Nenhum")
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", Color(0.60, 0.62, 0.68, 0.85))
		flow.add_child(empty_lbl)
		return sec

	for raw_item in items:
		var item := raw_item as ItemData
		if item == null:
			continue
		var chip := PanelContainer.new()
		var chip_sb := StyleBoxFlat.new()
		chip_sb.bg_color = Color(0.055, 0.075, 0.105, 0.92)
		chip_sb.border_width_left = 3
		chip_sb.border_width_top = 1
		chip_sb.border_width_right = 1
		chip_sb.border_width_bottom = 1
		chip_sb.border_color = item.get_rarity_color()
		chip_sb.corner_radius_top_left = 1
		chip_sb.corner_radius_top_right = 1
		chip_sb.corner_radius_bottom_left = 1
		chip_sb.corner_radius_bottom_right = 1
		chip_sb.content_margin_left = 8
		chip_sb.content_margin_right = 10
		chip_sb.content_margin_top = 4
		chip_sb.content_margin_bottom = 4
		chip.add_theme_stylebox_override("panel", chip_sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		chip.add_child(row)

		if item.icon != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = item.icon
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.custom_minimum_size = Vector2(22, 22)
			row.add_child(icon_rect)

		var lbl := Label.new()
		lbl.text = tr(item.item_name)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", item.get_rarity_color())
		row.add_child(lbl)

		flow.add_child(chip)

	return sec

func hide_sacrifice_modal() -> void:
	if is_instance_valid(_sacrifice_overlay):
		_sacrifice_overlay.queue_free()
	_sacrifice_overlay = null


func _on_loot_chosen(decision: String) -> void:
	loot_panel.hide()
	if decision == "sell":
		AudioManager.play_buy_sell()
	elif decision == "equip":
		AudioManager.play_equip()
	else:
		AudioManager.play_ui_choose()
	loot_decision_made.emit(decision, current_loot)

func _on_turn_changed(current_turn: String) -> void:
	var is_player_turn := current_turn == "player"
	if not is_player_turn:
		_close_moves_menu()
	attack_button.disabled = not is_player_turn
	item_button.disabled = not is_player_turn
	escape_button.disabled = not is_player_turn
	title_label.text = tr("Sua vez") if is_player_turn else tr("Turno do inimigo")
	if KeyboardNav.is_keyboard_mode() and is_player_turn and attack_button.is_visible_in_tree():
		attack_button.grab_focus()

func _on_battle_finished(player_won: bool) -> void:
	_close_moves_menu()
	attack_button.disabled = true
	item_button.disabled = true
	escape_button.disabled = false
	escape_button.text = "MENU"
	if player_won:
		title_label.text = "Expedição encerrada"
		log_str("Você sobreviveu. Clique em MENU para retornar ao lobby.")
	else:
		title_label.text = "Derrota!"
		log_str("Permadeath. A run terminou. Clique em MENU para sair.")


func set_turn_text(text: String) -> void:
	title_label.text = text

func set_player_bar_position(screen_pos: Vector2) -> void:
	var bar_size: Vector2 = player_hp_bar.size
	var bar_pos := Vector2(screen_pos.x - bar_size.x * 0.5, screen_pos.y - bar_size.y + 18.0)
	player_hp_bar.global_position = bar_pos
	if progress_label != null:
		var lbl_size: Vector2 = progress_label.get_combined_minimum_size()
		progress_label.global_position = Vector2(
			screen_pos.x - lbl_size.x * 0.5,
			bar_pos.y - lbl_size.y - 3.0
		)
	if xp_bar != null:
		xp_bar.size.x = bar_size.x
		xp_bar.global_position = Vector2(
			bar_pos.x,
			bar_pos.y + bar_size.y + 3.0
		)

func set_player_bar_visible(is_visible: bool) -> void:
	player_hp_bar.visible = is_visible
	if progress_label != null:
		progress_label.visible = is_visible
	if xp_bar != null:
		xp_bar.visible = is_visible

func set_enemy_bar_position(screen_pos: Vector2) -> void:
	var bar_size: Vector2 = enemy_hp_bar.size
	var bar_pos := Vector2(screen_pos.x - bar_size.x * 0.5, screen_pos.y - bar_size.y + 18.0)
	enemy_hp_bar.global_position = bar_pos
	if enemy_info_label != null:
		var lbl_size: Vector2 = enemy_info_label.get_combined_minimum_size()
		enemy_info_label.global_position = Vector2(
			screen_pos.x - lbl_size.x * 0.5,
			bar_pos.y - lbl_size.y - 3.0
		)
		if elite_mechanic_label != null and not elite_mechanic_label.text.is_empty():
			var mech_size: Vector2 = elite_mechanic_label.get_combined_minimum_size()
			elite_mechanic_label.global_position = Vector2(
				screen_pos.x - mech_size.x * 0.5,
				enemy_info_label.global_position.y - mech_size.y - 2.0
			)

func set_enemy_bar_visible(is_visible: bool) -> void:
	enemy_hp_bar.visible = is_visible
	if enemy_info_label != null:
		enemy_info_label.visible = is_visible
	if elite_mechanic_label != null:
		elite_mechanic_label.visible = is_visible and not elite_mechanic_label.text.is_empty()

func set_elite_mechanic_hint(hint_text: String, accent: Color = Color(1.0, 0.85, 0.36, 1.0)) -> void:
	if elite_mechanic_label == null:
		return
	elite_mechanic_label.text = hint_text
	elite_mechanic_label.add_theme_color_override("font_color", accent)
	elite_mechanic_label.visible = enemy_hp_bar.visible and not hint_text.is_empty()

func set_enemy_info(enemy_name: String, enemy_level: int, is_elite: bool = false) -> void:
	if enemy_info_label == null:
		return
	var prefix: String = "ELITE " if is_elite else ""
	enemy_info_label.text = tr("%s%s - Nv. %d") % [prefix, tr(enemy_name), maxi(1, enemy_level)]
	if is_elite:
		enemy_info_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36, 1.0))
	else:
		enemy_info_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9, 1.0))

func show_level_up(growth: Dictionary) -> void:
	loot_panel.hide()
	inventory_panel.close_panel()
	await level_up_panel.present(growth)

func show_learn_attack(new_attack: AttackData, current_attacks: Array[AttackData]) -> int:
	if new_attack == null:
		return -1
	_close_moves_menu()
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.05, 0.72)
	overlay.theme = preload("res://Scenes/ui/adventure_theme.tres")
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var header := Label.new()
	header.text = "NOVO GOLPE DISPONÍVEL"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 24)
	vbox.add_child(header)

	var info_box := PanelContainer.new()
	vbox.add_child(info_box)
	var info_v := VBoxContainer.new()
	info_v.add_theme_constant_override("separation", 4)
	info_box.add_child(info_v)

	var name_lbl := Label.new()
	name_lbl.text = tr(new_attack.display_name)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.42, 1))
	info_v.add_child(name_lbl)

	var desc_lbl := Label.new()
	var uses_text := tr("Ilimitado") if new_attack.max_uses <= 0 else tr("%d usos") % new_attack.max_uses
	desc_lbl.text = tr("%s\nPrecisão: %d%% | %s") % [tr(new_attack.description), new_attack.accuracy, uses_text]
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_v.add_child(desc_lbl)

	var prompt := Label.new()
	prompt.text = "Escolha qual golpe substituir:"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(prompt)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	for i in range(mini(4, current_attacks.size())):
		var old_atk := current_attacks[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(240, 46)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = tr("Substituir: %s") % (tr(old_atk.display_name) if old_atk != null else tr("Vazio"))
		if old_atk != null:
			btn.tooltip_text = tr(old_atk.description)
		btn.add_theme_stylebox_override("normal", STYLE_CONFIRM)
		btn.add_theme_stylebox_override("hover", STYLE_CONFIRM_HOVER)
		btn.add_theme_stylebox_override("pressed", STYLE_CONFIRM_HOVER)
		btn.pressed.connect(func():
			if AudioManager.has_method("play_ui_choose"):
				AudioManager.play_ui_choose()
			_learn_attack_decided.emit(i))
		grid.add_child(btn)

	var skip_btn := Button.new()
	skip_btn.custom_minimum_size = Vector2(240, 44)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.text = "Manter golpes atuais"
	skip_btn.add_theme_stylebox_override("normal", STYLE_QUIT)
	skip_btn.add_theme_stylebox_override("hover", STYLE_QUIT_HOVER)
	skip_btn.add_theme_stylebox_override("pressed", STYLE_QUIT_HOVER)
	skip_btn.pressed.connect(func():
		if AudioManager.has_method("play_ui_cancel"):
			AudioManager.play_ui_cancel()
		_learn_attack_decided.emit(-1))
	vbox.add_child(skip_btn)
	if grid.get_child_count() > 0 and grid.get_child(0) is Control:
		(grid.get_child(0) as Control).grab_focus()
	else:
		skip_btn.grab_focus()

	var chosen: int = await _learn_attack_decided
	overlay.queue_free()
	return chosen

func _build_player_progress_hud() -> void:
	var insert_idx: int = inventory_panel.get_index() if inventory_panel != null else get_child_count()

	progress_box = VBoxContainer.new()
	progress_box.position = Vector2(24, 22)
	progress_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_box.theme = preload("res://Scenes/ui/adventure_theme.tres")
	add_child(progress_box)
	move_child(progress_box, insert_idx)

	var coin_row := HBoxContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_theme_constant_override("separation", 6)
	progress_box.add_child(coin_row)

	var coin_tex := TextureRect.new()
	coin_tex.texture = COIN_ICON
	coin_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_tex.custom_minimum_size = Vector2(20, 20)
	coin_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_child(coin_tex)

	coin_counter_label = Label.new()
	coin_counter_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_counter_label.add_theme_font_size_override("font_size", 18)
	coin_counter_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38, 1.0))
	coin_counter_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	coin_counter_label.add_theme_constant_override("outline_size", 4)
	coin_row.add_child(coin_counter_label)

	progress_label = Label.new()
	progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress_label.theme = preload("res://Scenes/ui/adventure_theme.tres")
	progress_label.add_theme_font_override("font", FONT_SUBTITLE)
	progress_label.add_theme_font_size_override("font_size", 17)
	progress_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9, 1.0))
	progress_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	progress_label.add_theme_constant_override("outline_size", 4)
	progress_label.visible = false
	add_child(progress_label)
	move_child(progress_label, inventory_panel.get_index())

	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(180, 8)
	xp_bar.size = Vector2(180, 8)
	xp_bar.show_percentage = false
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var xp_bg := StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.14, 0.18, 0.25, 0.58)
	xp_bg.border_width_left = 1
	xp_bg.border_width_top = 1
	xp_bg.border_width_right = 1
	xp_bg.border_width_bottom = 1
	xp_bg.border_color = Color(1.0, 1.0, 1.0, 0.22)
	xp_bg.corner_radius_top_left = 4
	xp_bg.corner_radius_top_right = 4
	xp_bg.corner_radius_bottom_right = 4
	xp_bg.corner_radius_bottom_left = 4
	var xp_fill := StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.24, 0.58, 0.78, 0.9)
	xp_fill.corner_radius_top_left = 3
	xp_fill.corner_radius_top_right = 3
	xp_fill.corner_radius_bottom_right = 3
	xp_fill.corner_radius_bottom_left = 3
	xp_bar.add_theme_stylebox_override("background", xp_bg)
	xp_bar.add_theme_stylebox_override("fill", xp_fill)
	xp_bar.visible = false
	add_child(xp_bar)
	move_child(xp_bar, inventory_panel.get_index())

func _build_enemy_info_label() -> void:
	enemy_info_label = Label.new()
	enemy_info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_info_label.theme = preload("res://Scenes/ui/adventure_theme.tres")
	enemy_info_label.add_theme_font_override("font", FONT_SUBTITLE)
	enemy_info_label.add_theme_font_size_override("font_size", 17)
	enemy_info_label.add_theme_color_override("font_color", Color(0.97, 0.95, 0.9, 1.0))
	enemy_info_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	enemy_info_label.add_theme_constant_override("outline_size", 4)
	enemy_info_label.visible = false
	add_child(enemy_info_label)
	if inventory_panel != null:
		move_child(enemy_info_label, inventory_panel.get_index())

	elite_mechanic_label = Label.new()
	elite_mechanic_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	elite_mechanic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elite_mechanic_label.theme = preload("res://Scenes/ui/adventure_theme.tres")
	elite_mechanic_label.add_theme_font_size_override("font_size", 16)
	elite_mechanic_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.36, 1.0))
	elite_mechanic_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08, 0.95))
	elite_mechanic_label.add_theme_constant_override("outline_size", 4)
	elite_mechanic_label.visible = false
	add_child(elite_mechanic_label)
	if inventory_panel != null:
		move_child(elite_mechanic_label, inventory_panel.get_index())

func _update_progress(animate: bool = true) -> void:
	var req_xp: int = maxi(1, GameState.get_xp_required())
	progress_label.text = tr("Nv. %d  |  XP %d/%d") % [GameState.current_level, GameState.current_xp, req_xp]
	if xp_bar != null:
		xp_bar.max_value = req_xp
		if animate and is_inside_tree():
			var tw: Tween = create_tween()
			tw.tween_property(xp_bar, "value", float(GameState.current_xp), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			xp_bar.value = float(GameState.current_xp)

func update_coin_counter(pulse: bool = true) -> void:
	if coin_counter_label == null:
		return
	var total_coins: int = SaveManager.get_coins() if SaveManager != null else 0
	coin_counter_label.text = tr("%d moedas") % total_coins
	if pulse and is_inside_tree():
		coin_counter_label.pivot_offset = coin_counter_label.size * 0.5
		coin_counter_label.scale = Vector2(1.25, 1.25)
		var tw: Tween = create_tween()
		tw.tween_property(coin_counter_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func show_coin_drop(amount: int, screen_pos: Vector2) -> void:
	if amount <= 0:
		return
	update_coin_counter(true)
	_spawn_floating_drop(COIN_ICON, "+%d" % amount, Color(1.0, 0.9, 0.45, 1.0), screen_pos)

func _spawn_floating_drop(icon_tex: Texture2D, value_text: String, text_color: Color, screen_pos: Vector2) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.z_index = 40
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)

	var icon := TextureRect.new()
	icon.texture = icon_tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.custom_minimum_size = Vector2(28, 28)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var lbl := Label.new()
	lbl.text = value_text
	lbl.theme = preload("res://Scenes/ui/adventure_theme.tres")
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", text_color)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	row.add_child(lbl)

	add_child(row)
	var row_size: Vector2 = row.get_combined_minimum_size()
	var vp_size: Vector2 = get_viewport_rect().size
	var target_pos: Vector2 = screen_pos if screen_pos != Vector2.ZERO else Vector2(vp_size.x * 0.5, vp_size.y * 0.42)
	var pos := Vector2(
		clampf(target_pos.x - row_size.x * 0.5, 24.0, maxf(24.0, vp_size.x - row_size.x - 24.0)),
		clampf(target_pos.y - row_size.y - 12.0, 72.0, maxf(72.0, vp_size.y - row_size.y - 140.0))
	)
	row.global_position = pos
	row.pivot_offset = row_size * 0.5
	row.scale = Vector2(0.7, 0.7)

	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(row, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(row, "global_position:y", pos.y - 42.0, 1.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(row, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.finished.connect(row.queue_free)

func show_achievement_toast(achievement: AchievementData) -> void:
	if achievement == null:
		return
	if AudioManager.has_method("play_ui_choose"):
		AudioManager.play_ui_choose()
	var toast := PanelContainer.new()
	toast.theme = preload("res://Scenes/ui/adventure_theme.tres")
	var style := StyleBoxFlat.new()
	style.content_margin_left = 16.0
	style.content_margin_top = 10.0
	style.content_margin_right = 16.0
	style.content_margin_bottom = 10.0
	style.bg_color = Color(0.14, 0.2, 0.12, 0.96)
	style.border_color = Color(0.98, 0.82, 0.32, 1.0)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_right = 8
	style.corner_radius_bottom_left = 8
	toast.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	toast.add_child(vbox)

	var header := Label.new()
	header.text = "CONQUISTA DESBLOQUEADA"
	header.add_theme_font_size_override("font_size", 12)
	header.add_theme_color_override("font_color", Color(0.55, 1.0, 0.62, 1.0))
	vbox.add_child(header)

	var name_lbl := Label.new()
	name_lbl.text = tr(achievement.title)
	name_lbl.add_theme_font_override("font", FONT_SUBTITLE)
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.48, 1.0))
	vbox.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = tr(achievement.description)
	desc_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(desc_lbl)

	toast.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast.offset_left = -360
	toast.offset_right = -24
	toast.offset_top = 24
	toast.offset_bottom = 110
	toast.modulate.a = 0.0
	add_child(toast)

	var tween := create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.25)
	tween.tween_interval(2.8)
	tween.tween_property(toast, "modulate:a", 0.0, 0.45)
	tween.finished.connect(toast.queue_free)

func begin_elite_intro(enemy_data: EnemyData) -> void:
	end_elite_intro()
	_close_moves_menu()
	if has_node("MarginContainer"):
		$MarginContainer.hide()
	if progress_box != null:
		progress_box.hide()
	if player_status_panel != null:
		player_status_panel.hide()
	if enemy_status_panel != null:
		enemy_status_panel.hide()
	set_player_bar_visible(false)
	set_enemy_bar_visible(false)

	var accent: Color = enemy_data.elite_theme_color if enemy_data != null else Color(1.0, 0.72, 0.25, 1.0)
	var enemy_name: String = tr(enemy_data.display_name).to_upper() if enemy_data != null else "ELITE"
	var epithet: String = tr(enemy_data.elite_epithet) if (enemy_data != null and not enemy_data.elite_epithet.is_empty()) else tr("Inimigo de Elite")

	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.theme = preload("res://Scenes/ui/adventure_theme.tres")
	add_child(overlay)
	_elite_intro_overlay = overlay

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.02, 0.02, 0.04, 0.96)
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 0.0
	overlay.add_child(top_bar)

	var bottom_bar := ColorRect.new()
	bottom_bar.color = Color(0.02, 0.02, 0.04, 0.96)
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_top = 0.0
	overlay.add_child(bottom_bar)

	var banner := PanelContainer.new()
	banner.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	banner.offset_left = -310.0
	banner.offset_right = 310.0
	banner.offset_top = -196.0
	banner.offset_bottom = -88.0
	banner.modulate.a = 0.0
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.05, 0.05, 0.09, 0.88)
	b_style.border_color = accent
	b_style.border_width_left = 4
	b_style.border_width_right = 4
	b_style.border_width_top = 2
	b_style.border_width_bottom = 2
	b_style.corner_radius_top_left = 6
	b_style.corner_radius_top_right = 6
	b_style.corner_radius_bottom_right = 6
	b_style.corner_radius_bottom_left = 6
	b_style.content_margin_left = 24.0
	b_style.content_margin_right = 24.0
	b_style.content_margin_top = 12.0
	b_style.content_margin_bottom = 12.0
	banner.add_theme_stylebox_override("panel", b_style)
	overlay.add_child(banner)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 4)
	banner.add_child(vbox)

	var tag_lbl := Label.new()
	tag_lbl.text = "INIMIGO ELITE"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 13)
	tag_lbl.add_theme_color_override("font_color", accent)
	vbox.add_child(tag_lbl)

	var name_lbl := Label.new()
	name_lbl.text = enemy_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", FONT_SUBTITLE)
	name_lbl.add_theme_font_size_override("font_size", 34)
	name_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92, 1.0))
	name_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 1.0))
	name_lbl.add_theme_constant_override("outline_size", 5)
	vbox.add_child(name_lbl)

	var line := ColorRect.new()
	line.color = accent
	line.custom_minimum_size = Vector2(220, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(line)

	var ep_lbl := Label.new()
	ep_lbl.text = epithet
	ep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ep_lbl.add_theme_font_size_override("font_size", 16)
	ep_lbl.add_theme_color_override("font_color", accent.lightened(0.28))
	vbox.add_child(ep_lbl)

	var prompt_lbl := Label.new()
	prompt_lbl.name = "ContinuePrompt"
	prompt_lbl.text = "Clique ou pressione Espaço para iniciar a batalha"
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_lbl.offset_left = -280.0
	prompt_lbl.offset_right = 280.0
	prompt_lbl.offset_top = -48.0
	prompt_lbl.offset_bottom = -18.0
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_size_override("font_size", 15)
	prompt_lbl.add_theme_color_override("font_color", Color(0.98, 0.93, 0.72, 1.0))
	prompt_lbl.modulate.a = 0.0
	overlay.add_child(prompt_lbl)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(top_bar, "offset_bottom", 80.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(bottom_bar, "offset_top", -80.0, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "modulate:a", 1.0, 0.55).set_delay(0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func show_elite_intro_confirm_prompt() -> void:
	if not is_instance_valid(_elite_intro_overlay):
		return
	var prompt := _elite_intro_overlay.get_node_or_null("ContinuePrompt") as Label
	if prompt == null:
		return
	if _elite_intro_prompt_tween != null and _elite_intro_prompt_tween.is_valid():
		_elite_intro_prompt_tween.kill()
	var tw := prompt.create_tween().set_loops()
	tw.tween_property(prompt, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(prompt, "modulate:a", 0.35, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_elite_intro_prompt_tween = tw

func end_elite_intro() -> void:
	if _elite_intro_prompt_tween != null and _elite_intro_prompt_tween.is_valid():
		_elite_intro_prompt_tween.kill()
	_elite_intro_prompt_tween = null
	if is_instance_valid(_elite_intro_overlay):
		_elite_intro_overlay.queue_free()
	_elite_intro_overlay = null
	if has_node("MarginContainer"):
		$MarginContainer.show()
	if progress_box != null:
		progress_box.show()

func show_enemy_action_banner(enemy_name: String, attack_name: String) -> void:
	var lbl := Label.new()
	lbl.text = tr("%s usou %s") % [tr(enemy_name), tr(attack_name)]
	lbl.theme = preload("res://Scenes/ui/adventure_theme.tres")
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT_SUBTITLE)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.82, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl.offset_left = -260.0
	lbl.offset_right = 260.0
	lbl.offset_top = 116.0
	lbl.offset_bottom = 148.0
	lbl.modulate.a = 0.0
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.16)
	tw.tween_property(lbl, "offset_top", 106.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.25)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.3)
	tw.finished.connect(lbl.queue_free)

func show_backpack_drop_toast(_new_limit: int, screen_pos: Vector2 = Vector2.ZERO) -> void:
	var offset_pos: Vector2 = (screen_pos + Vector2(0.0, -34.0)) if screen_pos != Vector2.ZERO else Vector2.ZERO
	_spawn_floating_drop(preload("res://Assets/Images/UI/backpack.png"), "+1", Color(0.62, 1.0, 0.72, 1.0), offset_pos)
