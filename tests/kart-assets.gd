# Embed the shared color map in each Kart scene and check against the imported GLBs.
extends SceneTree

func _initialize() -> void:
	for name in ["race", "race-future"]:
		var path := "res://kart/kit/%s" % name
		var original := (load(path + ".glb") as PackedScene).instantiate()
		if "--bake" in OS.get_cmdline_user_args():
			var result := bake(original, path + ".scn")
			if result != OK: quit(result); return
		else:
			var packed := (load(path + ".scn") as PackedScene).instantiate()
			check(original, packed)
			packed.free()
		original.free()
	for i in range(1, 4):
		var path := "res://voyage/nebula%d.jpg" % i
		var imported := (load(path) as Texture2D).get_image()
		var direct := preload("res://voyage/main.gd").decode_sky(path).get_image()
		direct.convert(imported.get_format())
		assert(direct.get_data() == imported.get_data())
	print("Kart assets passed")
	quit()

func bake(car: Node, path: String) -> Error:
	for part in car.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var material: StandardMaterial3D = part.mesh.surface_get_material(i)
			if material.albedo_texture is CompressedTexture2D:
				material.albedo_texture = ImageTexture.create_from_image(material.albedo_texture.get_image())
	var scene := PackedScene.new()
	var result := scene.pack(car)
	if result != OK: return result
	return ResourceSaver.save(scene, path, ResourceSaver.FLAG_COMPRESS | ResourceSaver.FLAG_BUNDLE_RESOURCES)

func check(original: Node, packed: Node) -> void:
	assert(packed.find_children("wheel-*", "", true, false).size() == 4)
	for part in original.find_children("*", "MeshInstance3D", true, false):
		var baked = packed.get_node(original.get_path_to(part))
		assert(part.transform.is_equal_approx(baked.transform))
		assert(part.mesh.get_surface_count() == baked.mesh.get_surface_count())
		for i in part.mesh.get_surface_count():
			assert(part.mesh.surface_get_arrays(i) == baked.mesh.surface_get_arrays(i))
			var a = part.mesh.surface_get_material(i)
			var b = baked.mesh.surface_get_material(i)
			assert(a.albedo_color == b.albedo_color)
			assert(b.albedo_texture is ImageTexture)
			assert(a.albedo_texture.get_image().get_data() == b.albedo_texture.get_image().get_data())
