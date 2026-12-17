class_name ShiftTooltipButton
extends Button

var _short_tooltip: String = ""
var _detailed_tooltip: String = ""

func set_shift_tooltips(short_text: String, detailed_text: String) -> void:
	_short_tooltip = short_text
	_detailed_tooltip = detailed_text
	tooltip_text = detailed_text if Input.is_key_pressed(KEY_SHIFT) else short_text

func _make_custom_tooltip(_for_text: String) -> Object:
	if _short_tooltip.is_empty() and _detailed_tooltip.is_empty():
		return null
	return _LiveShiftTooltip.new(_short_tooltip, _detailed_tooltip)

class _LiveShiftTooltip extends PanelContainer:
	var _short_txt: String
	var _detail_txt: String
	var _label: Label
	var _last_shift: bool = false

	func _init(short_txt: String, detail_txt: String) -> void:
		_short_txt = short_txt
		_detail_txt = detail_txt
		theme = preload("res://Scenes/ui/adventure_theme.tres")
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.035, 0.048, 0.068, 0.96)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.55, 0.63, 0.72, 0.9)
		sb.content_margin_left = 14
		sb.content_margin_top = 10
		sb.content_margin_right = 14
		sb.content_margin_bottom = 10
		add_theme_stylebox_override("panel", sb)

		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 17)
		_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86, 1.0))
		add_child(_label)
		_last_shift = Input.is_key_pressed(KEY_SHIFT)
		_label.text = _detail_txt if _last_shift else _short_txt

	func _process(_delta: float) -> void:
		var now_shift := Input.is_key_pressed(KEY_SHIFT)
		if now_shift != _last_shift:
			_last_shift = now_shift
			_label.text = _detail_txt if now_shift else _short_txt
			reset_size()
