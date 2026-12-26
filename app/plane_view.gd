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
	if client != null: # The phone sends its own request to the paired Mac.
		sky_tapped.connect(func(at):
			if not client.up or replay.waiting: return
			live.offer(from_star(at))
			if not client.changes.is_connected(show_changes):
				client.changes.connect(show_changes, CONNECT_ONE_SHOT)
			client.count_changes())
	city.settings = get_parent().settings
	engine.settings = city.settings
	cues.settings = city.settings
	cues.reading = func(): return get_parent().speech.busy()
	city.settings.changed.connect(func(key): if key in ["home", "city", ""]: city.reset())

const ToolLabel := preload("res://common/tool_label.gd")
var last_edit := ""

func show_changes(counts: Dictionary) -> void:
	if live.gift.is_empty(): return
	if counts.is_empty():
		live.fill("no Git here")
		return
	var u: Dictionary = counts.uncommitted
	var text := files({"uncommitted":u, "committed":u, "untracked":counts.untracked})
	if text != "" and ToolLabel.on and last_edit != "": text += "\nlast edit " + last_edit
	live.fill(text if text != "" else "all committed", u.added + u.deleted)

# The host writes the bottom line. It asks for this at its end.
func update_count() -> void:
	get_parent().footer()

const Countries := preload("res://plane/countries.tres")
var country := ""
var candidate_country := ""
var sample_in := 0.0
var flyover := Label.new()
var flyover_age := 0.0
var sampled := false

func prepare_flyover() -> void:
	add_child(flyover)
	flyover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flyover.add_theme_font_override("font", bold)
	flyover.add_theme_font_size_override("font_size", 34)
	flyover.add_theme_color_override("font_color", Color("#fff4d7"))
	flyover.add_theme_color_override("font_shadow_color", Color("#17304dcc"))
	flyover.add_theme_constant_override("shadow_offset_y", 3)
	flyover.add_theme_constant_override("shadow_outline_size", 5)
	flyover.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	flyover.hide()

func float_country(d: float) -> void:
	if not flyover.visible: return
	flyover_age += d
	if flyover_age >= 3.0 or past.visible or country != flyover.text:
		flyover.hide()
		return
	var t := flyover_age
	flyover.modulate.a = smoothstep(0.0, 0.45, t) * smoothstep(3.0, 2.0, t)
	var size := get_viewport().get_visible_rect().size
	flyover.position = Vector2(size.x * 0.085, size.y * 0.69 - 24.0 * t / 3.0)

# Two consecutive samples keep a brief border crossing from flashing a label.
func sample_country() -> void:
	var found: String = Countries.at(star.position, earth)
	if found == candidate_country and found != country:
		country = found
		if sampled and country != "" and not past.visible and away < 0.5:
			flyover.text = country
			flyover_age = 0.0
			flyover.modulate.a = 0.0
			flyover.show()
		if home_warning == 0.0: update_count()
	if found == candidate_country: sampled = true
	candidate_country = found

func flight_note(include_country := true) -> String:
	var notes := PackedStringArray()
	if include_country and country != "": notes.append("Over " + country)
	if homing: notes.append("Flying home to " + city.label)
	return "  ·  ".join(notes)

const Activity := preload("res://common/activity.gd")

# A setting changed. Take away what should no longer show. The labels over a plane are its only direct solid words.
func hush(words: bool) -> void:
	if not ToolLabel.on and last_edit != "":
		last_edit = ""
		live.take_back()
	for p in planes:
		for l in p.get_children():
			if not l is Solid: continue
			var kept: bool = Activity.signs and (words or l.text == Activity.GO) if l.has_meta("cue") else Activity.events
			if not kept: l.queue_free()

const Solid := preload("res://common/solid_text.gd")
const Music := preload("res://plane/music.gd")
var music: Music
var engine := preload("res://plane/engine.gd").new()
var cues := preload("res://plane/cues.gd").new()

func _ready() -> void:
	super()
	prepare_flyover()
	act.happened.connect(func(_event, data):
		if ToolLabel.on and data.get("kind") == "edit" and data.has("label"): last_edit = data.label)
	act.cleared.connect(func(): last_edit = "")
	add_child(engine)
	add_child(cues)
	heard.connect(cues.cue)
	# The iPhone runs Plane without a desktop host and mixes its own audio.
	if music == null:
		music = Music.new()
		add_child(music)

func _process(d: float) -> void:
	super(d)
	sample_in -= d
	if sample_in <= 0.0:
		sample_in = 0.15
		sample_country()
	float_country(d)
	engine.fly(star, away if not past.visible else 1.0, d)
	cues.step(d)
	music.follow(Modes.ALL[mode()].music, 0.0 if past.visible else engine.settings.gain("music"), d)
