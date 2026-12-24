# Feed local commentary into Living Type's existing animated text renderer.
extends "res://live-type/main.gd"
var controls: HBoxContainer
var title_size := 132
var stale := false # The headline is from before the new turn. It dims, and waits for the next one.
var dim := 0.0

func connect_stream() -> void:
	pressed = true
	for a in [act, past]: a.tells = true
	replay = get_parent().replay
	controls = preload("res://common/controls.gd").new()
	controls.font = sans
	controls.replay = replay
	# A CanvasLayer gives the footer viewport-relative anchors instead of
	# the zero-sized rectangle of Living Type's Node2D.
	var hud := CanvasLayer.new()
	add_child(hud)
	foot.reparent(hud, false)
	hud.add_child(controls)

# What the tool does comes below the headline, whether it takes one line or two.
func _process(d: float) -> void:
	var bottom := 258.0
	if blocks.has("head") and blocks.head.text != "":
		var head: Label = blocks.head.pair[0]
		bottom = head.position.y + head.material.get_shader_parameter("lines") * head.material.get_shader_parameter("line_h") + TIGHT
	# Everything new starts from the top: your message, the headline, the tool, then the topics.
	var starting := working or (not queue.is_empty() and clock > busy_until)
	var wait: float = lead() + act.NEXT + 0.1 if starting else maxf(blocks.head.mat.get_shader_parameter("t_write") + act.NEXT - clock, 0.0) if blocks.has("head") and blocks.head.text != "" else 0.0
	for a in [act, past]: a.under = bottom + 14.0; a.wait = wait
	dim = lerpf(dim, 1.0 if stale and not past.visible else 0.0, 1.0 - exp(-d * 4.0))
	if blocks.has("head"): for l in blocks.head.pair: l.material.set_shader_parameter("dim", dim)
	super(d)

func lead() -> float: return 0.3 + maxf(act.yours_born + act.NEXT - act.clock, 0.0)

func display_headline(text: String, points := [], about := "") -> void:
	title_size = 132
	if not points.is_empty():
		var width := heading.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		title_size = clampi(floori(title_size * (FULL - 16) / maxf(1.0, width)), 92, 132)
	live_story = preload("res://common/story.gd").markdown(text, points, about)
	queue.assign([live_story])
	busy_until = 0.0

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back

func block(id: String, count: int, size: int, font: Font, ink: Color, tint: Color, lift: float, tight := 0.0) -> Dictionary:
	return super(id, count, title_size if id == "head" else size, font, ink, tint, lift, tight)

func plain(size: int, c: Color) -> Label:
	return super(25 if size == 19 else size, c.lerp(Color.WHITE, 0.35))
