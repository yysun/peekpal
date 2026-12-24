# Feed local commentary into Living Type's existing animated text renderer.
extends "res://live-type/main.gd"
var controls: HBoxContainer
var title_size := 132
var asked_story := "" # Your message and the topics, from when it is sent until the next headline is drawn.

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
	var bottom := 218.0
	if blocks.has("head") and blocks.head.text != "":
		var head: Label = blocks.head.pair[0]
		bottom = head.position.y + head.material.get_shader_parameter("lines") * head.material.get_shader_parameter("line_h") + TIGHT
	# Everything new starts from the top: the headline, the tool, then the topics.
	var starting := working or (not queue.is_empty() and clock > busy_until)
	var wait: float = 0.4 + act.NEXT if starting else maxf(blocks.head.mat.get_shader_parameter("t_write") + act.NEXT - clock, 0.0) if blocks.has("head") and blocks.head.text != "" else 0.0
	for a in [act, past]: a.under = bottom + 14.0; a.wait = wait
	super(d)
	if blocks.has("head"): # No light crosses your own words, also while they leave.
		for l in blocks.head.pair: if l.get_theme_color("font_color") == act.YOU: l.material.set_shader_parameter("sweep", 0.0)

func display_headline(text: String, points := [], about := "") -> void:
	live_story = preload("res://common/story.gd").markdown(text, points, about)
	if text == "": asked_story = ""
	# Your message is drawn and read first, however fast the answer comes.
	queue.assign([asked_story, live_story] if asked_story != "" and asked_story in queue else [live_story])
	if asked_story == "": busy_until = 0.0

# Your message is the headline until the next one. The topics stay.
func show_message(text: String, points := [], about := "") -> void:
	var story: String = preload("res://common/story.gd").markdown(text, points, about)
	if story == asked_story: return
	asked_story = story; live_story = story
	queue.assign([story]); busy_until = 0.0

func show_story(md: String) -> void:
	var s := parse(md)
	var yours := md != "" and md == asked_story
	if not yours: asked_story = ""
	head_ink = act.YOU if yours else CREAM
	title_size = 132
	if yours or not s.streams.is_empty():
		var width := heading.get_string_size(s.head.trim_prefix("PeekPal · "), HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
		title_size = clampi(floori(title_size * (FULL - 16) * (1.85 if yours else 1.0) / maxf(1.0, width)), 92, 132)
	await super(md)
	if yours and md == asked_story: busy_until += (1.0 if s.head.length() < 60 else 3.0) - HOLD

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
	asked_story = ""
	busy_until = 0.0

func block(id: String, count: int, size: int, font: Font, ink: Color, tint: Color, lift: float, tight := 0.0) -> Dictionary:
	return super(id, count, title_size if id == "head" else size, font, ink, tint, lift, tight)

func plain(size: int, c: Color) -> Label:
	return super(25 if size == 19 else size, c.lerp(Color.WHITE, 0.35))
