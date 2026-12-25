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
	cues.settings = city.settings
	cues.reading = func(): return get_parent().speech.busy()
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
const Music := preload("res://plane/music.gd")
var music: Music
var engine := preload("res://plane/engine.gd").new()
var cues := preload("res://plane/cues.gd").new()

func _ready() -> void:
	super()
	add_child(engine)
	add_child(cues)
	heard.connect(cues.cue)
	# The iPhone runs Plane without a desktop host and mixes its own audio.
	if music == null:
		music = Music.new()
		add_child(music)

func _process(d: float) -> void:
	super(d)
	engine.fly(star, away if not past.visible else 1.0, d)
	cues.step(d)
	music.follow(Modes.ALL[mode()].music, 0.0 if past.visible else engine.settings.gain("music"), d)
