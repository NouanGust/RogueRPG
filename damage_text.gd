extends Label

const DEFAULT_DAMAGE_COLOR := StatTheme.COLOR_STRENGTH
const CRITICAL_DAMAGE_COLOR := Color(1.0, 0.86, 0.18, 1.0)
const HEAL_COLOR := Color(0.24, 0.96, 0.45, 1.0)
const MISS_COLOR := Color(0.82, 0.86, 0.94, 1.0)
const BASE_FONT_SIZE := 24
const ITEM_FONT_SIZE := 22

func start(
	value: int,
	start_position: Vector2,
	is_critical: bool = false,
	custom_color: Color = Color(0, 0, 0, 0),
	prefix: String = ""
) -> void:
	var final_color := CRITICAL_DAMAGE_COLOR if is_critical else custom_color
	if final_color.a <= 0.0:
		final_color = DEFAULT_DAMAGE_COLOR
	var final_prefix := "CRIT! " if (is_critical and prefix.is_empty()) else prefix
	await start_text("%s%d" % [final_prefix, value], start_position, final_color, 1.45 if is_critical else 1.08)

func start_heal(heal_value: int, start_position: Vector2) -> void:
	await start(heal_value, start_position, false, HEAL_COLOR, "+")

func start_miss(start_position: Vector2) -> void:
	await start_text("ERROU!", start_position, MISS_COLOR, 1.15)

func start_text(
	label_text: String,
	start_position: Vector2,
	final_color: Color,
	text_scale: float = 1.0
) -> void:
	text = label_text
	modulate = Color.WHITE
	add_theme_font_size_override("font_size", BASE_FONT_SIZE)
	add_theme_color_override("font_color", final_color)
	add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.96))
	add_theme_constant_override("outline_size", 5)
	reset_size()
	pivot_offset = size / 2.0
	position = start_position - (size / 2.0)
	scale = Vector2.ONE * text_scale

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 54, 0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.72).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	await tween.finished
	queue_free()

func start_item_effect(
	label_text: String,
	start_position: Vector2,
	final_color: Color,
	drift_x: float = 36.0,
	text_scale: float = 1.15,
	icon_tex: Texture2D = null
) -> void:
	text = label_text
	modulate = Color.WHITE
	add_theme_font_size_override("font_size", ITEM_FONT_SIZE)
	add_theme_color_override("font_color", final_color)
	add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.08, 0.96))
	add_theme_constant_override("outline_size", 5)
	reset_size()
	if icon_tex != null:
		var icon_rect := TextureRect.new()
		icon_rect.texture = icon_tex
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.custom_minimum_size = Vector2(28, 28)
		icon_rect.size = Vector2(28, 28)
		icon_rect.position = Vector2(-34, (size.y - 28.0) * 0.5)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon_rect)
	pivot_offset = size / 2.0
	position = start_position - (size / 2.0)
	scale = Vector2.ONE * (text_scale * 0.65)

	var pop_tween := create_tween()
	pop_tween.tween_property(self, "scale", Vector2.ONE * (text_scale * 1.15), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_tween.tween_property(self, "scale", Vector2.ONE * text_scale, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var move_tween := create_tween().set_parallel(true)
	move_tween.tween_property(self, "position", position + Vector2(drift_x, -64.0), 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	move_tween.tween_property(self, "modulate:a", 0.0, 0.45).set_delay(0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await move_tween.finished
	queue_free()
