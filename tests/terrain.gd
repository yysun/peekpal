# Bake the land mesh in a disposable app copy or check the surface Plane actually uses.
extends SceneTree

const Earth := preload("res://plane/earth.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var earth := Earth.new()
	if "--bake" in OS.get_cmdline_user_args():
		earth.prepare_map()
		var result := ResourceSaver.save(triangulate(earth), "res://plane/terrain.res", ResourceSaver.FLAG_COMPRESS)
		# The detached Earth never adds its clouds to the scene tree.
		earth.clouds.free()
		earth.low_clouds.free()
		earth.free()
		quit(result)
		return
	root.add_child(earth)
	var land := earth.get_child(0) as MeshInstance3D
	assert(land.layers == 3)
	assert(land.material_override.vertex_color_use_as_albedo and land.material_override.vertex_color_is_srgb)
	assert(land.mesh.resource_path == "res://plane/terrain.res")
	assert(land.mesh.get_surface_count() == 1)
	var actual := land.mesh.surface_get_arrays(0)
	var expected := triangulate(earth).surface_get_arrays(0)
	# Allow small floating-point differences in the regenerated vectors across CPUs.
	for channel in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR]:
		var saved = actual[channel]
		var fresh = expected[channel]
		if saved == fresh and not saved.is_empty(): continue
		if saved.size() == fresh.size() and not saved.is_empty() and channel != Mesh.ARRAY_COLOR:
			var i := 0
			while i < saved.size() and saved[i].distance_to(fresh[i]) < 0.001: i += 1
			if i == saved.size(): continue
		push_error("Stale terrain channel %d. Rebuild with node tests/bake-terrain.mjs" % channel)
		quit(1)
		return
	earth.free()
	print("Terrain passed")
	quit()

# Each side of a twenty-sided die becomes many flat triangles. Those deep under water are left out.
func triangulate(earth: Earth) -> ArrayMesh:
	var shade := RandomNumberGenerator.new()
	shade.seed = 7
	var g := (1.0 + sqrt(5.0)) / 2.0; var c := [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var sides := [0,11,5, 0,5,1, 0,1,7, 0,7,10, 0,10,11, 1,5,9, 5,11,4, 11,10,2, 10,7,6, 7,1,8, 3,9,4, 3,4,2, 3,2,6, 3,6,8, 3,8,9, 4,9,5, 2,4,11, 6,2,10, 8,6,7, 9,8,1]
	var verts := PackedVector3Array(); var normals := PackedVector3Array(); var colors := PackedColorArray(); const N := 82
	for side in range(0, 60, 3):
		var a: Vector3 = c[sides[side]]; var b: Vector3 = c[sides[side + 1]]; var e: Vector3 = c[sides[side + 2]]; var dirs := []; var tall := []
		for i in N + 1:
			var row := []; var up := []
			for j in N + 1 - i: var dir := (a + (b - a) * i / N + (e - a) * j / N).normalized(); row.append(dir); up.append(earth.terrain(dir))
			dirs.append(row); tall.append(up)
		for i in N: for j in N - i:
			for half in ([[i, j, i + 1, j, i, j + 1], [i + 1, j, i + 1, j + 1, i, j + 1]] if j < N - i - 1 else [[i, j, i + 1, j, i, j + 1]]):
				var h := [tall[half[0]][half[1]], tall[half[2]][half[3]], tall[half[4]][half[5]]]; if maxf(h[0].x, maxf(h[1].x, h[2].x)) <= -0.3: continue
				var d := [dirs[half[0]][half[1]], dirs[half[2]][half[3]], dirs[half[4]][half[5]]]; var p := [d[0] * (Earth.R + h[0].x), d[1] * (Earth.R + h[1].x), d[2] * (Earth.R + h[2].x)]
				var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized(); var mid: Vector3 = (d[0] + d[1] + d[2]).normalized(); if n.dot(mid) < 0.0: n = -n; p = [p[0], p[2], p[1]]
				var tone: Color = Earth.COLORS[earth.ground(mid, (h[0].y + h[1].y + h[2].y) / 3.0)]; tone = tone.lightened(shade.randf() * 0.07)
				for v in [p[0], p[2], p[1]]: verts.append(v); normals.append(n); colors.append(tone) # Godot's front faces run clockwise.
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX); arrays[Mesh.ARRAY_VERTEX] = verts; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
