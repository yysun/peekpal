# Manual project replay. Use the same sanitized events as live, without
# writing visits or transcripts. Keep each session's order at equal times.
extends Node
signal note(text: String)
signal headline(text: String)
signal switch_view(back: bool)
const BACK := {KEY_1:["last hour",3600], KEY_2:["last day",86400], KEY_3:["last week",604800]}
const Server := preload("res://common/story_server.gd")
var client: Node
var past: Node
var speech: Node
var read_pending := false
var playing := false
var paused := false
var waiting := false
var queue := []
var spot := 0.0
var length := 0.0
var next := 0
var window := ""
var label := ""
var captions := {}
var original := ""
var current := ""
var telling := "" # The turn that said it.
var owners := []
var summaries := {} # Only for this replay. Seeking and switching views can revisit a line.
var pending: Server.Update
var requested := []

func bind_session(reader: Node) -> void:
	client = reader
	client.snapshot.connect(load_rows)
	client.narration.connect(func(text):
		if not playing: headline.emit(text))

func key(code: int) -> void:
	if not client.up: return
	if BACK.has(code):
		go_live()
		waiting = true
		window = BACK[code][0]
		note.emit("Loading " + window)
		client.since = Time.get_unix_time_from_system() - BACK[code][1]
	elif code == KEY_SPACE and playing:
		paused = not paused
		if speech: speech.hold(paused)
	elif code == KEY_ESCAPE: go_live()

func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo: return
	var mine: bool = e.keycode == KEY_ESCAPE and (playing or waiting) # Otherwise Escape opens the settings.
	key(e.keycode)
	if mine: get_viewport().set_input_as_handled()

func go_live() -> void:
	waiting = false
	client.since = 0.0
	cancel_request()
	summaries.clear()
	owners = []
	queue.clear()
	captions.clear()
	original = ""
	current = ""
	paused = false
	if playing:
		playing = false
		if speech: speech.cancel()
		read_pending = false
		past.clear()
		switch_view.emit(false)
		headline.emit(client.visible_text)
	note.emit("")

func load_rows(rows: Array, limited: bool) -> void:
	if not waiting: return
	waiting = false
	if rows.is_empty():
		note.emit("No activity in the " + window)
		return
	# The scan worker is idle only while the session hands us the snapshot.
	owners = client.account if client.account is Array else []
	# Godot's sort is unstable. Keep the original scan order for ties.
	var ids := range(rows.size())
	ids.sort_custom(func(a,b): return a < b if rows[a].at == rows[b].at else rows[a].at < rows[b].at)
	if ids.size() > 900:
		ids = ids.slice(-900)
		limited = true
	var previous: float = rows[ids[0]].at
	var at := 0.0
	for i in ids:
		var row: Dictionary = rows[i]
		at += clampf((row.at - previous) / 20.0, 0.0, 1.2)
		queue.append([at,row])
		at += 4.0 if row.event == "progress" else 0.12
		previous = row.at
	var speed := minf(1.0, 85.0 / maxf(at, 0.1))
	for pair in queue: pair[0] *= speed
	length = at * speed + 2.5
	playing = true
	label = "Replay · " + window + (" · partial" if limited else "")
	seek(0.0)

func seek(to: float) -> void:
	if not playing: return
	if speech: speech.cancel()
	spot = clampf(to,0,length)
	next = 0
	captions.clear()
	original = ""
	read_pending = false
	past.clear()
	switch_view.emit(true)
	advance(true)

func _process(delta: float) -> void:
	if not playing or paused or pending != null: return
	if read_pending:
		read_pending = false
		if speech and not current.is_empty() and not client.pattern.search(current):
			speech.speak(current)
	# Let the clock run during narration, but wait at the next event boundary.
	if speech and speech.busy():
		var boundary: float = queue[next][0] if next < queue.size() else length
		spot = minf(spot + delta, boundary)
		return
	spot += delta
	advance(false)
	if spot >= length and not read_pending and pending == null: go_live()

func advance(seeking: bool) -> void:
	var before := original
	while next < queue.size() and queue[next][0] <= spot:
		var row: Dictionary = queue[next][1]
		next += 1
		var date := Time.get_datetime_string_from_unix_time(int(row.at) + int(Time.get_time_zone_from_system().bias)*60, true)
		past.prefix = date.substr(5,11) + "  ·  Session %d" % row.data.session
		var d: Dictionary = row.data
		telling = d.get("turn", telling)
		if row.event == "progress":
			captions[d.turn] = d.text
			original = d.text
			# Even a slow frame must stop at the message that needs a headline.
			if not seeking and client.narrator and client.narrator.model != "" and original != "":
				spot = queue[next - 1][0]
				break
		else:
			if row.event == "turn.started": original = ""
			elif row.event == "turn.finished":
				captions.erase(d.turn)
				if past.turns.size() > 1 or d.outcome != "completed": original = ""
			else: original = captions.get(d.turn,"")
			past.quiet = seeking and next < queue.size() and queue[next][0] <= spot
			past.receive(row.event,d)
	past.quiet = false
	if seeking or before != original: present(seeking)

func cancel_request() -> void:
	if pending == null: return
	pending.cancel()
	pending = null
	requested = []

func present(seeking: bool) -> void:
	var narrator: Server = client.narrator
	if original.is_empty() or narrator == null or narrator.model.is_empty():
		cancel_request()
		note.emit(label)
		display(original)
		return
	var key := [narrator.revision, narrator.language, original]
	if seeking and not summaries.has(key): display("")
	if requested == key: return
	cancel_request()
	if summaries.has(key):
		note.emit(label)
		display(summaries[key])
		return
	var job := Server.Update.new()
	pending = job
	requested = key
	note.emit(label + " · Writing headline…")
	# The slider sends a seek for every movement. Only ask at the destination.
	if seeking:
		await get_tree().create_timer(0.15).timeout
		if job.cancelled: return
		# Settings can change before the slider settles.
		if key[0] != narrator.revision or key[1] != narrator.language:
			present(true)
			return
	var text := Server.Story.redact(original, owners)
	var result := await narrator.replay_headline(job, text)
	if job.cancelled: return
	pending = null
	requested = []
	if result.is_empty():
		note.emit(label + " · Headline unavailable")
		display("")
		return
	summaries[key] = result
	note.emit(label)
	display(result)

func display(text: String) -> void:
	current = text
	read_pending = speech != null and speech.listening() and not current.is_empty()
	headline.emit(current)
