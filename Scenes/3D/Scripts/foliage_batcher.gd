class_name FoliageBatcher
extends Node3D

## Agrupa Sprite3D estáticos com ShaderMaterial (árvores, copas, arbustos)
## em MultiMeshInstance3D para reduzir centenas de draw calls para menos de 10.

func _ready() -> void:
	_batch_static_sprites()


func _batch_static_sprites() -> void:
	var sprites: Array[Sprite3D] = []
	_collect_sprites(self, sprites)
	if sprites.is_empty():
		return

	var groups: Dictionary = {}
	for sprite in sprites:
		sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not sprite.visible or sprite.texture == null:
			continue
		if not (sprite.material_override is ShaderMaterial):
			continue
		if sprite.region_enabled or sprite.hframes > 1 or sprite.vframes > 1:
			continue
		var mat: ShaderMaterial = sprite.material_override
		var key := "%d_%s_%d" % [mat.get_instance_id(), str(snappedf(sprite.pixel_size, 0.0001)), sprite.texture.get_instance_id()]
		if not groups.has(key):
			groups[key] = {
				"material": mat,
				"texture": sprite.texture,
				"pixel_size": sprite.pixel_size,
				"sprites": [] as Array[Sprite3D],
			}
		groups[key]["sprites"].append(sprite)

	for group_key in groups.keys():
		var group: Dictionary = groups[group_key]
		var list: Array = group["sprites"]
		if list.size() < 2:
			continue

		var tex: Texture2D = group["texture"]
		var px: float = float(group["pixel_size"])
		var quad := QuadMesh.new()
		quad.size = tex.get_size() * px

		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = quad
		mm.instance_count = list.size()

		for i in range(list.size()):
			var sp: Sprite3D = list[i]
			var gx := sp.global_transform
			var sc := gx.basis.get_scale()
			var world_center := gx.origin + Vector3(
				sp.offset.x * sp.pixel_size * sc.x,
				sp.offset.y * sp.pixel_size * sc.y,
				0.0
			)
			var local_pos := to_local(world_center)
			var xform := Transform3D(Basis.from_scale(sc), local_pos)
			mm.set_instance_transform(i, xform)
			sp.visible = false
			sp.queue_free()

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "BatchedFoliage_%s" % group_key
		mmi.multimesh = mm
		mmi.material_override = group["material"]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)


func _collect_sprites(node: Node, out: Array[Sprite3D]) -> void:
	for child in node.get_children():
		if child is Sprite3D:
			out.append(child)
		elif child.get_child_count() > 0:
			_collect_sprites(child, out)
