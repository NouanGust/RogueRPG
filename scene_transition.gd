extends CanvasLayer

const VOID_SHADER: Shader = preload("res://Assets/Shadders/void_transition.gdshader")

@onready var color_rect = $ColorRect
var is_transitioning: bool = false


func change_scene(target_path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	color_rect.material = null
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP # Bloqueia cliques
	
	# Fade para preto
	var tween = create_tween()
	tween.tween_property(color_rect, "color:a", 1.0, 0.3)
	await tween.finished
	
	var error := get_tree().change_scene_to_file(target_path)
	if error != OK:
		push_error("Não foi possível abrir a cena: " + target_path)
	
	# Fade de volta para transparente
	tween = create_tween()
	tween.tween_property(color_rect, "color:a", 0.0, 0.3)
	await tween.finished
	
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false


func change_scene_void(target_path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true
	color_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var void_mat := ShaderMaterial.new()
	void_mat.shader = VOID_SHADER
	void_mat.set_shader_parameter("progress", 0.0)
	color_rect.material = void_mat
	color_rect.color = Color(0.02, 0.01, 0.04, 1.0)

	# O vazio engole a tela das bordas para o centro
	var tween_in := create_tween()
	tween_in.tween_method(func(v: float): void_mat.set_shader_parameter("progress", v), 0.0, 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tween_in.finished

	var error := get_tree().change_scene_to_file(target_path)
	if error != OK:
		push_error("Não foi possível abrir a cena: " + target_path)

	# O vazio se dissipa revelando o destino
	var tween_out := create_tween()
	tween_out.tween_method(func(v: float): void_mat.set_shader_parameter("progress", v), 1.0, 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween_out.finished

	color_rect.material = null
	color_rect.color = Color(0, 0, 0, 0)
	color_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_transitioning = false
