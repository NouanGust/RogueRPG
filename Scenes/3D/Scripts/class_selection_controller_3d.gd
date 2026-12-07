class_name ClassSelectionController3D
extends Control

signal class_confirmed
signal back_requested

@export var available_classes: Array[ClassData] = []
@export var class_card_scene: PackedScene

@onready var classes_grid: GridContainer = $BackgroundPanel/MarginContainer/VBoxContainer/GridContainer
@onready var back_button: Button = $BackgroundPanel/MarginContainer/VBoxContainer/BottomBar/BackButton
@onready var confirm_button: Button = $BackgroundPanel/MarginContainer/VBoxContainer/BottomBar/ConfirmButton

var selected_class: ClassData
var _cards: Array[ClassCard] = []
var _default_confirm_text: String = "Confirmar"

func _ready() -> void:
	if not confirm_button.text.strip_edges().is_empty():
		_default_confirm_text = confirm_button.text
	back_button.pressed.connect(_on_back_button_pressed)
	back_button.mouse_entered.connect(_on_back_button_hovered)
	confirm_button.pressed.connect(_on_confirm_button_pressed)
	confirm_button.mouse_entered.connect(_on_confirm_button_hovered)
	confirm_button.disabled = true

	_populate_classes()

func prepare_selection() -> void:
	selected_class = null
	confirm_button.disabled = true
	confirm_button.text = tr(_default_confirm_text)
	_populate_classes()

func _populate_classes() -> void:
	_cards.clear()
	for child in classes_grid.get_children():
		child.queue_free()

	for class_data in available_classes:
		var card := class_card_scene.instantiate() as ClassCard
		classes_grid.add_child(card)
		card.setup(class_data)
		card.class_chosen.connect(_on_class_chosen)
		_cards.append(card)

func _on_class_chosen(class_data: ClassData) -> void:
	selected_class = class_data
	confirm_button.disabled = false
	confirm_button.text = "%s (%s)" % [tr(_default_confirm_text), tr(class_data.display_name)]
	for card in _cards:
		if is_instance_valid(card):
			card.set_selected(card.class_data == class_data, true)

func _on_confirm_button_pressed() -> void:
	if selected_class == null:
		return
	AudioManager.play_ui_click()
	GameState.set_selected_class(selected_class)
	class_confirmed.emit()

func _on_confirm_button_hovered() -> void:
	AudioManager.play_ui_hover()

func _on_back_button_pressed() -> void:
	AudioManager.play_ui_cancel()
	back_requested.emit()

func _on_back_button_hovered() -> void:
	AudioManager.play_ui_hover()
