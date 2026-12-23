extends Node2D
# PeekPal Living Type: the story is the whole picture. Old sentences turn to light and become the new ones.
const LEFT := 96.0
const FULL := 1728.0
const GAP := 72.0
const PALETTE := [Color(0.16, 0.95, 0.72), Color(0.36, 0.60, 1.0), Color(0.86, 0.42, 1.0), Color(1.0, 0.45, 0.48), Color(0.70, 0.95, 0.30), Color(0.25, 0.88, 1.0)]
const AMBER := Color(1.0, 0.74, 0.40)
const TexW := 256
const HOLD := 1.9
var clock := 0.0
var client: Node
var act: Node2D
var past: Node2D
var replay: Node
var mats: Array[ShaderMaterial] = []
var blocks := {}
var names: Array[Label] = []
var queue: Array[String] = []
var busy_until := 0.0
var working := false
var schedule: Array = []
var nib := Vector2(300, 300)
var nib_on := 0.0
var awake := 0.0
var awake_to := 0.0
var context: Label
var foot: Label
var sv: SubViewport
var serif := SystemFont.new()
var body := SystemFont.new()
var sans := SystemFont.new()

func arg(k: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d

func shade(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://" + file); mats.append(m); return m

func points(n: int, file: String, z: int) -> ShaderMaterial:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector2Array(); v.resize(n); arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arr)
	var mi := MeshInstance2D.new(); mi.mesh = m; mi.material = shade(file); mi.z_index = z; add_child(mi)
	return mi.material

func _ready() -> void:
	serif.font_names = ["Iowan Old Style", "Charter", "Georgia"]; serif.font_weight = 700
	body.font_names = ["Iowan Old Style", "Charter", "Georgia"]; body.font_weight = 400
	sans.font_names = ["Avenir Next", "Helvetica Neue"]; sans.font_weight = 500
	var env := Environment.new(); env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true; env.glow_intensity = 0.6; env.glow_bloom = 0.03; env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	points(5200, "dust.gdshader", 0)
	var g := ColorRect.new(); g.size = Vector2(1920, 1080); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.material = shade("nib.gdshader"); g.z_index = 3; add_child(g)
	sv = SubViewport.new(); sv.transparent_bg = true; sv.disable_3d = true; add_child(sv)
	context = plain(28, Color(0.60, 0.66, 0.76)); foot = plain(17, Color(0.36, 0.42, 0.52)); foot.position = Vector2(LEFT, 1022)
	foot.text = "waiting for peekpal serve"; foot.modulate.a = 1.0
	act = load("res://activity.gd").new(); act.font = sans; add_child(act)
	past = load("res://activity.gd").new(); past.font = sans; past.visible = false; add_child(past)
	client = load("res://story_client.gd").new()
	client.project = arg("project", OS.get_environment("PWD")); client.port = int(arg("port", "4321"))
	client.connected.connect(func(up):
		awake_to = 1.0 if up else 0.0
		if not up: act.reset(); foot.text = "disconnected  ·  last story shown  ·  reconnecting"
		replay.connected(up)
		print("CONNECTED " if up else "DISCONNECTED ", snappedf(clock, 0.1)))
	client.story.connect(func(m): print("STORY ", snappedf(clock, 0.1), " ", m.get_slice("\n", 0)); queue.append(m))
	client.active.connect(act.snapshot)
	client.activity.connect(func(event, data): print("ACTIVITY ", snappedf(clock, 0.1), " ", event); act.receive(event, data); replay.received(event, data))
	replay = load("res://replay.gd").new(); replay.client = client; replay.live = act; replay.past = past
	replay.file = arg("visits", replay.file); client.history.connect(replay.answered)
	replay.note.connect(func(text):
		foot.text = text if replay.waiting or text.begins_with("replaying") else "live  ·  127.0.0.1:%d%s%s  ·  replay  1 last hour  2 last day  3 last week" % [client.port, arg("note", ""), "  ·  " + text if text != "" else ""]
		foot.add_theme_color_override("font_color", AMBER if replay.waiting or text.begins_with("replaying") else Color(0.36, 0.42, 0.52)))
	add_child(client); add_child(replay)

func plain(size: int, c: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", sans); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c); l.modulate.a = 0.0; add_child(l); return l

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

func type_label(size: int, font: Font, ink: Color) -> Label:
	var l := Label.new(); l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", ink); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func block(id: String, count: int, size: int, font: Font, ink: Color, tint: Color, lift: float) -> Dictionary:
	if blocks.has(id): return blocks[id]
	var pair := []
	for i in 2:
		var l := type_label(size, font, ink); l.material = shade("type.gdshader"); l.z_index = 1; add_child(l); pair.append(l)
	var mat := points(count, "ink.gdshader", 2)
	mat.set_shader_parameter("ink", Vector3(ink.r, ink.g, ink.b)); mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); mat.set_shader_parameter("lift", lift)
	var empty := ImageTexture.create_from_image(Image.create_empty(TexW, ceili(count / float(TexW)), false, Image.FORMAT_RGBAF))
	blocks[id] = {"n": count, "size": size, "font": font, "ink": ink, "pair": pair, "mat": mat, "text": "", "tex": empty}
	return blocks[id]

# Draw the text off screen, then give each particle a pixel of a letter, in reading order.
func sample(b: Dictionary, text: String, pos: Vector2, wide: float, max_lines: int) -> Dictionary:
	for c in sv.get_children(): c.free()
	var l := type_label(b.size, b.font, Color.WHITE); l.size = Vector2(wide, 10); l.text = text
	l.max_lines_visible = max_lines; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	sv.add_child(l)
	var lines: int = clampi(l.get_line_count(), 1, max_lines)
	var lh: float = l.get_line_height() + l.get_theme_constant("line_spacing")
	l.size = Vector2(wide, lh * lines)
	sv.size = Vector2i(int(wide), ceili(lh * lines) + 4); sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image(); img.convert(Image.FORMAT_RGBA8)
	var d := img.get_data(); var w := img.get_width(); var h := img.get_height()
	var hit := PackedInt32Array(); var right := 1
	for ln in lines:
		var y1 := mini(h, int(lh * (ln + 1)))
		for x in w:
			for y in range(int(lh * ln), y1):
				if d[(y * w + x) * 4 + 3] > 90: hit.append(y * w + x); right = maxi(right, x)
	var rows := ceili(b.n / float(TexW))
	var f := PackedFloat32Array(); f.resize(TexW * rows * 4)
	if hit.size() > 0:
		for i in b.n:
			var p := hit[mini(int((i + randf()) / b.n * hit.size()), hit.size() - 1)]; var x := p % w; var y := p / w
			f[i * 4] = pos.x + x + randf(); f[i * 4 + 1] = pos.y + y + randf()
			f[i * 4 + 2] = (clampf(floorf(y / lh), 0, lines - 1) + x / float(right)) / lines; f[i * 4 + 3] = 1.0
	var out := Image.create_from_data(TexW, rows, false, Image.FORMAT_RGBAF, f.to_byte_array())
	return {"tex": ImageTexture.create_from_image(out), "lines": lines, "lh": lh, "right": float(right), "h": lh * lines}

func show_story(md: String) -> void:
	working = true
	var s := parse(md)
	var n: int = mini(s.streams.size(), 6)
	var cols := n if n <= 4 else 3
	var colw := (FULL - GAP * (maxi(cols, 2) - 1)) / maxi(cols, 2)
	var small := n > 3
	var head: String = s.head
	if " · " in head: head = head.split(" · ", true, 1)[1]
	var todo: Array = [[block("head", 90000, 132, serif, Color(1, 0.985, 0.95), Color(1.0, 0.60, 0.28), 200.0), head, Vector2(LEFT - 4, 92), 2, 1.9, FULL]]
	var keep := {"head": true}
	for i in n:
		var st: Dictionary = s.streams[i]
		var at := Vector2(LEFT + (i % cols) * (colw + GAP), (580.0 if n <= 4 else 500.0) + (i / cols) * 262.0)
		var tint: Color = PALETTE[i]
		while names.size() <= i: names.append(plain(19, PALETTE[names.size()]))
		names[i].text = st.name; names[i].position = at
		if names[i].modulate.a < 0.5: names[i].create_tween().tween_property(names[i], "modulate:a", 1.0, 0.8).set_delay(2.0 + i * 0.6)
		todo.append([block("c%d" % i, 34000, 29 if small else 40, body, Color(0.94, 0.95, 0.98), tint, 150.0), st.chg, at + Vector2(0, 38), 4, 1.2, colw])
		todo.append([block("o%d" % i, 16000, 19 if small else 24, sans, AMBER, AMBER, 90.0), st.open, at + Vector2(0, 212 if small else 292), 2, 0.8, colw])
		keep["c%d" % i] = true; keep["o%d" % i] = true
	for i in range(n, names.size()): names[i].modulate.a = 0.0
	for id in blocks:
		if not keep.has(id) and blocks[id].text != "": todo.append([blocks[id], "", Vector2.ZERO, 1, 0.4, colw])
	if context.text != s.ctx:
		context.text = s.ctx; context.position = Vector2(LEFT, 446); context.modulate.a = 0.0
		context.create_tween().tween_property(context, "modulate:a", 1.0, 1.4).set_delay(2.4)
	# Settled passages stay still: only changed text is rewritten.
	var ready: Array = []
	for t in todo:
		if t[0].text != t[1]: ready.append([t, await sample(t[0], t[1], t[2], t[5], t[3])])
	var at := clock + 0.3
	schedule.clear()
	for r in ready:
		var t: Array = r[0]; var b: Dictionary = t[0]; var q: Dictionary = r[1]
		b.mat.set_shader_parameter("old_tex", b.tex); b.mat.set_shader_parameter("new_tex", q.tex)
		var leaving: Label = b.pair[0]; var coming: Label = b.pair[1]; b.pair = [coming, leaving]
		coming.max_lines_visible = t[3]; coming.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		coming.position = t[2]; coming.text = t[1]; coming.size = Vector2(t[5], q.h)
		var cm: ShaderMaterial = coming.material
		cm.set_shader_parameter("lines", float(q.lines)); cm.set_shader_parameter("line_h", q.lh); cm.set_shader_parameter("width", q.right); cm.set_shader_parameter("at", t[2])
		cm.set_shader_parameter("leaving", false); leaving.material.set_shader_parameter("leaving", true)
		for m in [b.mat, cm, leaving.material]:
			m.set_shader_parameter("t_write", at); m.set_shader_parameter("dur", t[4])
		b.tex = q.tex; b.text = t[1]
		if t[1] != "": schedule.append([at + 1.6, at + 1.6 + t[4], t[2], q])
		at += t[4] + 0.1
	busy_until = at + 1.9 + HOLD
	working = false

func _process(d: float) -> void:
	clock += d
	if arg("report", "") != "" and int(clock) != int(clock - d): print("FPS ", int(clock), " ", Engine.get_frames_per_second())
	var press := arg("press", "").split("@") # For checks: --press=1@12 presses 1 after 12 seconds.
	if press.size() == 2 and clock >= float(press[1]) and clock - d < float(press[1]): replay.key(press[0].unicode_at(0))
	if clock > float(arg("quit", "1e9")): get_tree().quit()
	if not working and clock > busy_until and awake > 0.9 and not queue.is_empty(): show_story(queue.pop_front())
	# The point of light sits where words are landing.
	var on := 0.0
	for s in schedule:
		if clock >= s[0] - 0.1 and clock <= s[1] + 0.1:
			var q: Dictionary = s[3]; var t: float = clampf((clock - s[0]) / (s[1] - s[0]), 0, 0.9999) * float(q.lines)
			var target: Vector2 = s[2] + Vector2(fposmod(t, 1.0) * q.right, (floorf(t) + 0.58) * q.lh)
			nib = target if nib_on < 0.05 else nib.lerp(target, 1.0 - exp(-d * 16.0)); on = 1.0
	nib_on = lerpf(nib_on, on, 1.0 - exp(-d * 7.0)); awake = lerpf(awake, awake_to, 1.0 - exp(-d * 3.0))
	for m in mats:
		m.set_shader_parameter("clock", clock); m.set_shader_parameter("nib", nib); m.set_shader_parameter("nib_on", nib_on); m.set_shader_parameter("awake", awake); m.set_shader_parameter("busy", past.busy if past.visible else act.busy)
