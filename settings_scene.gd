class_name SettingsSceneController
extends Control

signal back_requested

@onready var master_slider: HSlider = $Panel/VBox/Scroll/List/Master/Slider
@onready var music_slider: HSlider = $Panel/VBox/Scroll/List/Music/Slider
@onready var sfx_slider: HSlider = $Panel/VBox/Scroll/List/SFX/Slider
@onready var gamma_slider: HSlider = $Panel/VBox/Scroll/List/Gamma/Slider
@onready var contrast_slider: HSlider = $Panel/VBox/Scroll/List/Contrast/Slider
@onready var saturation_slider: HSlider = $Panel/VBox/Scroll/List/Saturation/Slider
@onready var brightness_slider: HSlider = $Panel/VBox/Scroll/List/Brightness/Slider
@onready var vignette_slider: HSlider = $Panel/VBox/Scroll/List/Vignette/Slider
@onready var tree_sway_toggle: CheckButton = $Panel/VBox/Scroll/List/TreeSway/Toggle
@onready var post_process_toggle: CheckButton = $Panel/VBox/Scroll/List/PostProcess/Toggle
@onready var reset_visual_button: Button = $Panel/VBox/Actions/ResetVisual
@onready var back_button: Button = $Panel/VBox/Actions/Back
@onready var quit_button: Button = $Panel/VBox/Actions/QuitGame

var master_bus := AudioServer.get_bus_index("Master")
var music_bus := AudioServer.get_bus_index("Music")
var sfx_bus := AudioServer.get_bus_index("SFX")
var _syncing_ui: bool = false


func _ready() -> void:
	master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus))
	music_slider.value = db_to_linear(AudioServer.get_bus_volume_db(music_bus))
	sfx_slider.value = db_to_linear(AudioServer.get_bus_volume_db(sfx_bus))
	_sync_visual_sliders(GameState.get_visual_settings())

	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	gamma_slider.value_changed.connect(func(v: float): _on_visual_changed("gamma", v))
	contrast_slider.value_changed.connect(func(v: float): _on_visual_changed("contrast", v))
	saturation_slider.value_changed.connect(func(v: float): _on_visual_changed("saturation", v))
	brightness_slider.value_changed.connect(func(v: float): _on_visual_changed("brightness", v))
	vignette_slider.value_changed.connect(func(v: float): _on_visual_changed("vignette_strength", v))
	tree_sway_toggle.toggled.connect(func(pressed: bool): _on_visual_changed("tree_sway", 1.0 if pressed else 0.0))
	post_process_toggle.toggled.connect(func(pressed: bool): _on_visual_changed("post_process", 1.0 if pressed else 0.0))
	reset_visual_button.pressed.connect(_on_reset_visual_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	quit_button.pressed.connect(_on_quit_button_pressed)
	_update_values()


func _sync_visual_sliders(settings: Dictionary) -> void:
	_syncing_ui = true
	gamma_slider.value = float(settings.get("gamma", 1.18))
	contrast_slider.value = float(settings.get("contrast", 1.12))
	saturation_slider.value = float(settings.get("saturation", 1.16))
	brightness_slider.value = float(settings.get("brightness", 1.0))
	vignette_slider.value = float(settings.get("vignette_strength", 0.28))
	tree_sway_toggle.button_pressed = float(settings.get("tree_sway", 1.0)) >= 0.5
	post_process_toggle.button_pressed = float(settings.get("post_process", 1.0)) >= 0.5
	_syncing_ui = false


func _on_master_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(master_bus, linear_to_db(value))
	_update_values()


func _on_music_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(music_bus, linear_to_db(value))
	_update_values()


func _on_sfx_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(sfx_bus, linear_to_db(value))
	_update_values()


func _on_visual_changed(key: String, value: float) -> void:
	if _syncing_ui:
		return
	GameState.set_visual_setting(key, value)
	_update_values()


func _on_reset_visual_pressed() -> void:
	AudioManager.play_ui_click()
	GameState.reset_visual_settings()
	_sync_visual_sliders(GameState.get_visual_settings())
	_update_values()


func _on_back_button_pressed() -> void:
	AudioManager.play_ui_click()
	if back_requested.get_connections().is_empty():
		SceneTransition.change_scene("res://Scenes/3D/lobby_3d.tscn")
	else:
		back_requested.emit()


func _on_quit_button_pressed() -> void:
	AudioManager.play_ui_cancel()
	get_tree().quit()


func _update_values() -> void:
	$Panel/VBox/Scroll/List/Master/Heading/Value.text = "%d%%" % roundi(master_slider.value * 100)
	$Panel/VBox/Scroll/List/Music/Heading/Value.text = "%d%%" % roundi(music_slider.value * 100)
	$Panel/VBox/Scroll/List/SFX/Heading/Value.text = "%d%%" % roundi(sfx_slider.value * 100)
	$Panel/VBox/Scroll/List/Gamma/Heading/Value.text = "%.2f" % gamma_slider.value
	$Panel/VBox/Scroll/List/Contrast/Heading/Value.text = "%.2f" % contrast_slider.value
	$Panel/VBox/Scroll/List/Saturation/Heading/Value.text = "%.2f" % saturation_slider.value
	$Panel/VBox/Scroll/List/Brightness/Heading/Value.text = "%.2f" % brightness_slider.value
	$Panel/VBox/Scroll/List/Vignette/Heading/Value.text = "%d%%" % roundi(vignette_slider.value * 100)
	tree_sway_toggle.text = "Ativado" if tree_sway_toggle.button_pressed else "Desativado"
	post_process_toggle.text = "Ativado" if post_process_toggle.button_pressed else "Desativado"


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()
