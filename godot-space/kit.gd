# What the ship and its journey share: the way itself, fonts, meshes and small builders.
extends RefCounted
const TINT := {"command": Color(1.0, 0.68, 0.26), "edit": Color(0.25, 1.0, 0.62), "read": Color(0.36, 0.66, 1.0), "search": Color(0.45, 0.60, 1.0), "web": Color(0.25, 0.95, 1.0), "agent": Color(1.0, 0.50, 0.85), "tool": Color(0.75, 0.82, 0.95),
	"thought": Color(0.70, 0.40, 1.0), "failed": Color(1.0, 0.13, 0.10), "git": Color(0.15, 1.0, 0.55), "claude": Color(1.0, 0.47, 0.17), "codex": Color(0.25, 0.55, 1.0)}
const PALETTE := [Color(1.0, 0.50, 0.22), Color(0.36, 0.60, 1.0), Color(0.16, 0.95, 0.72), Color(0.86, 0.42, 1.0), Color(0.70, 0.95, 0.30), Color(0.25, 0.88, 1.0)]
const EM := 64 # Text is laid out at this size in pixels, then scaled.
var way := PackedVector3Array() # One point per unit. Any distance always lies at the same place.
var head := 0.0
var font := SystemFont.new()
var thin := SystemFont.new()
var words := {}
var ball := SphereMesh.new()
var flat := QuadMesh.new()
var rocks: Array[Mesh] = []
var rock := StandardMaterial3D.new()
var star := shade("star")
var thread := shade("line", {"width": 0.05, "least": 1.2, "power": 0.9})
var trail := shade("line", {"width": 0.075, "least": 1.3, "power": 1.0})
var glitter := shade("wake")

func _init() -> void:
	font.font_names = ["Avenir Next", "Helvetica Neue"]; font.font_weight = 800; thin.font_names = font.font_names; thin.font_weight = 600
	for i in 5: # Rocks: a rough ball, cut into flat faces.
		var t := SurfaceTool.new(); var b := SphereMesh.new(); b.radius = 1.0; b.height = 2.0; b.radial_segments = 11; b.rings = 6
		var a := b.get_mesh_arrays(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; t.begin(Mesh.PRIMITIVE_TRIANGLES); t.set_smooth_group(-1); var n := FastNoiseLite.new(); n.seed = i; n.frequency = 0.9
		for k in a[Mesh.ARRAY_INDEX]: t.add_vertex(v[k] * Vector3(1.25, 0.8, 1.0) * (1.0 + 0.75 * n.get_noise_3dv(v[k].snapped(Vector3.ONE * 0.001))))
		t.generate_normals(); rocks.append(t.commit())
	rock.albedo_color = Color(0.23, 0.22, 0.27); rock.roughness = 0.95; rock.rim_enabled = true; rock.rim = 0.35

static func rgb(c: Color) -> Vector3: return Vector3(c.r, c.g, c.b)

static func shade(file: String, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://%s.gdshader" % file)
	for k in values: m.set_shader_parameter(k, values[k])
	return m

static func put(mesh: Mesh, mat: Material, to: Node, everywhere := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	if everywhere: mi.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	to.add_child(mi); return mi

static func points(v: PackedVector3Array, c := PackedColorArray()) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v
	if c.size() > 0: a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a); return m

static func quads(n: int) -> ArrayMesh:
	var v := PackedVector3Array(); v.resize(n * 4); var ix := PackedInt32Array(); ix.resize(n * 6)
	for i in n:
		var k := 0
		for o in [0, 1, 2, 0, 2, 3]: ix[i * 6 + k] = i * 4 + o; k += 1
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m

# The way winds outwards in an even spiral, so from far out the journey never crosses itself.
func at(x: float) -> Vector3:
	while way.size() < x + 3.0:
		var n := float(way.size()); head -= 1.0 / (330.0 + sqrt(95.0 * n)); var p := 0.13 * sin(n * 0.0071) + 0.05 * sin(n * 0.019)
		var h := head + 0.16 * sin(n * 0.0093)
		way.append((way[-1] if n > 0 else Vector3.ZERO) + Vector3(sin(h) * cos(p), sin(p), -cos(h) * cos(p)))
	x = maxf(x, 0.0); return way[int(x)].lerp(way[int(x) + 1], x - floorf(x))

func along(x: float) -> Basis:
	return Basis.looking_at(at(x + 2.0) - at(x - 2.0), Vector3.UP)

func beside(x: float, by: Vector2) -> Vector3:
	var b := along(x); return at(x) + b.x * by.x + b.y * by.y

# Break text into lines no wider than this, and end with dots when there is more.
func wrap(text: String, f: Font, tall: float, wide: float, most: int) -> PackedStringArray:
	var p := TextParagraph.new(); p.width = wide / tall * EM; p.break_flags |= TextServer.BREAK_ADAPTIVE; p.add_string(text, f, EM); var out := PackedStringArray()
	for i in mini(p.get_line_count(), most): var r := p.get_line_range(i); out.append(text.substr(r.x, r.y - r.x).strip_edges())
	if p.get_line_count() > most: out[-1] = out[-1].left(-2).rstrip(" ,.;:") + "…"
	return out

func solid(text: String, tall: float, thick: float, f: Font, keep := false) -> TextMesh:
	var key := "%s/%s" % [text, tall]
	if words.has(key): return words[key]
	var m := TextMesh.new(); m.font = f; m.text = text; m.font_size = EM; m.pixel_size = tall / EM; m.depth = thick; m.curve_step = 1.0 if tall > 5.0 else 3.0
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; m.line_spacing = -14.0
	if keep:
		if words.size() > 200: words.clear()
		words[key] = m
	return m

static func strip(im: ImmediateMesh, a: Vector3, b: Vector3, ca: Color, cb: Color, ta := 0.0, tb := 0.0) -> void:
	var w := (b - a).normalized()
	for k in [[a, -1.0, ca, ta], [a, 1.0, ca, ta], [b, 1.0, cb, tb], [a, -1.0, ca, ta], [b, 1.0, cb, tb], [b, -1.0, cb, tb]]:
		im.surface_set_normal(w); im.surface_set_color(k[2]); im.surface_set_uv(Vector2(k[1], k[3])); im.surface_add_vertex(k[0])

# Random places on the faces of letters, for the dust to land on.
static func scatter(mesh: Mesh, n: int) -> PackedVector3Array:
	var a := mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var tri := PackedInt32Array(); var sum := PackedFloat32Array(); var total := 0.0
	for i in range(0, ix.size(), 3):
		var area := (v[ix[i + 1]] - v[ix[i]]).cross(v[ix[i + 2]] - v[ix[i]])
		if absf(area.z) < 1e-5: continue
		total += area.length(); tri.append(i); sum.append(total)
	var out := PackedVector3Array()
	if tri.is_empty(): return out
	out.resize(n)
	for k in n:
		var i := tri[mini(sum.bsearch(randf() * total), tri.size() - 1)]; var p := randf(); var q := randf()
		if p + q > 1.0: p = 1.0 - p; q = 1.0 - q
		out[k] = v[ix[i]] + (v[ix[i + 1]] - v[ix[i]]) * p + (v[ix[i + 2]] - v[ix[i]]) * q
	return out

static func parse(md: String) -> Dictionary:
	var s := {"head": "", "ctx": "", "streams": []}
	var link := RegEx.create_from_string("\\[([^\\]]*)\\]\\([^)]*\\)")
	for raw in link.sub(md, "$1", true).split("\n"):
		var l := raw.strip_edges().replace("`", "")
		if l.begins_with("### "): s.streams.append({"name": l.substr(4), "chg": "", "open": ""})
		elif l.begins_with("# "): s.head = l.substr(2)
		elif l == "": continue
		elif s.streams.is_empty(): s.ctx = (s.ctx + " " + l).strip_edges()
		else:
			var st: Dictionary = s.streams[-1]
			var t := l.replace("**", "").trim_prefix("Changed").trim_prefix("Still open").strip_edges().trim_prefix("—").strip_edges()
			if l.begins_with("**Still open"): st.open = t
			else: st.chg = (st.chg + " " + t).strip_edges()
	if " · " in s.head: s.head = s.head.split(" · ", true, 1)[1]
	return s
