extends ColorRect

func _ready() -> void:
	if material is ShaderMaterial:
		material = material.duplicate()
	_apply(GameState.get_visual_settings())
	if not GameState.visual_settings_changed.is_connected(_apply):
		GameState.visual_settings_changed.connect(_apply)

func _apply(settings: Dictionary) -> void:
	visible = float(settings.get("post_process", 1.0)) >= 0.5
	var mat := material as ShaderMaterial
	if mat == null:
		return
	for key in settings.keys():
		if String(key) in ["tree_sway", "post_process"]:
			continue
		mat.set_shader_parameter(String(key), settings[key])
