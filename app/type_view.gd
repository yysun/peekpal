# Feed local commentary into Living Type's existing animated text renderer.
extends "res://live-type/main.gd"
var controls: HBoxContainer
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

# The tool label follows the last visible line of the headline.
func _process(d: float) -> void:
	# Everything new starts from the top: the headline, the tool, then the topics.
	var starting := working or (not queue.is_empty() and clock > busy_until)
	var wait: float = 0.4 + act.NEXT if starting else maxf(blocks.head.mat.get_shader_parameter("t_write") + act.NEXT - clock, 0.0) if blocks.has("head") and blocks.head.text != "" else 0.0
	for a in [act, past]: a.under = message_bottom + 14.0; a.wait = wait
	super(d)
	if blocks.has("head"): # No light crosses your own words, also while they leave.
		for l in blocks.head.pair: if l.get_theme_color("font_color") == act.YOU: l.material.set_shader_parameter("sweep", 0.0)

func headline_ready() -> bool:
	return not working and queue.is_empty() and clock >= busy_until

func display_headline(text: String, points := []) -> void:
	live_story = preload("res://common/story.gd").markdown(text, points)
	asked_story = ""
	queue.assign([live_story])
	busy_until = 0.0

# Your message is the headline until the next one. The topics stay.
func show_message(text: String, points := []) -> void:
	var story: String = preload("res://common/story.gd").markdown(text, points)
	asked_story = story; live_story = story
	queue.assign([story]); busy_until = 0.0

# Keep the opening sentence intact. A long sentence without a break reads as one paragraph.
func title_layout(text: String, topics: bool) -> Array:
	var yours: bool = head_ink == act.YOU
	var width := heading.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 132).x
	if topics or (not replay.playing and not get_parent().narrator.model.is_empty()):
		var size := 132
		if yours or topics:
			size = clampi(floori(132 * (FULL - 16) * (1.85 if yours else 1.0) / maxf(1.0, width)), 92, 132)
		return [title_line(text, size, 2, heading, title_spacing(size))]
	if width <= FULL: return super(text, topics)
	var stop := RegEx.create_from_string(r"[。！？]|[.!?](?=\s)").search(text)
	var lead := text.left(stop.get_end()) if stop else text
	var rest := text.substr(lead.length()).strip_edges()
	var label := type_label(96, heading, CREAM, title_spacing(96))
	label.size = Vector2(FULL, 10)
	label.text = lead
	sv.add_child(label)
	var lines := label.get_line_count()
	var height := lines * (label.get_line_height() + label.get_theme_constant("line_spacing")) + int(title_spacing(96))
	label.free()
	if lines > 2:
		var para := paragraph(text, TITLE_TOP, 68)
		return [title_line(text, para.size, para.lines, sans, 0.0)]
	var result := [title_line(lead, 96, 2, heading, title_spacing(96))]
	if rest != "":
		var y := TITLE_TOP + height + 42.0
		var para := paragraph(rest, y, 56)
		var detail := block("detail", 60000, para.size, sans, Color(0.84, 0.88, 0.95), CREAM, 120.0)
		result.append([detail, rest, Vector2(LEFT, y), para.lines, 1.9, FULL])
	return result

# Leave room for the tool and the activity row. Measure using the animated label's word wrapping.
func paragraph(text: String, top: float, size: int) -> Dictionary:
	var label := type_label(size, sans, CREAM)
	label.size = Vector2(FULL, 10)
	label.text = text
	sv.add_child(label)
	var lines := 1
	while true:
		label.add_theme_font_size_override("font_size", size)
		var height := label.get_line_height() + label.get_theme_constant("line_spacing")
		lines = maxi(1, floori((act.river() - top - 80.0) / height))
		if label.get_line_count() <= lines or size <= 36: break
		size -= 2
	label.free()
	return {"size": size, "lines": lines}

func show_story(md: String) -> void:
	var yours := md != "" and md == asked_story
	if not yours: asked_story = ""
	head_ink = act.YOU if yours else CREAM
	await super(md)
	if yours and md == asked_story: busy_until += (1.0 if parse(md).head.length() < 60 else 3.0) - HOLD

func switch_view(back: bool) -> void:
	act.visible = not back
	past.visible = back
	asked_story = ""
	busy_until = 0.0

func plain(size: int, c: Color) -> Label:
	return super(25 if size == 19 else size, c.lerp(Color.WHITE, 0.35))
