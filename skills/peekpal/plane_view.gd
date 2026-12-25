# Bind before buttons connect so they control the shared timeline on first load.
extends "res://plane/main.gd"

func headline_ready() -> bool:
	if pops.heads.is_empty(): return true
	var h: Dictionary = pops.heads[-1]
	return not check_headline and h.age >= h.read_until

func make_replay() -> Node:
	return get_parent().replay

func connect_stream() -> void:
	client = get_parent().client
	city.settings = get_parent().settings
	engine.settings = city.settings
	city.settings.changed.connect(func(key): if key in ["home", "city", ""]: city.reset())

# The host writes the bottom line. It asks for this at its end.
func update_count() -> void:
	get_parent().footer()

func flight_note() -> String:
	return "" if not homing else "finding your city" if city.waiting() else "flying home to " + ("your city" if city.label == city.HERE else city.label)

const Activity := preload("res://common/activity.gd")

# A setting changed. Take away what should no longer show. The labels over a plane are its only direct solid words.
func hush(words: bool) -> void:
	for p in planes:
		for l in p.get_children():
			if not l is Solid: continue
			var kept: bool = Activity.signs and (words or l.text == Activity.GO) if l.has_meta("cue") else Activity.events
			if not kept: l.queue_free()

const Solid := preload("res://common/solid_text.gd")
var music := preload("res://plane/music.gd").new()
var engine := preload("res://plane/engine.gd").new()

func _ready() -> void:
	super()
	add_child(engine)
	add_child(music)
	var label := engine.notice
	foot.get_parent().add_child(label)
	label.add_theme_font_override("font", bold)
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16))
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = -108
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and engine.control(e):
		get_viewport().set_input_as_handled()
	else:
		super(e)

func _process(d: float) -> void:
	super(d)
	engine.fly(star, away if not past.visible else 1.0, d)
	music.follow(planes.any(func(p): return p.turn != null), airshow, 0.0 if past.visible else engine.settings.gain("music"), d)
