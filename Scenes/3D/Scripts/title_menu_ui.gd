extends Control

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

	buttons_vbox.custom_minimum_size = Vector2(340, 0)
	buttons_vbox.add_theme_constant_override("separation", 10)

	# 1) Primary CTA: PLAY NOW / JOGAR AGORA
	play_now_button = buttons_vbox.get_node_or_null("PlayNowButton") as Button
	if play_now_button == null:
		play_now_button = Button.new()
		play_now_button.name = "PlayNowButton"
		play_now_button.text = "JOGAR AGORA"
		play_now_button.custom_minimum_size = Vector2(0, 58)
		play_now_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		play_now_button.add_theme_font_size_override("font_size", 24)
		var accent_normal := StyleBoxFlat.new()
		accent_normal.bg_color = Color(0.76, 0.48, 0.12, 0.96)
		accent_normal.border_width_left = 2
		accent_normal.border_width_top = 2
		accent_normal.border_width_right = 2
		accent_normal.border_width_bottom = 2
		accent_normal.border_color = Color(0.98, 0.85, 0.45, 1.0)
		accent_normal.corner_radius_top_left = 8
		accent_normal.corner_radius_top_right = 8
		accent_normal.corner_radius_bottom_left = 8
		accent_normal.corner_radius_bottom_right = 8
		var accent_hover := accent_normal.duplicate() as StyleBoxFlat
		accent_hover.bg_color = Color(0.88, 0.58, 0.16, 1.0)
		play_now_button.add_theme_stylebox_override("normal", accent_normal)
		play_now_button.add_theme_stylebox_override("hover", accent_hover)
		play_now_button.add_theme_stylebox_override("pressed", accent_hover)
		buttons_vbox.add_child(play_now_button)
		buttons_vbox.move_child(play_now_button, 0)

	# 2) Secondary row: NEW GAME | LOAD GAME (compact 2-column row)
	var profile_row := HBoxContainer.new()
	profile_row.name = "ProfileRow"
	profile_row.add_theme_constant_override("separation", 10)
	buttons_vbox.add_child(profile_row)
	for btn in [new_game_btn, load_game_btn]:
		if btn != null:
			btn.reparent(profile_row, false)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 44)
			btn.add_theme_font_size_override("font_size", 17)

	# 3) Utility row: SETTINGS | QUIT (QUIT hidden on Web)
	var utility_row := HBoxContainer.new()
	utility_row.name = "UtilityRow"
	utility_row.add_theme_constant_override("separation", 10)
	buttons_vbox.add_child(utility_row)
	for btn in [settings_btn, quit_btn]:
		if btn != null:
			btn.reparent(utility_row, false)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 42)
			btn.add_theme_font_size_override("font_size", 16)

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
		language_button.offset_bottom = 54.0
		language_button.add_theme_font_size_override("font_size", 14)
		var pill_normal := StyleBoxFlat.new()
		pill_normal.bg_color = Color(0.08, 0.10, 0.14, 0.78)
		pill_normal.border_width_left = 1
		pill_normal.border_width_top = 1
		pill_normal.border_width_right = 1
		pill_normal.border_width_bottom = 1
		pill_normal.border_color = Color(0.85, 0.78, 0.56, 0.55)
		pill_normal.corner_radius_top_left = 16
		pill_normal.corner_radius_top_right = 16
		pill_normal.corner_radius_bottom_left = 16
		pill_normal.corner_radius_bottom_right = 16
		var pill_hover := pill_normal.duplicate() as StyleBoxFlat
		pill_hover.bg_color = Color(0.16, 0.20, 0.28, 0.92)
		pill_hover.border_color = Color(0.98, 0.85, 0.45, 0.9)
		language_button.add_theme_stylebox_override("normal", pill_normal)
		language_button.add_theme_stylebox_override("hover", pill_hover)
		language_button.add_theme_stylebox_override("pressed", pill_hover)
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
	language_button.text = "PT-BR  ⇄  EN" if is_pt else "EN  ⇄  PT-BR"
