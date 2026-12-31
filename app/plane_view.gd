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
var hdr := preload("res://plane/hdr.gd").new()

func show_changes(counts: Dictionary) -> void:
	if live.gift.is_empty(): return
	if counts.is_empty():
		live.fill("no Git here")
		return
	var u: Dictionary = counts.uncommitted
	var text := files({"uncommitted":u, "committed":u, "untracked":counts.untracked})
	if text != "" and ToolLabel.on and last_edit != "": text += "\nlast edit " + last_edit
	if text == "": text = "all committed"
	var total := int(counts.get("worktrees", 0))
	if total > 0 and counts.has("branch"):
		text = "%s · %d worktree%s\n" % [counts.branch, total, "" if total == 1 else "s"] + text
	live.fill(text, u.added + u.deleted)

# The host writes the bottom line. It asks for this at its end.
func update_count() -> void:
	get_parent().footer()

# Keep the local branch label off the shared headline.
var previous := {}
var notice := false

func display_headline(text: String, points := [], excerpt = "", kind := "", project := "") -> void:
	notice = kind == "notice"
	if pops == live and not notice and kind != "user":
		previous = {"text":text, "points":points, "excerpt":excerpt}
	super(text, points, excerpt, kind, project)

func shared_headline(story: Dictionary) -> void:
	display_headline(story.get("text",""), story.get("points",[]), story.get("original",""), story.get("kind",""))

func clear_receipt() -> void:
	for h in live.heads.duplicate():
		if h.get("receipt", false):
			h.root.hide()
			h.root.queue_free()
			live.heads.erase(h)

func clear_notices() -> void:
	for h in live.heads.duplicate():
		if h.notice:
			h.root.hide()
			h.root.queue_free()
			live.heads.erase(h)

func set_photo(active: bool) -> void:
	if active and client != null:
		get_parent().dismiss_notices()
		get_parent().cancel_receipt()
	super(active)

func switch_view(back: bool) -> void:
	if back and client != null: get_parent().dismiss_notices()
	super(back)

const Countries := preload("res://plane/countries.tres")
var country := ""
var candidate_country := ""
var sample_in := 0.0

# Two consecutive samples keep a brief border crossing from flashing a label.
func sample_country() -> void:
	var found: String = Countries.at(star.position, earth)
	if found == candidate_country and found != country:
		country = found
		if home_warning == 0.0: update_count()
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
		if not Activity.events: p.asking(false, 0.0)
		for l in p.get_children():
			if not l is Solid or l == p.question: continue
			var kept: bool = Activity.signs and (words or l.text == Activity.GO) if l.has_meta("cue") else Activity.events
			if not kept: l.queue_free()

const Solid := preload("res://common/solid_text.gd")
const Music := preload("res://plane/music.gd")
var music: Music
var engine := preload("res://plane/engine.gd").new()
var streaks := preload("res://plane/speed_lines.gd").new()
var clouds := preload("res://plane/clouds.gd").new()
var cues := preload("res://plane/cues.gd").new()

func _ready() -> void:
	super()
	act.happened.connect(func(_event, data):
		if ToolLabel.on and data.get("kind") == "edit" and data.has("label"): last_edit = data.label)
	act.cleared.connect(func(): last_edit = "")
	layer.add_child(hdr) # Over the words too, as light runs along them. Only the instruments come after it.
	layer.move_child(instruments, -1)
	hdr.z_index = act.z_index + 1
	instruments.z_index = hdr.z_index + 1
	add_child(dashes)
	add_child(engine)
	add_child(cues)
	layer.add_child(streaks)
	layer.move_child(streaks, 0)
	add_child(clouds)
	heard.connect(func(kind): cues.cue(kind, whistle if kind == "whoosh" else 1.0))
	# The iPhone runs Plane without a desktop host and mixes its own audio.
	if music == null:
		music = Music.new()
		add_child(music)

# The turn that said the headline. The host sets it with each one.
var speaker := ""
const TELL := 6.0 # How long it is marked, from when the headline appears.
var dashes := preload("res://plane/speaker.gd").new()

# With one plane there is nothing to tell apart. Far away and in a photo it would only be in the way.
func speaking() -> Node3D:
	if notice or speaker == "" or photo or away > 0.2 or pops.heads.is_empty() or not pops.heads[-1].held or pops.heads[-1].age > TELL: return null
	if planes.filter(func(p): return p.visible and p.turn != null).size() < 2: return null
	return pilot(speaker)

func _process(d: float) -> void:
	super(d)
	# A steep pitch can point the nose far below the chase camera. Fade only for camera orbit.
	var forward := smoothstep(0.55, 0.90, eye.basis.z.dot(home.basis.z))
	streaks.step(wind.edge_speed * forward if clouds.enabled else 0.0, d)
	instruments.light = hdr.step(instruments.is_visible_in_tree())
	dashes.step(d, speaking(), eye)
	sample_in -= d
	if sample_in <= 0.0:
		sample_in = 0.15
		sample_country()
	engine.fly(star, away if not past.visible else 1.0, d)
	cues.step(d)
	var mood := music.for_turns(act.live_turns().size(), homing)
	music.follow(mood, 0.0 if past.visible else engine.settings.gain("music"), d, airshow)
