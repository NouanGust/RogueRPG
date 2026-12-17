class_name ItemVFX3D
extends RefCounted

const SLASH_SCENE: PackedScene = preload("res://Scenes/3D/VFX/slash_effect_3d.tscn")
const ICON_HAVAIANA: Texture2D = preload("res://Assets/2D/Itens/havaiana_de_pau.png")

static func spawn_for_effect(
	host: Node3D,
	effect_id: String,
	player_node: Node3D,
	enemy_node: Node3D,
	color: Color = Color(1.0, 0.85, 0.3, 1.0)
) -> void:
	if host == null or not is_instance_valid(host):
		return
	var target_pos := _center_pos(enemy_node if is_instance_valid(enemy_node) else player_node)
	var source_pos := _center_pos(player_node if is_instance_valid(player_node) else enemy_node)

	match effect_id:
		"storm_orb":
			_spawn_lightning_bolt(host, target_pos)
		"burn_ring", "conserva_pimenta", "burn_tick":
			_spawn_particle_burst(host, target_pos, Color(1.0, 0.42, 0.12, 1.0), 10, true)
		"frost_necklace", "geladinho":
			_spawn_particle_burst(host, target_pos, Color(0.42, 0.92, 1.0, 1.0), 10, false)
		"vampire_amulet":
			_spawn_drain_stream(host, target_pos, source_pos, Color(0.92, 0.14, 0.26, 1.0))
		"havaiana_de_pau":
			_spawn_spinning_icon(host, source_pos, target_pos, ICON_HAVAIANA)
		"dog_caramelo":
			_spawn_tinted_slash(host, target_pos, Color(1.0, 0.72, 0.25, 1.0))
		"shield_pulse", "shield_start", "first_turn_barrier", "heal_shield", "pacoquita":
			_spawn_shield_pulse(host, source_pos, color)
		_:
			_spawn_particle_burst(host, target_pos, color, 8, false)

static func _center_pos(actor: Node3D) -> Vector3:
	if actor == null or not is_instance_valid(actor):
		return Vector3.ZERO
	if actor.has_method("get_vfx_center"):
		return actor.get_vfx_center()
	return actor.global_position + Vector3(0.0, 0.1, 0.0)

static func _make_unshaded_mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	return mat

static func _spawn_lightning_bolt(host: Node3D, target_pos: Vector3) -> void:
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = target_pos

	var segments := 6
	var total_h := 3.4
	var prev := Vector3(0.0, total_h, 0.0)
	var bolt_mat := _make_unshaded_mat(Color(0.55, 0.92, 1.0, 1.0))
	var core_mat := _make_unshaded_mat(Color(1.0, 0.98, 0.65, 1.0))

	for i in range(1, segments + 1):
		var t := float(i) / float(segments)
		var next := Vector3(
			randf_range(-0.28, 0.28) if i < segments else 0.0,
			total_h * (1.0 - t),
			randf_range(-0.1, 0.1) if i < segments else 0.0
		)
		var diff := next - prev
		var seg_len := diff.length()
		if seg_len > 0.01:
			var mesh_inst := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.08, seg_len, 0.08)
			mesh_inst.mesh = box
			mesh_inst.material_override = core_mat if (i % 2 == 0) else bolt_mat
			root.add_child(mesh_inst)
			mesh_inst.position = (prev + next) * 0.5
			mesh_inst.look_at(root.to_global(next), Vector3.FORWARD)
			mesh_inst.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		prev = next

	var flash := OmniLight3D.new()
	flash.light_color = Color(0.55, 0.90, 1.0, 1.0)
	flash.light_energy = 4.5
	flash.omni_range = 4.0
	flash.position = Vector3(0.0, 0.6, 0.3)
	root.add_child(flash)

	var tw := host.create_tween()
	tw.tween_property(flash, "light_energy", 0.5, 0.07)
	tw.tween_property(flash, "light_energy", 5.0, 0.05)
	tw.tween_property(flash, "light_energy", 0.0, 0.18)
	tw.parallel().tween_property(root, "scale", Vector3(0.2, 1.0, 0.2), 0.18).set_delay(0.12)
	tw.finished.connect(root.queue_free)

static func _spawn_particle_burst(host: Node3D, origin: Vector3, color: Color, count: int, rise_up: bool) -> void:
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = origin

	var mat := _make_unshaded_mat(color)
	var box := BoxMesh.new()
	box.size = Vector3(0.11, 0.11, 0.11)

	var tw := host.create_tween().set_parallel(true)
	for i in range(count):
		var p := MeshInstance3D.new()
		p.mesh = box
		p.material_override = mat
		root.add_child(p)
		var angle := (TAU / float(count)) * float(i) + randf_range(-0.2, 0.2)
		var radius := randf_range(0.35, 0.75)
		var dest := Vector3(
			cos(angle) * radius,
			randf_range(0.4, 1.1) if rise_up else sin(angle) * radius * 0.65,
			sin(angle) * 0.25
		)
		tw.tween_property(p, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "scale", Vector3.ZERO, 0.42).set_delay(0.12)

	tw.finished.connect(root.queue_free)

static func _spawn_drain_stream(host: Node3D, from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var root := Node3D.new()
	host.add_child(root)
	var mat := _make_unshaded_mat(color)
	var sphere := SphereMesh.new()
	sphere.radius = 0.09
	sphere.height = 0.18

	var tw := host.create_tween().set_parallel(true)
	for i in range(5):
		var orb := MeshInstance3D.new()
		orb.mesh = sphere
		orb.material_override = mat
		root.add_child(orb)
		orb.global_position = from_pos + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.3), 0.0)
		var delay := float(i) * 0.05
		tw.tween_property(orb, "global_position", to_pos, 0.35).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(orb, "scale", Vector3(0.2, 0.2, 0.2), 0.15).set_delay(delay + 0.25)

	tw.finished.connect(root.queue_free)

static func _spawn_spinning_icon(host: Node3D, from_pos: Vector3, to_pos: Vector3, tex: Texture2D) -> void:
	var spr := Sprite3D.new()
	spr.texture = tex
	spr.pixel_size = 0.016
	spr.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	host.add_child(spr)
	spr.global_position = from_pos + Vector3(0.0, 0.2, 0.15)

	var tw := host.create_tween().set_parallel(true)
	tw.tween_property(spr, "global_position:x", to_pos.x, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "global_position:z", to_pos.z + 0.15, 0.26)
	tw.tween_property(spr, "global_position:y", to_pos.y + 0.65, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spr, "global_position:y", to_pos.y, 0.13).set_delay(0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(spr, "rotation:z", TAU * 2.0, 0.26)
	tw.tween_property(spr, "modulate:a", 0.0, 0.12).set_delay(0.26)
	tw.finished.connect(spr.queue_free)

static func _spawn_tinted_slash(host: Node3D, target_pos: Vector3, color: Color) -> void:
	if SLASH_SCENE == null:
		return
	var slash := SLASH_SCENE.instantiate()
	if slash == null:
		return
	host.add_child(slash)
	slash.global_position = target_pos + Vector3(0.0, 0.0, 0.15)
	if slash.anim_sprite != null:
		slash.anim_sprite.modulate = color
	slash.play_effect(null, 7, 26.0, 1.05, false)

static func _spawn_shield_pulse(host: Node3D, target_pos: Vector3, color: Color) -> void:
	var root := Node3D.new()
	host.add_child(root)
	root.global_position = target_pos

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.1

	var box := BoxMesh.new()
	box.size = Vector3(0.075, 0.075, 0.075)

	var count := 8
	var radius := 0.42
	var tw := host.create_tween().set_parallel(true)
	for i in range(count):
		var p := MeshInstance3D.new()
		p.mesh = box
		p.material_override = mat
		root.add_child(p)
		var angle := (TAU / float(count)) * float(i)
		var start_pos := Vector3(cos(angle) * radius, -0.1, sin(angle) * 0.22)
		p.position = start_pos
		var end_pos := Vector3(cos(angle) * (radius + 0.08), 0.35, sin(angle) * 0.22)
		tw.tween_property(p, "position", end_pos, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "scale", Vector3.ZERO, 0.36).set_delay(0.08)

	tw.tween_property(mat, "albedo_color:a", 0.0, 0.36)
	tw.finished.connect(root.queue_free)
