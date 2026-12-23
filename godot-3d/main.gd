extends Node3D
# PeekPal Event Horizon: Living Type in three dimensions. A black hole over a dark sea writes the story.
# The layout is still 1920 x 1080 "pixels", 100 to a unit, seen from 13 units away. Anything further back is built
# larger by the same amount, so from the home view it lands on the same place on screen. orbit.gd moves the camera.
# Story timing matches ../godot/main.gd. Activity, replay, controls and the client are the same files.
const Pulse := preload("res://pulse.gd")
const LEFT := 96.0
const FULL := 1728.0
const GAP := 72.0
const PALETTE := [Color(0.16, 0.95, 0.72), Color(0.36, 0.60, 1.0), Color(0.86, 0.42, 1.0), Color(1.0, 0.45, 0.48), Color(0.70, 0.95, 0.30), Color(0.25, 0.88, 1.0)]
const AMBER := Color(1.0, 0.74, 0.40)
const TINT := {"command": Color(1.0, 0.72, 0.30), "edit": Color(1.0, 0.92, 0.70), "read": Color(0.35, 0.80, 1.0), "search": Color(0.45, 0.60, 1.0), "web": Color(0.30, 1.0, 0.90), "agent": Color(1.0, 0.55, 0.85), "tool": Color(0.75, 0.82, 0.95)}
const TexW := 256
const HOLD := 1.9
const TIGHT := 30.0
const EYE := 13.0
const SHARP := 2 # Text is drawn this much larger than its size on a 1080p screen.
const SEA := -4.9
const DEEP := 45.0 # The hole is this far behind the columns.
const STAGE := 12.0 # The headline stands between them.
const HOLE_SIZE := 1.85
const HOLE := Vector2(1330, 335)
var clock := 0.0
var client: Node
var act: Node2D
var past: Node2D
var replay: Node
var mats: Array[ShaderMaterial] = []
var blocks := {}
var names: Array[Label3D] = []
var columns := 0
var pressed := false
var queue: Array[String] = []
var live_story := ""
var busy_until := 0.0
var working := false
var schedule: Array = []
var nib := Vector3.ZERO
var nib_on := 0.0
var nib_reach := 1.0
var awake := 0.0
var awake_to := 0.0
var context: Label3D
var foot: Label
var hud: CanvasLayer
var lid: CanvasLayer
var sv: SubViewport
var strip: SubViewport
var mirror: SubViewport
var skies: Array = [] # The sky as each of the two cameras sees it.
var disc: Basis
var eye: Camera3D
var under: Camera3D
var sea: ShaderMaterial
var water: Node3D
var lens: ShaderMaterial
var comets := {} # Tools at work, by "turn/tool".
var diving: Array = []
var river := {} # Activity word -> its 3D label.
var ring := 0
var rings := PackedVector4Array()
var ring_tint := PackedVector3Array()
var think := 0.0
var think_to := 0.0
var fail := 0.0
var git := 0.0
var git_to := 0.0
var hit := 0.0
var flare := 0.0
var push := 0.0
var shocked := -99.0
var app := Color(1.0, 0.62, 0.42)
var serif := SystemFont.new()
var body := SystemFont.new()
var sans := SystemFont.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d

func shade(file: String, order := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://" + file); m.render_priority = order; mats.append(m); return m

# Where a layout pixel sits in the world, at some distance behind the text plane.
func at(px: Vector2, back := 0.0) -> Vector3:
	var k := (EYE + back) / EYE
	return Vector3((px.x - 960.0) * 0.01 * k, (540.0 - px.y) * 0.01 * k, -back)

func show_mesh(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = mat
	mi.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0); add_child(mi); return mi

func points(n: int, mat: ShaderMaterial) -> MeshInstance3D:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array(); v.resize(n); arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arr)
	return show_mesh(m, mat)

func quad(size: Vector2, mat: Material, centre: Vector3) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size
	var mi := show_mesh(q, mat); mi.position = centre; return mi

func screen(size: Vector2i, clear: bool) -> SubViewport:
	var v := SubViewport.new(); v.size = size; v.use_hdr_2d = true; v.transparent_bg = clear
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); return v

func _ready() -> void:
	serif.font_names = ["Iowan Old Style", "Charter", "Georgia"]; serif.font_weight = 700
	body.font_names = ["Iowan Old Style", "Charter", "Georgia"]; body.font_weight = 400
	sans.font_names = ["Avenir Next", "Helvetica Neue"]; sans.font_weight = 500
	build_world()
	sv = SubViewport.new(); sv.transparent_bg = true; sv.disable_3d = true; add_child(sv)
	context = plain(28, Color(0.66, 0.72, 0.82))
	hud = CanvasLayer.new(); hud.layer = 2; add_child(hud)
	foot = Label.new(); foot.add_theme_font_override("font", sans); foot.add_theme_font_size_override("font_size", 17)
	foot.add_theme_color_override("font_color", Color(0.36, 0.42, 0.52)); foot.position = Vector2(LEFT, 1036); foot.text = "waiting for peekpal serve"; hud.add_child(foot)
	# Living Type's own top line stays on the glass, readable from anywhere. Its river below is out of this picture.
	strip = screen(Vector2i(1920, 110) * SHARP, true); strip.size_2d_override = Vector2i(1920, 110); strip.size_2d_override_stretch = true; strip.disable_3d = true
	act = Pulse.new(); act.font = sans; strip.add_child(act)
	past = Pulse.new(); past.font = sans; past.visible = false; strip.add_child(past)
	for a in [act, past]: a.happened.connect(func(event, data): if a.visible: react(event, data))
	var top := TextureRect.new(); top.texture = strip.get_texture(); top.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; top.size = Vector2(1920, 110); top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.material = CanvasItemMaterial.new(); top.material.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA; lid = CanvasLayer.new(); lid.layer = 2; add_child(lid); lid.add_child(top)
	client = load("res://story_client.gd").new()
	client.project = arg("project", OS.get_environment("PWD")); client.port = int(arg("port", "4321"))
	client.connected.connect(func(up):
		awake_to = 1.0 if up else 0.0
		if not up: act.reset(); foot.text = "disconnected  ·  last story shown  ·  reconnecting"
		replay.connected(up)
		print("CONNECTED " if up else "DISCONNECTED ", snappedf(clock, 0.1)))
	client.story.connect(func(m):
		print("STORY ", snappedf(clock, 0.1), " ", m.get_slice("\n", 0))
		live_story = m
		if not replay.playing: queue.append(m))
	client.active.connect(act.snapshot)
	client.activity.connect(func(event, data): print("ACTIVITY ", snappedf(clock, 0.1), " ", event); act.receive(event, data); replay.received(event, data))
	replay = load("res://replay.gd").new(); replay.client = client; replay.live = act; replay.past = past
	replay.file = arg("visits", replay.file); replay.longest = float(arg("longest", str(replay.longest))); client.history.connect(replay.answered)
	replay.story.connect(func(m): print("PAST ", m.get_slice("\n", 0)); queue.assign([m]))
	replay.lived.connect(func(): print("NOW ", live_story.get_slice("\n", 0)); queue.assign([live_story]))
	replay.note.connect(func(text):
		foot.text = text if replay.waiting or text.begins_with("replaying") else "live  ·  127.0.0.1:%d%s%s" % [client.port, arg("note", ""), "  ·  " + text if text != "" else ""]
		foot.add_theme_color_override("font_color", AMBER if replay.waiting or text.begins_with("replaying") else Color(0.36, 0.42, 0.52)))
	var controls := load("res://controls.gd").new() as HBoxContainer
	controls.replay = replay; controls.font = sans
	add_child(client); add_child(replay); hud.add_child(controls)

func build_world() -> void:
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK
	var bare := env.duplicate()
	env.glow_enabled = true; env.glow_intensity = 0.7; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_white = 6.0
	eye = load("res://orbit.gd").new(); eye.far = 3000.0; eye.environment = env; eye.cull_mask = 1 | 2; eye.hole = at(HOLE, DEEP); eye.hole_size = HOLE_SIZE; eye.sea = SEA; add_child(eye)
	# From home the disc is seen a little from above, leaning left.
	var ahead := (at(HOLE, DEEP) - Vector3(0, 0, EYE)).normalized(); var right := ahead.cross(Vector3.UP).normalized(); var up := right.cross(ahead)
	var pole := ((up * cos(0.2) - right * sin(0.2)) * cos(0.15) - ahead * sin(0.15)).normalized()
	var out := pole.cross(Vector3.BACK).normalized(); disc = Basis(out, pole, out.cross(pole))
	# The sea looks at the same world through a camera held upside down below it.
	mirror = screen(Vector2i(960, 540), false); mirror.world_3d = get_world_3d()
	under = Camera3D.new(); under.far = 3000.0; under.environment = bare; under.cull_mask = 1 | 4; mirror.add_child(under)
	for i in 2:
		var sky := screen(Vector2i(960, 540), true); sky.disable_3d = true
		var paint := ColorRect.new(); paint.set_anchors_preset(Control.PRESET_FULL_RECT); paint.material = shade("sky.gdshader"); sky.add_child(paint)
		paint.material.set_shader_parameter("disc", disc); paint.material.set_shader_parameter("sea", SEA)
		var backdrop := shade("backdrop.gdshader", -15); backdrop.set_shader_parameter("sky", sky.get_texture())
		quad(Vector2.ONE, backdrop, Vector3.ZERO).layers = [2, 4][i]
		skies.append([sky, paint.material, [eye, under][i], [0.6, 0.3][i]])
	sea = shade("sea.gdshader", -20); sea.set_shader_parameter("mirror", mirror.get_texture())
	var plane := PlaneMesh.new(); plane.size = Vector2(4000, 4000)
	water = show_mesh(plane, sea); water.position = Vector3(0, SEA, 0); water.layers = 2
	rings.resize(10); ring_tint.resize(10)
	points(14000, shade("dust.gdshader", -5))
	quad(Vector2.ONE, shade("nib.gdshader", 8), Vector3.ZERO)
	var glass := CanvasLayer.new(); glass.layer = 1; add_child(glass)
	var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; lens = shade("lens.gdshader"); r.material = lens; glass.add_child(r)

func plain(size: int, c: Color) -> Label3D:
	var l := Label3D.new(); l.font = sans; l.font_size = size * SHARP; l.pixel_size = 0.01 / SHARP; l.modulate = Color(c, 0.0)
	l.outline_size = 14; l.outline_modulate = Color(0, 0, 0, 0.0); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.no_depth_test = true; l.render_priority = 1; l.outline_render_priority = 0; l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	add_child(l); return l

func fade(l: Label3D, a: float) -> void:
	l.modulate.a = a; l.outline_modulate.a = a * 0.5

func parse(md: String) -> Dictionary:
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
	return s

func block(id: String, count: int, size: int, font: Font, ink: Color, tint: Color, lift: float, layers: int, thick: float, tight := 0.0) -> Dictionary:
	if blocks.has(id):
		blocks[id].size = size; return blocks[id]
	var pair := []
	for i in 2:
		var m := shade("letters.gdshader", 1)
		m.set_shader_parameter("tight", tight); m.set_shader_parameter("layers", float(layers)); m.set_shader_parameter("thick", thick)
		m.set_shader_parameter("ink", Vector3(ink.r, ink.g, ink.b)); m.set_shader_parameter("side", Vector3(tint.r, tint.g, tint.b))
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = QuadMesh.new(); mm.instance_count = layers
		for k in layers: mm.set_instance_transform(k, Transform3D.IDENTITY)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.visible = false
		mi.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0); add_child(mi); pair.append(mi)
	var mat := shade("ink.gdshader", 6)
	mat.set_shader_parameter("ink", Vector3(ink.r, ink.g, ink.b)); mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("lift", lift)
	var none := Image.create_empty(TexW, ceili(count / float(TexW)), false, Image.FORMAT_RGBAF); none.fill(Color(0, 0, 0, -1))
	blocks[id] = {"n": count, "size": size, "tight": tight, "font": font, "pair": pair, "mat": mat, "sparks": points(count, mat), "until": 0.0, "text": "", "place": [], "tex": ImageTexture.create_from_image(none)}
	return blocks[id]

# How a passage hangs: the headline far out, the columns close by on a gentle curve around the viewer.
func seat(b: Dictionary, pos: Vector2, wide: float) -> Transform3D:
	if b == blocks.get("head"):
		var k := (EYE + STAGE) / EYE * 0.01
		return Transform3D(Basis.from_scale(Vector3.ONE * k), at(pos, STAGE))
	var middle := pos.x + wide / 2.0; var side := (middle - 960.0) / 960.0
	var turn := Basis(Vector3.UP, -side * 0.20)
	return Transform3D(turn.scaled(Vector3.ONE * 0.01), at(Vector2(middle, pos.y)) + Vector3(0, 0, side * side * 0.35) - turn.x * wide * 0.005)

# Draw the text off screen, then give each particle a pixel of a letter, in reading order.
func sample(b: Dictionary, text: String, pos: Vector2, wide: float, max_lines: int) -> Dictionary:
	for c in sv.get_children(): c.free()
	var l := Label.new(); l.add_theme_font_override("font", b.font); l.add_theme_font_size_override("font_size", b.size * SHARP)
	l.add_theme_color_override("font_color", Color.WHITE); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", (3 - int(b.tight)) * SHARP)
	l.size = Vector2(wide * SHARP, 10); l.text = text
	l.max_lines_visible = max_lines; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	sv.add_child(l)
	var lines: int = clampi(l.get_line_count(), 1, max_lines)
	var lh: float = float(l.get_line_height() + l.get_theme_constant("line_spacing")) / SHARP
	var tall: float = lh * lines + b.tight
	l.size = Vector2(wide, tall) * SHARP
	sv.size = Vector2i(int(wide) * SHARP, (ceili(tall) + 4) * SHARP); sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data(); var full := img.get_width(); var w := full / SHARP; var h := img.get_height() / SHARP
	var hit_at := PackedInt32Array(); var right := 1
	for ln in lines:
		var y1 := mini(h, int(lh * (ln + 1) + b.tight))
		for x in w:
			for y in range(int(lh * ln + b.tight) if ln > 0 else 0, y1):
				if d[(y * SHARP * full + x * SHARP) * 4 + 3] > 90: hit_at.append(y * w + x); right = maxi(right, x)
	var rows := ceili(b.n / float(TexW)); var place := seat(b, pos, wide)
	var f := PackedFloat32Array(); f.resize(TexW * rows * 4); f.fill(-1.0)
	if hit_at.size() > 0:
		for i in b.n:
			var p := hit_at[mini(int((i + randf()) / b.n * hit_at.size()), hit_at.size() - 1)]; var x := p % w; var y := p / w
			var v := place * Vector3(x + randf(), -y - randf(), 0.0)
			f[i * 4] = v.x; f[i * 4 + 1] = v.y; f[i * 4 + 2] = v.z
			f[i * 4 + 3] = (clampf(floorf((y - b.tight) / lh), 0, lines - 1) + x / float(right)) / lines
	img.generate_mipmaps()
	return {"tex": ImageTexture.create_from_image(Image.create_from_data(TexW, rows, false, Image.FORMAT_RGBAF, f.to_byte_array())), "ink": ImageTexture.create_from_image(img),
		"seat": place, "size": Vector2(w, h), "lines": lines, "lh": lh, "right": float(right)}

func show_story(md: String) -> void:
	working = true
	var s := parse(md)
	var n: int = mini(s.streams.size(), 6)
	var cols := n if n <= 4 else 3
	var colw := (FULL - GAP * (maxi(cols, 2) - 1)) / maxi(cols, 2)
	var small := n > 3
	var head: String = s.head
	if " · " in head: head = head.split(" · ", true, 1)[1]
	var todo: Array = [[block("head", 90000, 132, serif, Color(1, 0.985, 0.95), Color(1.0, 0.50, 0.20), 3.8, 26, 46.0, TIGHT), head, Vector2(LEFT - 4, 92), 2, 1.9, FULL]]
	blocks.head.mat.set_shader_parameter("grain", 0.029)
	var keep := {"head": true}
	for i in n:
		var st: Dictionary = s.streams[i]
		var spot := column(i, n, cols, colw)
		var tint: Color = PALETTE[i]
		while names.size() <= i: names.append(plain(19, PALETTE[names.size()]))
		todo.append([block("c%d" % i, 34000, 29 if small else 40, body, Color(0.94, 0.95, 0.98), tint, 1.6, 6, 7.0), st.chg, spot + Vector2(0, 38), 4, 1.2, colw])
		todo.append([block("o%d" % i, 16000, 19 if small else 24, sans, AMBER, AMBER, 1.0, 1, 0.0), st.open, spot + Vector2(0, (212 if n > 4 else 224) if small else 292), 2, 0.8, colw])
		keep["c%d" % i] = true; keep["o%d" % i] = true
	for id in blocks:
		if not keep.has(id) and blocks[id].text != "": todo.append([blocks[id], "", Vector2.ZERO, 1, 0.4, colw])
	if context.text != s.ctx:
		context.text = s.ctx; context.position = at(Vector2(LEFT, 446)); fade(context, 0.0)
		context.create_tween().tween_method(func(a): fade(context, a), 0.0, 1.0, 1.4).set_delay(2.4)
	# Settled passages stay still: only text that changed, moved or was resized is rewritten.
	var ready: Array = []
	for t in todo:
		if t[0].text != t[1] or (t[1] != "" and t[0].place != [t[0].size, t[2], t[5]]): ready.append([t, await sample(t[0], t[1], t[2], t[5], t[3])])
	var when := clock + 0.3
	schedule.clear()
	var moved := n != columns; columns = n
	var headed := false
	for r in ready:
		var t: Array = r[0]; var b: Dictionary = t[0]; var q: Dictionary = r[1]
		if moved and not headed and b != blocks.head: headings(s.streams, n, cols, colw, when - clock); headed = true
		b.mat.set_shader_parameter("old_tex", b.tex); b.mat.set_shader_parameter("new_tex", q.tex)
		var leaving: MultiMeshInstance3D = b.pair[0]; var coming: MultiMeshInstance3D = b.pair[1]; b.pair = [coming, leaving]
		b.place = [b.size, t[2], t[5]]; coming.transform = q.seat; coming.visible = true
		var cm: ShaderMaterial = coming.material_override; var lm: ShaderMaterial = leaving.material_override
		cm.set_shader_parameter("ink_tex", q.ink); cm.set_shader_parameter("size", q.size)
		cm.set_shader_parameter("lines", float(q.lines)); cm.set_shader_parameter("line_h", q.lh); cm.set_shader_parameter("width", q.right)
		cm.set_shader_parameter("leaving", false); lm.set_shader_parameter("leaving", true)
		for m in [b.mat, cm, lm]:
			m.set_shader_parameter("t_write", when); m.set_shader_parameter("dur", t[4])
		b.tex = q.tex; b.text = t[1]; b.until = when + t[4] + 2.8
		if t[1] != "": schedule.append([when + 1.6, when + 1.6 + t[4], q])
		if not moved or b == blocks.head: when += t[4] + 0.1
	if moved: when += 1.3
	if not headed: headings(s.streams, n, cols, colw, 0.3)
	busy_until = when + 1.9 + HOLD
	working = false

func headings(streams: Array, n: int, cols: int, colw: float, delay: float) -> void:
	for i in names.size():
		var l := names[i]
		var text: String = streams[i].name if i < n else ""
		var place := seat({}, column(i, n, cols, colw), colw).orthonormalized() if i < n else l.transform
		if l.text == text and l.transform.is_equal_approx(place): continue
		var w := l.create_tween()
		w.tween_method(func(a): fade(l, a), l.modulate.a, 0.0, 0.4).set_delay(delay)
		w.tween_callback(func(): l.text = text; l.transform = place)
		if text != "": w.tween_method(func(a): fade(l, a), 0.0, 1.0, 0.8).set_delay(0.6)

func column(i: int, n: int, cols: int, colw: float) -> Vector2:
	return Vector2(LEFT + (i % cols) * (colw + GAP), (580.0 if n <= 4 else 500.0) + (i / cols) * 262.0)

# What each event does to the world.
func react(event: String, d: Dictionary) -> void:
	match event:
		"turn.started": shock(app.lerp(Color.WHITE, 0.3), 0.35)
		"model.replied":
			flare = clampf(log(1.0 + d.tokens.output) / 9.0, 0.15, 1.0)
			if d.tokens.thinking != null and d.tokens.thinking > 0: think_to = clampf(log(d.tokens.thinking) / 8.0, 0.4, 1.2)
		"tool.finished":
			var id := "%s/%s" % [d.turn, d.tool]
			# Codex reports a tool only when it ends, so it leaves straight from the hole.
			if not comets.has(id): comets[id] = comet(d.kind, clock - 0.5)
			dive(comets[id], d.ok); comets.erase(id)
		"turn.finished":
			# Finished is a clean wave. Interrupted is a pale one, and an error or limit turns the disc red.
			var c: Color = {"completed": app.lerp(Color.WHITE, 0.3), "stopped": Color(1.0, 0.16, 0.14)}.get(d.outcome, Color(0.45, 0.52, 0.65))
			shock(c, 0.5); drop(Vector2(at(HOLE, DEEP).x, -DEEP), c, 2.6)
			if d.outcome == "stopped": fail = 1.0
		"git.changed":
			# The aurora grows with the lines changed. Each commit adds a ring.
			var lines := 0.0
			for part in [d.committed, d.uncommitted]: lines += part.added + part.deleted
			git_to = clampf(0.45 + log(1.0 + lines) / 12.0, 0.45, 1.2)
			for i in clampi(int(d.commits), 1, 3): drop(Vector2(-8 + 9 * i, -30 - 8 * i), Color(0.15, 1.0, 0.5), 2.6)

func shock(tint: Color, jolt: float) -> void:
	shocked = clock; hit = maxf(hit, jolt)
	for m in mats: m.set_shader_parameter("shock_tint", Vector3(tint.r, tint.g, tint.b))

func comet(kind: String, born: float) -> Dictionary:
	var m := shade("comet.gdshader", 1); var tint: Color = TINT.get(kind, TINT.tool)
	m.set_shader_parameter("disc", disc); m.set_shader_parameter("born", born); m.set_shader_parameter("seed", float(randi() % 4000)); m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	var node := points(700, m); node.custom_aabb.position -= at(HOLE, DEEP); node.position = at(HOLE, DEEP) # Only for drawing order.
	return {"mat": m, "node": node, "tint": tint}

func dive(c: Dictionary, ok: bool) -> void:
	c.fall = Vector3(randf_range(-11.0, 13.0), SEA, randf_range(-26.0, -12.0)); c.at = clock + 0.75; c.ok = ok; c.splashed = false
	if not ok: c.tint = Color(1.0, 0.16, 0.14); c.mat.set_shader_parameter("tint", Vector3(1.6, 0.16, 0.12)); c.mat.set_shader_parameter("failed", 1.0)
	c.mat.set_shader_parameter("fall", c.fall); c.mat.set_shader_parameter("done", clock); diving.append(c)

func forget(c: Dictionary) -> void:
	mats.erase(c.mat); c.node.queue_free()

func drop(xz: Vector2, tint: Color, strength: float) -> void:
	rings[ring] = Vector4(xz.x, xz.y, clock, strength); ring_tint[ring] = Vector3(tint.r, tint.g, tint.b); ring = (ring + 1) % rings.size()
	sea.set_shader_parameter("rings", rings); sea.set_shader_parameter("ring_tint", ring_tint)

# Comets follow the list of running tools, so joining late, reconnecting and seeking need no special care.
func follow_tools(now: Node2D) -> void:
	var running := {}
	for t in now.turns: for k in now.turns[t].running: running["%s/%s" % [t, k]] = now.turns[t].running[k]
	for id in comets.keys():
		if not running.has(id): forget(comets[id]); comets.erase(id)
	for id in running:
		if not comets.has(id): comets[id] = comet(running[id], clock)
	for c in diving.duplicate():
		if not c.splashed and clock > c.at:
			c.splashed = true; drop(Vector2(c.fall.x, c.fall.z), c.tint, 1.0 if c.ok else 2.2)
			if not c.ok: fail = 1.0; hit = 1.0
		if clock > c.at + 1.3: forget(c); diving.erase(c)

# The words of the river keep the place and timing activity.gd gives them. Here they ride just above the water.
func follow_river(now: Node2D) -> void:
	var here := {}
	for w in now.words:
		here[w.label] = true
		if not river.has(w.label): river[w.label] = plain(31, w.label.get_theme_color("font_color"))
		var l: Label3D = river[w.label]; var x: float = w.label.position.x
		var age: float = now.clock - float(w.label.material.get_shader_parameter("born"))
		var c: Color = w.label.get_theme_color("font_color") * (1.0 + 2.4 * exp(-age * 2.6))
		if l.text != w.label.text: l.text = w.label.text
		l.modulate = Color(c, 1.0); fade(l, smoothstep(0.0, 0.12, age) * smoothstep(60.0, 620.0, x))
		l.position = at(Vector2(x, now.RIVER)) + Vector3(0, 0.26 * exp(-age * 7.0) * cos(age * 13.0) + 0.05 * sin(clock * 1.1 + x * 0.006), 0)
	for k in river.keys():
		if not here.has(k): river[k].queue_free(); river.erase(k)

func _process(d: float) -> void:
	clock += d
	if arg("report", "") != "" and int(clock) != int(clock - d): print("FPS ", int(clock), " ", Engine.get_frames_per_second())
	# For checks: press this key once the first replay has gone live.
	if not pressed and replay.finished > 0 and arg("press", "") != "": pressed = true; replay.key(arg("press", "").unicode_at(0))
	if clock > float(arg("quit", "1e9")): get_tree().quit()
	if not working and clock > busy_until and awake > 0.9 and not queue.is_empty(): show_story(queue.pop_front())
	# The point of light sits where words are landing.
	var on := 0.0
	for s in schedule:
		if clock >= s[0] - 0.1 and clock <= s[1] + 0.1:
			var q: Dictionary = s[2]; var t: float = clampf((clock - s[0]) / (s[1] - s[0]), 0, 0.9999) * float(q.lines)
			var target: Vector3 = q.seat * Vector3(fposmod(t, 1.0) * q.right, -(floorf(t) + 0.58) * q.lh, 6.0)
			var reach: float = q.seat.basis.x.length() * 100.0
			nib = target if nib_on < 0.05 or absf(reach - nib_reach) > 1.0 else nib.lerp(target, 1.0 - exp(-d * 16.0)); nib_reach = reach; on = 1.0
	var now := past if past.visible else act
	if blocks.has("head"):
		for l in blocks.head.pair: l.material_override.set_shader_parameter("sweep", 0.0 if past.visible or live_story == "" else act.busy)
	for id in blocks: blocks[id].sparks.visible = clock < blocks[id].until
	follow_tools(now); follow_river(now)
	for t in now.turns.values(): app = app.lerp(now.APP.get(t.app, now.PLAIN), 1.0 - exp(-d * 2.0))
	nib_on = lerpf(nib_on, on, 1.0 - exp(-d * 7.0)); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0))
	think = lerpf(think, think_to, 1.0 - exp(-d * 6.0)); think_to *= exp(-d * 0.55)
	git = lerpf(git, git_to, 1.0 - exp(-d * 1.6)); git_to *= exp(-d * 0.16)
	fail *= exp(-d * 1.3); flare *= exp(-d * 1.5); hit *= exp(-d * 2.6); push = lerpf(push, on, 1.0 - exp(-d * 0.9))
	for m in mats:
		m.set_shader_parameter("hole", at(HOLE, DEEP)); m.set_shader_parameter("hole_size", HOLE_SIZE)
		m.set_shader_parameter("clock", clock); m.set_shader_parameter("nib", nib); m.set_shader_parameter("nib_on", nib_on); m.set_shader_parameter("nib_reach", nib_reach)
		m.set_shader_parameter("awake", awake); m.set_shader_parameter("busy", now.busy); m.set_shader_parameter("think", think); m.set_shader_parameter("fail", fail); m.set_shader_parameter("git", git); m.set_shader_parameter("flare", flare)
		m.set_shader_parameter("app", Vector3(app.r, app.g, app.b)); m.set_shader_parameter("shock", clock - shocked); m.set_shader_parameter("hit", hit)
	move_eye(d)

func move_eye(d: float) -> void:
	var full := get_viewport().get_visible_rect().size
	# Never cut the text: a narrow window keeps its width, a wide one its height.
	var tall := maxf(5.4, 9.6 * full.y / full.x) / EYE
	eye.fov = rad_to_deg(2.0 * atan(tall)); eye.lean = push; eye.jolt = hit; eye.step(d)
	hud.offset = Vector2((full.x - 1920.0) / 2.0, full.y - 1080.0); lid.offset.x = hud.offset.x
	under.fov = eye.fov; water.position = Vector3(eye.position.x, SEA, eye.position.z) # Always out to the horizon.
	var b := eye.basis; var o := eye.position
	under.transform = Transform3D(Basis(b.x * Vector3(1, -1, 1), b.y * Vector3(-1, 1, -1), b.z * Vector3(1, -1, 1)), Vector3(o.x, 2.0 * SEA - o.y, o.z))
	fit(mirror, full * 0.6)
	for s in skies:
		fit(s[0], full * s[3])
		s[1].set_shader_parameter("eye", s[2].position); s[1].set_shader_parameter("look", s[2].basis); s[1].set_shader_parameter("lens", Vector2(tall * full.x / full.y, tall))
	# Labels cannot hide themselves behind the hole as the letters do.
	for l in names + [context] + river.values(): l.visible = in_sight(l.position)

func fit(v: SubViewport, size: Vector2) -> void:
	var to := Vector2i(size.clamp(Vector2(64, 64), Vector2(1800, 1200)))
	if v.size != to: v.size = to

func in_sight(p: Vector3) -> bool:
	var to := p - eye.position; var near: float = (at(HOLE, DEEP) - eye.position).dot(to.normalized())
	return near < 0.0 or near > to.length() or (eye.position + to.normalized() * near).distance_to(at(HOLE, DEEP)) > HOLE_SIZE * 2.6
