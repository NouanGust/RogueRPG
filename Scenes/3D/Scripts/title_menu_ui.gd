extends Control

const KenneyUI = preload("res://Scripts/ui/kenney_ui.gd")

signal play_now_requested
signal new_game_requested
signal load_game_requested
signal config_requested

var play_now_button: Button
var language_button: Button


func _ready() -> void:
	var buttons_vbox := $MarginContainer/ButtonsVBox as VBoxContainer
	var new_game_btn := buttons_vbox.get_node_or_null("NewGameButton") as Button
	var load_game_btn := buttons_vbox.get_node_or_null("LoadGameButton") as Button
	var settings_btn := buttons_vbox.get_node_or_null("SettingsButton") as Button
	var quit_btn := buttons_vbox.get_node_or_null("QuitButton") as Button

	buttons_vbox.custom_minimum_size = Vector2(360, 0)
	buttons_vbox.add_theme_constant_override("separation", 12)

	# 0) Clean header banner with Kenney fade dividers
	var old_title := get_node_or_null("MarginContainer/VBoxContainer/TitleLabel") as Control
	if old_title != null:
		old_title.hide()
	if get_node_or_null("TitleBanner") == null:
		var banner := KenneyUI.build_location_banner(tr("RPG TÁTICO DE TURNOS"), "Rogui ErriPêGê", 680.0, 44)
		banner.name = "TitleBanner"
		banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
		banner.offset_left = -340
		banner.offset_right = 340
		banner.offset_top = 42
		banner.offset_bottom = 132
		add_child(banner)

	# 1) Primary CTA: PLAY NOW / JOGAR AGORA
	play_now_button = buttons_vbox.get_node_or_null("PlayNowButton") as Button
	if play_now_button == null:
		play_now_button = Button.new()
		play_now_button.name = "PlayNowButton"
		play_now_button.text = "JOGAR AGORA"
		play_now_button.custom_minimum_size = Vector2(0, 58)
		play_now_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		KenneyUI.style_cta_button(play_now_button, 24)
		buttons_vbox.add_child(play_now_button)
		buttons_vbox.move_child(play_now_button, 0)

	# 2) Secondary row: NEW GAME | LOAD GAME (compact 2-column row, framed buttons)
	var profile_row := HBoxContainer.new()
	profile_row.name = "ProfileRow"
	profile_row.add_theme_constant_override("separation", 10)
	buttons_vbox.add_child(profile_row)
	for btn in [new_game_btn, load_game_btn]:
		if btn != null:
			btn.reparent(profile_row, false)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 48)
			KenneyUI.style_framed_button(btn, 19, true)

	# 3) Utility row: SETTINGS | QUIT (framed subtle buttons; QUIT hidden on Web)
	var utility_row := HBoxContainer.new()
	utility_row.name = "UtilityRow"
	utility_row.add_theme_constant_override("separation", 10)
	buttons_vbox.add_child(utility_row)
	for btn in [settings_btn, quit_btn]:
		if btn != null:
			btn.reparent(utility_row, false)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 46)
			KenneyUI.style_framed_button(btn, 18, false)
	if settings_btn != null:
		settings_btn.icon = preload("res://Assets/2D/Itens/Separated Files/64x64/fc2.png")
		settings_btn.expand_icon = true
		settings_btn.add_theme_constant_override("icon_max_width", 22)
	if quit_btn != null:
		quit_btn.icon = preload("res://Assets/2D/Itens/Separated Files/64x64/fc3.png")
		quit_btn.expand_icon = true
		quit_btn.add_theme_constant_override("icon_max_width", 22)

	if quit_btn != null and OS.has_feature("web"):
		quit_btn.hide()

	play_now_button.pressed.connect(func(): play_now_requested.emit())
	if new_game_btn != null:
		new_game_btn.pressed.connect(func(): new_game_requested.emit())
	if load_game_btn != null:
		load_game_btn.pressed.connect(func(): load_game_requested.emit())
	if settings_btn != null:
		settings_btn.pressed.connect(func(): config_requested.emit())
	if quit_btn != null:
		quit_btn.pressed.connect(func(): get_tree().quit())

	# 4) Sleek Language Pill in Top-Right corner (keeps main menu clean)
	_build_language_pill()
	if LocalizationManager != null:
		LocalizationManager.language_changed.connect(func(_loc: String): _refresh_language_button())
	_refresh_language_button()


func _build_language_pill() -> void:
	language_button = get_node_or_null("LanguageToggleButton") as Button
	if language_button == null:
		language_button = Button.new()
		language_button.name = "LanguageToggleButton"
		language_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		language_button.offset_left = -152.0
		language_button.offset_right = -24.0
		language_button.offset_top = 20.0
		language_button.offset_bottom = 56.0
		KenneyUI.style_framed_button(language_button, 14, false)
		add_child(language_button)
	language_button.pressed.connect(_on_language_button_pressed)


func _on_language_button_pressed() -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.play_ui_click()
	if LocalizationManager != null:
		LocalizationManager.toggle_language()


func _refresh_language_button() -> void:
	if language_button == null or LocalizationManager == null:
		return
	var is_pt := LocalizationManager.get_language() == "pt_BR"
	language_button.text = "PT-BR / EN" if is_pt else "EN / PT-BR"
