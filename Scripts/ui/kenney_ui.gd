extends RefCounted

const TEX_BORDER_024: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Border/panel-border-024.png")
const TEX_BORDER_007: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Border/panel-border-007.png")
const TEX_BORDER_011: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Border/panel-border-011.png")
const TEX_PANEL_009: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Panel/panel-009.png")
const TEX_TRANS_010: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Transparent center/panel-transparent-center-010.png")
const TEX_TRANS_011: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Transparent center/panel-transparent-center-011.png")
const TEX_TRANS_007: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Transparent center/panel-transparent-center-007.png")
const TEX_DIV_005: Texture2D = preload("res://Assets/UI/kenney_fantasy-ui-borders/PNG/Default/Divider Fade/divider-fade-005.png")

const FONT_BODY: FontFile = preload("res://Assets/Fonts/GlassAntiqua-Regular.ttf")
const FONT_TITLE: FontFile = preload("res://Assets/Fonts/Amarante-Regular.ttf")

const COL_BG_DARK := Color(0.045, 0.06, 0.08, 0.90)
const COL_BG_DEEP := Color(0.035, 0.048, 0.068, 0.94)
const COL_BORDER_SUBTLE := Color(0.38, 0.45, 0.53, 0.90)
const COL_BORDER_BRIGHT := Color(0.96, 0.98, 1.0, 1.0)
const COL_SAGE_GREEN := Color(0.67, 0.84, 0.54, 1.0)
const COL_TEXT_WHITE := Color(0.95, 0.97, 0.99, 1.0)
const COL_TEXT_MUTED := Color(0.72, 0.78, 0.84, 1.0)
const COL_TEXT_DARK := Color(0.05, 0.07, 0.09, 1.0)


static func make_stylebox_tex(
	tex: Texture2D,
	tint: Color,
	margin: float = 16.0,
	pad_h: float = 18.0,
	pad_v: float = 10.0
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	sb.modulate_color = tint
	return sb


static func style_cta_button(btn: Button, font_size: int = 22) -> void:
	var normal := make_stylebox_tex(TEX_PANEL_009, Color(0.95, 0.97, 0.99, 1.0), 16.0, 22.0, 10.0)
	var hover := make_stylebox_tex(TEX_PANEL_009, Color(1.0, 1.0, 1.0, 1.0), 16.0, 22.0, 10.0)
	var disabled := make_stylebox_tex(TEX_PANEL_009, Color(0.42, 0.45, 0.50, 0.75), 16.0, 22.0, 10.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.22, 0.25, 0.28, 0.9))
	btn.add_theme_font_override("font", FONT_BODY)
	btn.add_theme_font_size_override("font_size", font_size)


static func style_framed_button(btn: Button, font_size: int = 20, bright: bool = true) -> void:
	var tint := Color(0.86, 0.90, 0.95, 0.92) if bright else Color(0.62, 0.69, 0.77, 0.86)
	var normal := make_stylebox_tex(TEX_TRANS_010, tint, 16.0, 20.0, 8.0)
	var hover := make_stylebox_tex(TEX_TRANS_010, Color(1.0, 1.0, 1.0, 1.0), 16.0, 20.0, 8.0)
	var disabled := make_stylebox_tex(TEX_TRANS_010, Color(0.35, 0.39, 0.45, 0.60), 16.0, 20.0, 8.0)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", COL_TEXT_WHITE)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_WHITE)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_WHITE)
	btn.add_theme_font_override("font", FONT_BODY)
	btn.add_theme_font_size_override("font_size", font_size)


static func style_ghost_button(btn: Button, font_size: int = 19) -> void:
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 14
	empty.content_margin_right = 14
	empty.content_margin_top = 6
	empty.content_margin_bottom = 6
	var hover := make_stylebox_tex(TEX_TRANS_010, Color(0.85, 0.90, 0.96, 0.80), 16.0, 14.0, 6.0)
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", COL_TEXT_MUTED)
	btn.add_theme_color_override("font_hover_color", COL_TEXT_WHITE)
	btn.add_theme_color_override("font_focus_color", COL_TEXT_WHITE)
	btn.add_theme_font_override("font", FONT_BODY)
	btn.add_theme_font_size_override("font_size", font_size)


static func make_item_slot_style(rarity_col: Color, active: bool) -> StyleBoxTexture:
	var tex := TEX_TRANS_011 if active else TEX_TRANS_007
	var tint := rarity_col.lerp(Color.WHITE, 0.45) if active else rarity_col.lerp(Color(0.45, 0.52, 0.60, 1.0), 0.55)
	tint.a = 0.96 if active else 0.84
	return make_stylebox_tex(tex, tint, 14.0, 8.0, 8.0)


static func make_gradient_stylebox(
	horizontal: bool = true,
	peak_alpha: float = 0.86,
	pad_h: float = 24.0,
	pad_v: float = 16.0,
	fade_both_sides: bool = true
) -> StyleBoxTexture:
	var grad := Gradient.new()
	if fade_both_sides:
		grad.offsets = PackedFloat32Array([0.0, 0.16, 0.5, 0.84, 1.0])
		grad.colors = PackedColorArray([
			Color(0.03, 0.045, 0.065, 0.0),
			Color(0.03, 0.045, 0.065, peak_alpha * 0.85),
			Color(0.03, 0.045, 0.065, peak_alpha),
			Color(0.03, 0.045, 0.065, peak_alpha * 0.85),
			Color(0.03, 0.045, 0.065, 0.0),
		])
	else:
		grad.offsets = PackedFloat32Array([0.0, 0.68, 1.0])
		grad.colors = PackedColorArray([
			Color(0.03, 0.045, 0.065, peak_alpha),
			Color(0.03, 0.045, 0.065, peak_alpha * 0.72),
			Color(0.03, 0.045, 0.065, 0.0),
		])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 512 if horizontal else 16
	grad_tex.height = 16 if horizontal else 256
	if horizontal:
		grad_tex.fill_from = Vector2(0.0, 0.5)
		grad_tex.fill_to = Vector2(1.0, 0.5)
	else:
		grad_tex.fill_from = Vector2(0.5, 1.0)
		grad_tex.fill_to = Vector2(0.5, 0.0)
	var sb := StyleBoxTexture.new()
	sb.texture = grad_tex
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb


static func make_edge_fade_rect(from_bottom: bool = true, height: float = 190.0, peak_alpha: float = 0.90) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.55, 0.80, 1.0])
	grad.colors = PackedColorArray([
		Color(0.012, 0.018, 0.028, peak_alpha),
		Color(0.012, 0.018, 0.028, peak_alpha * 0.72),
		Color(0.012, 0.018, 0.028, peak_alpha * 0.34),
		Color(0.012, 0.018, 0.028, peak_alpha * 0.09),
		Color(0.012, 0.018, 0.028, 0.0),
	])
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 16
	grad_tex.height = 256
	if from_bottom:
		grad_tex.fill_from = Vector2(0.5, 1.0)
		grad_tex.fill_to = Vector2(0.5, 0.0)
	else:
		grad_tex.fill_from = Vector2(0.5, 0.0)
		grad_tex.fill_to = Vector2(0.5, 1.0)
	var rect := TextureRect.new()
	rect.texture = grad_tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if from_bottom:
		rect.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		rect.offset_top = -height
		rect.offset_bottom = 0.0
	else:
		rect.set_anchors_preset(Control.PRESET_TOP_WIDE)
		rect.offset_top = 0.0
		rect.offset_bottom = height
	return rect


static func apply_ornate_panel(
	panel: PanelContainer,
	border_tex: Texture2D = TEX_BORDER_024,
	border_tint: Color = COL_BORDER_SUBTLE,
	bg_color: Color = COL_BG_DARK,
	pad_h: int = 28,
	pad_v: int = 24
) -> MarginContainer:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.content_margin_left = 0
	sb.content_margin_top = 0
	sb.content_margin_right = 0
	sb.content_margin_bottom = 0
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 10
	panel.add_theme_stylebox_override("panel", sb)

	var inner := panel.get_node_or_null("_KenneyPad") as MarginContainer
	if inner == null:
		inner = MarginContainer.new()
		inner.name = "_KenneyPad"
		var existing_children := []
		for c in panel.get_children():
			if c.name != "_KenneyBorder":
				existing_children.append(c)
		panel.add_child(inner)
		for c in existing_children:
			c.reparent(inner, false)
	inner.add_theme_constant_override("margin_left", pad_h)
	inner.add_theme_constant_override("margin_top", pad_v)
	inner.add_theme_constant_override("margin_right", pad_h)
	inner.add_theme_constant_override("margin_bottom", pad_v)

	var frame := panel.get_node_or_null("_KenneyBorder") as NinePatchRect
	if frame == null:
		frame = NinePatchRect.new()
		frame.name = "_KenneyBorder"
		frame.draw_center = false
		frame.patch_margin_left = 16
		frame.patch_margin_top = 16
		frame.patch_margin_right = 16
		frame.patch_margin_bottom = 16
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(frame)
	frame.texture = border_tex
	frame.modulate = border_tint
	panel.move_child(frame, panel.get_child_count() - 1)
	return inner


static func build_location_banner(
	eyebrow_text: String,
	title_text: String,
	width: float = 560.0,
	title_size: int = 30
) -> Control:
	var root := PanelContainer.new()
	root.custom_minimum_size = Vector2(width, 76)
	root.add_theme_stylebox_override("panel", make_gradient_stylebox(true, 0.86, 20.0, 8.0, true))

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 18)
	root.add_child(hbox)

	var div_l := TextureRect.new()
	div_l.texture = TEX_DIV_005
	div_l.custom_minimum_size = Vector2(115, 26)
	div_l.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	div_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(div_l)

	var text_col := VBoxContainer.new()
	text_col.alignment = BoxContainer.ALIGNMENT_CENTER
	text_col.add_theme_constant_override("separation", 0)
	hbox.add_child(text_col)

	var eyebrow := Label.new()
	eyebrow.name = "EyebrowLabel"
	eyebrow.text = eyebrow_text
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_override("font", FONT_BODY)
	eyebrow.add_theme_font_size_override("font_size", 15)
	eyebrow.add_theme_color_override("font_color", COL_TEXT_MUTED)
	text_col.add_child(eyebrow)

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = title_text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_TITLE)
	title.add_theme_font_size_override("font_size", title_size)
	title.add_theme_color_override("font_color", COL_TEXT_WHITE)
	text_col.add_child(title)

	var div_r := TextureRect.new()
	div_r.texture = TEX_DIV_005
	div_r.flip_h = true
	div_r.custom_minimum_size = Vector2(115, 26)
	div_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	div_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(div_r)

	return root


static func make_meta_badge(text: String, accent_col: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent_col.r * 0.22, accent_col.g * 0.22, accent_col.b * 0.22, 0.92)
	sb.border_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.80)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_override("font", FONT_BODY)
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", accent_col.lightened(0.28))
	pill.add_child(lbl)
	return pill


static func style_bar(bar: ProgressBar, fill_color: Color) -> void:
	if bar == null:
		return
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.035, 0.048, 0.068, 0.90)
	track.border_width_left = 1
	track.border_width_top = 1
	track.border_width_right = 1
	track.border_width_bottom = 1
	track.border_color = Color(0.64, 0.72, 0.80, 0.78)
	track.corner_radius_top_left = 1
	track.corner_radius_top_right = 1
	track.corner_radius_bottom_right = 1
	track.corner_radius_bottom_left = 1

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_width_left = 1
	fill.border_width_top = 1
	fill.border_width_right = 1
	fill.border_width_bottom = 1
	fill.border_color = Color(0, 0, 0, 0.0)
	fill.corner_radius_top_left = 0
	fill.corner_radius_top_right = 0
	fill.corner_radius_bottom_right = 0
	fill.corner_radius_bottom_left = 0

	bar.add_theme_stylebox_override("background", track)
	bar.add_theme_stylebox_override("fill", fill)
