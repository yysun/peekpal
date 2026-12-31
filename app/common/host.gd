# The project observer, timeline and soundtrack outlive the selected scene.
extends Node
const Controls := preload("res://common/controls.gd")
const Activity := preload("res://common/activity.gd")
const Chat := preload("res://common/story_chat.gd")
const ToolLabel := preload("res://common/tool_label.gd")
const Choice := preload("res://common/choice.gd")
var agent: Choice
var window_state: Choice
var worked := "" # The agent that started a turn or spoke last.
const VIEWS := {"plane":"Plane", "voyage":"Voyage", "kart":"Kart", "live-type":"Living Type"}
const SCRIPTS := {"plane":"plane_view", "voyage":"voyage_view", "kart":"kart_view", "live-type":"type_view"}
var music := preload("res://plane/music.gd").new()
var music_fade := preload("res://plane/music_fade.gd").new() if OS.get_name() == "macOS" else null
var speech := preload("res://common/speech.gd").new()
var client := preload("res://common/session.gd").new()
var replay := preload("res://common/replay.gd").new()
var ui := CanvasLayer.new()
var picker := OptionButton.new()
const Server := preload("res://common/story_server.gd")
var narrator := Server.new()
var models := preload("res://common/model_picker.gd").new()
var iphone
var sites
const RelayAccess := preload("res://common/relay_access.gd")
var observed_relay: RelayAccess
var check_relay_at := 0
var failed_relay := ""
const SavedFile := preload("res://common/saved_file.gd")
const ProjectLock := preload("res://common/project_lock.gd")
const ProjectTurns := preload("res://common/project_turns.gd")
var project_lock: ProjectLock
var destination := {}
var pending_project := {}
var automatic_view := ""
var automatic_model = null # What the window used before it followed a turn here.
var view
const StatusBar := preload("res://common/status.gd")
var status_bar: StatusBar
var settings: RefCounted
var screen := preload("res://common/settings_screen.gd").new()
var selected := ""
var session_count := 0
var codex_paused := false
var message := "Reading sessions…"
var request := ""
var interval := 0.0
# Keep each headline with the topics it arrived with, even across a view switch.
var headlines: Array[Dictionary] = []
var showing := {}
var switch_by := 0 # When a waiting project switch no longer waits for headlines.
var asked := "" # Your last message.
var receipt_job: Server.Update
var receipt := ""
var stale_since := 0 # When that made the headline old.

func arg(key: String, fallback := "") -> String:
	var prefix := "--" + key + "="
	for value in OS.get_cmdline_user_args():
		if value.begins_with(prefix): return value.trim_prefix(prefix)
	return fallback

func _ready() -> void:
	print("viewer ", OS.get_process_id())
	request = arg("request")
	add_child(client)
	add_child(replay)
	add_child(music)
	ui.layer = 10
	add_child(ui)
	narrator.unsafe = client.pattern
	add_child(narrator)
	models.narrator = narrator
	style_picker(ui, picker, -244, -68) # The gear is right of it.
	style_picker(ui, models, -470, -256)
	picker.tooltip_text = "Switch view"
	client.narrator = narrator
	client.request_received.connect(acknowledge)
	client.evidence_ready.connect(func(_evidence): cancel_receipt())
	client.evidence_ready.connect(narrator.generate)
	narrator.changed.connect(func():
		cancel_receipt(false)
		if narrator.story.headline.is_empty():
			clear_delivery()
			if not replay.playing: speech.cancel()
			if view != null: select_view(selected,true)
		elif narrator.asked_at == 0:
			if not replay.playing: display_live() # Restore is a snapshot, not a new message.
		else: enqueue_headline(narrator.story.headline))
	for label in VIEWS.values(): picker.add_item(label)
	client.narration.connect(func(text):
		if narrator.model != "": return
		if client.saying:
			cancel_receipt(false)
			stale_since = 0
			enqueue_headline(text)
		elif not client.passing and text == "":
			clear_delivery()
			if not replay.playing: display_live())
	replay.speech = speech
	replay.bind_session(client)
	client.activity.connect(receive)
	client.invalidate.connect(reset_scene)
	replay.headline.connect(func(text):
		if replay.playing:
			tell(replay.telling)
			draw_headline(text, [], narrator.Story.redact(replay.original, replay.owners) if narrator.model != "" else ""))
	replay.switch_view.connect(func(back):
		view.switch_view(back)
		if not back: resume_delivery())
	replay.note.connect(func(text):
		if replay.waiting: cancel_receipt()
		message = text
		footer())
	client.follow_project(func(key, fallback):
		if key == "project" and not destination.is_empty(): return destination.path
		return arg(key,fallback))
	client.arrival = destination
	# The launcher identifies a window by its starting folder and session homes.
	if DisplayServer.get_name() != "headless" and client.uid != "" and client.store_home.is_absolute_path() and arg("session") == "":
		var identity := arg("window-id", JSON.stringify([arg("project"), arg("codex-home"), arg("claude-home")]))
		var state := Choice.new("window", identity, client.store_home, client.uid)
		if destination.is_empty() and state.recall() == "minimized":
			get_window().mode = Window.MODE_MINIMIZED
			rest_when_minimized() # Apply the saved state before recording changes.
		window_state = state
	settings = preload("res://common/settings.gd").new(client.store_home, client.uid)
	settings.changed.connect(func(key):
		if key in ["messages", "labels", "events", ""]: choose_words()
		if key in ["headline_language", ""]: narrator.language = settings.read("headline_language")
		if key in ["voice", "play_voice", "speaker", ""] or speech.picked.has(key): tune_voice())
	narrator.language = settings.read("headline_language")
	tune_voice()
	choose_words()
	screen.host = self
	add_child(screen)
	if client.uid != "" and client.project.is_absolute_path() and arg("session") == "":
		project_lock = ProjectLock.new()
		project_lock.setup(client.project,client.label)
		if client.tracker == null: client.tracker = ProjectTurns.new()
		project_lock.set_pressed_no_signal(client.tracker.locked_to != "")
		project_lock.toggled.connect(func(locked):
			if locked and not DirAccess.dir_exists_absolute(client.project):
				project_lock.set_pressed_no_signal(false)
				screen.say("This folder is gone. Lock again after the next turn.")
				return
			pending_project = {}
			client.tracker = ProjectTurns.new(client.project if locked else "")
			screen.say("Locked to " + project_lock.project_name if locked else "Following new turns across projects"))
		client.project_started.connect(func(item):
			pending_project = {} if item.here else item
			if not item.here: cancel_receipt())
	if OS.get_name() == "macOS" and client.uid != "" and client.project.is_absolute_path() and arg("session") == "":
		iphone = preload("res://common/iphone/button.gd").new()
		ui.add_child(iphone)
		iphone.attach(client)
	add_child(speech)
	speech.active_chats = func():
		var active := []
		for turn in view.act.live_turns(): active.append(client.active.get(turn.id, 0))
		if narrator.pending != null: active.append(narrator.pending.session)
		for request in narrator.queue: active.append(request.get("by", {}).get("session", 0))
		for question in view.act.questions.values(): active.append(question.get("session", 0))
		for item in headlines:
			if not item.yours: active.append(item.session)
		return active
	speech.configure(client)
	if iphone != null:
		iphone.share.bind_audio(settings, speech)
		iphone.share.changed.connect(func(): if screen.cover.visible: screen.sync())
	agent = Choice.new("agent", client.project, client.store_home, client.uid)
	worked = agent.recall()
	if iphone != null: iphone.share.worked = worked
	# A view asked for by name wins, for this window. Then the one last picked here, then Plane.
	var last := Choice.new("view", client.project, client.store_home, client.uid)
	last.path = SavedFile.path("view", client.store_home)
	picker.item_selected.connect(func(index):
		var key: String = VIEWS.keys()[index]
		select_view(key)
		if not last.remember(key): push_warning("Could not save the view choice."))
	var start := arg("view") if destination.is_empty() else automatic_view
	if start == "": start = last.recall()
	select_view(start if VIEWS.has(start) else "plane")
	client.status.connect(status)
	if client.uid == "": status("unavailable", 0)
	var choice := Choice.new("model", client.project, client.store_home, client.uid)
	choice.path = SavedFile.path("model", client.store_home)
	# A saved selection is enough to read the story. Validate it before sending anything.
	if automatic_model != null:
		narrator.resume_model(automatic_model)
	elif arg("ollama") == "on":
		narrator.resume_model(narrator.DEFAULT)
	else:
		var saved := choice.selection()
		var url = saved.get("base_url",narrator.OLLAMA)
		if url is String and narrator.configure(url,""): narrator.resume_model(saved.get("model",""))
	for menu in [models, screen.headline_source]:
		menu.picked.connect(func(name):
			var url := "" if narrator.base_url == narrator.OLLAMA else narrator.base_url
			if not choice.remember(name,url): screen.say("Could not save the headline source.")
			if screen.cover.visible: screen.sync())
		menu.refresh()
	if iphone != null and sites == null:
		var relay := preload("res://common/sites.gd").new()
		var restored := relay.restore(client)
		observed_relay = relay.access
		if restored:
			sites = relay
			get_parent().add_child.call_deferred(sites)
		else: relay.free()
	if sites != null:
		observed_relay = sites.access
		sites.attach(self)

func remember_relay(url: String, secret: String) -> bool:
	if iphone == null: return false
	var next := preload("res://common/sites.gd").new()
	if not next.configure(client,url,secret):
		next.free()
		return false
	install_relay(next)
	return true

func install_relay(next: Node) -> void:
	if sites != null:
		if sites.socket != "" and sites.cached():
			preload("res://common/shell.gd").run("/usr/bin/git",["credential-cache","--socket",sites.socket,"exit"])
		sites.retire()
	sites = next
	observed_relay = next.access
	get_parent().add_child(next)
	sites.attach(self)

# The setup helper saves the same scoped revision that launch restores.
# Poll only the small local preference. Consult Keychain once per new revision.
func check_site_setup() -> void:
	if observed_relay == null or iphone == null: return
	if sites != null and sites.stopping: return
	var file := SavedFile.path("relay",client.store_home)
	if file == observed_relay.path and (not FileAccess.file_exists(file) or observed_relay.matches(observed_relay.record)): return
	# The checks start programs. Do not repeat them for a file that already failed.
	var stamp := file + FileAccess.get_file_as_string(file).left(1024)
	if stamp == failed_relay: return
	var saved := RelayAccess.new(client)
	observed_relay = saved
	if not saved.current():
		failed_relay = stamp
		return
	if not RelayAccess.Address.sites(saved.origin) and (sites == null or sites.origin() != saved.origin): return
	if not load_relay(saved,false):
		screen.say("Cannot read the saved relay. Check Keychain, then reopen PeekPal.")

func load_relay(saved: RelayAccess, start: bool) -> bool:
	if saved == null or not saved.current() or (sites != null and sites.stopping): return false
	var secret := ""
	var writer := ""
	if start or not saved.stopped():
		secret = saved.read_key()
		if not RelayAccess.suitable(saved.origin,secret): return false
		if RelayAccess.Address.sites(saved.origin):
			writer = saved.writer(saved.origin)
			if writer == "": return false
	if not saved.current() or (start and not saved.set_stopped(false)): return false
	screen.cancel_approval()
	screen.relay_url.text = saved.origin
	if sites != null and sites.origin() == saved.origin and sites.token == secret and sites.writer == writer and not saved.stopped():
		sites.access = saved
		return true
	var next := preload("res://common/sites.gd").new()
	next.access = saved
	next.use_saved(client,secret)
	install_relay(next)
	screen.sync()
	return true

func select_view(key: String, force := false) -> void:
	if not VIEWS.has(key): return
	if key != selected or force:
		cancel_receipt(false)
		var script = load("res://" + SCRIPTS[key] + ".gd")
		if script == null or not script.can_instantiate():
			push_error("View unavailable: " + key)
			return
		var previous := {}
		var questions := {}
		var stop_note := ""
		var stop_left := 0.0
		if view != null:
			questions = view.act.questions
			stop_note = view.act.stop_note
			stop_left = view.act.stop_until - view.act.clock
			previous = view.act.turns.duplicate(true)
			for t in previous.values():
				t.since -= view.act.clock
				t.touched -= view.act.clock
			if selected == "plane": view.set_photo(false)
			if project_lock: status_bar.remove_child(project_lock)
			view.free()
		selected = key
		for button in [picker, models]:
			for state in ["font_color","font_hover_color","font_pressed_color"]:
				button.add_theme_color_override(state,Color.WHITE)
		view = script.new()
		if key == "plane":
			view.photo_changed.connect(func(active):
				ui.visible = not active
				screen.visible = not active)
			view.music = music
			view.can_pop_balloons = true
			view.first = worked
		add_child(view)
		move_child(screen, -1) # The last child gets input first.
		screen.fill_keys()
		status_bar = StatusBar.new(view.foot, music, project_lock)
		if project_lock:
			var room: float = Activity.RIGHT - Activity.LEFT
			if iphone: room = (room - iphone.size.x) / 2 - 24
			for activity in [view.act,view.past]:
				activity.project_header(project_lock.project_name,room)
		view.act.turns.assign(previous)
		view.act.questions.assign(questions)
		view.act.desktop_live = true
		view.act.stop_note = stop_note
		view.act.stop_until = view.act.clock + stop_left
		view.awake_to = 1.0 if client.up else 0.0
		replay.past = view.past
		if replay.playing: replay.seek(replay.spot)
		else: resume_delivery()
		picker.select(VIEWS.keys().find(key))
		get_window().title = "PeekPal · " + (project_lock.project_name + " · " if project_lock else "") + VIEWS[key]
		footer()
	print("view ", key)

func reset_scene() -> void:
	if sites != null: sites.reset()
	clear_delivery()
	speech.cancel()
	stale_since = 0
	narrator.reset()
	replay.go_live()
	# Turns of the remaining sessions keep their start time and usage.
	var kept := {}
	for turn in client.active:
		var t: Dictionary = view.act.turns.get(turn, {})
		kept[turn] = [t.get("app", "codex"), t.get("total", {}), view.act.clock - t.since if t.has("since") else 0.0, t.get("steps", [])]
	view.act.clear()
	select_view(selected,true)
	for turn in kept:
		view.act.begin({"turn":turn,"app":kept[turn][0],"total":kept[turn][1]},kept[turn][2])
		view.act.turns[turn].steps = kept[turn][3]

func status(state: String, count: int) -> void:
	session_count = count
	codex_paused = state == "mixed"
	message = ""
	if not client.up:
		reset_scene()
		message = "Two Codex accounts in the last day · paused" if state == "mixed" else "Cannot read sessions · check access"
	view.awake_to = 1.0 if client.up else 0.0
	footer()
	print(state, " ", count)

func tune_voice() -> void:
	speech.set_level(settings.read("voice") / 100.0)
	speech.set_muted(not settings.read("play_voice"))
	speech.set_wanted(settings.read("speaker"))
	if view != null: footer()
	for key in speech.picked: speech.prefer(key, settings.read(key))

func footer() -> void:
	if not is_instance_valid(status_bar): return
	var busy: bool = replay.playing or replay.waiting
	var live := message == "" and not busy
	status_bar.offset_right = 438 if busy else 690
	status_bar.live.visible = live
	var notes := PackedStringArray()
	if live:
		var running: int = view.act.turns.size()
		if codex_paused: notes.append("Codex paused, two accounts")
		if selected in ["plane","kart"] and running > 8: notes.append("%d waiting" % (running - 8))
	elif message != "": notes.append(message)
	if view.has_method("flight_note"):
		var flight: String = view.flight_note(live)
		if flight != "": notes.append(flight)
	if sites != null and sites.note != "": notes.append(sites.note)
	view.foot.text = "  ·  ".join(notes)

func receive(event: String, data: Dictionary) -> void:
	if event in ["turn.started","user.followup","user.words","question.asked","turn.finished"]: cancel_receipt()
	if event == "user.words":
		if not client.words or selected == "kart": return
	print(event, " failed" if data.get("ok") == false else "")
	view.act.receive(event,data)
	if iphone != null: iphone.share.forward(event,data)
	if sites != null: sites.receive(event,data)
	if event == "turn.started":
		# A short task can finish in the same reader batch, before the next frame.
		if music_fade: music_fade.work(Time.get_ticks_msec())
		note_agent(data.app)
	if event == "user.words": ask(data.text, data.get("session", 0))
	if event.begins_with("turn."):
		if not replay.playing and not replay.waiting: message = ""
		footer()
		print("active ", view.act.turns.size())

func note_agent(app: String) -> void:
	if app == "" or app == worked: return
	worked = app
	agent.remember(app)

# What was asked for at launch wins for this window.
func fixed() -> bool: return client.messages in ["on", "off"]

func choose_words() -> void:
	var mode: String = client.messages if fixed() else settings.read("messages")
	if client.words != (mode == "on") or client.echo != (mode == "echo"): cancel_receipt()
	client.words = mode == "on"
	client.echo = mode == "echo"
	client.labels = client.messages == "on" if fixed() else settings.read("labels")
	Activity.signs = client.words
	Activity.events = settings.read("events")
	ToolLabel.on = client.labels
	if iphone != null: iphone.share.sync_display()
	if view == null: return
	for a in [view.act, view.past]: a.hush()
	if view.has_method("hush"): view.hush(client.words)
	if client.words or asked == "": return
	# Your message may be Living Type's headline, or wait to be.
	asked = ""; stale_since = 0
	headlines.assign(headlines.filter(func(one): return not one.yours))
	if showing.get("yours", false): showing = {}
	# The gold glyphs can still be visible after their reading time expires.
	if selected == "live-type" and not replay.playing and view.asked_story != "":
		select_view(selected, true)

func clear_delivery() -> void:
	headlines.clear()
	showing = {}

# Who said what the live headline tells.
func source() -> Dictionary:
	if narrator.model != "": return narrator.by
	return {"turn":client.telling, "app":client.speaker, "session":client.active.get(client.telling, 0)}

func enqueue_headline(text: String, yours := false) -> void:
	var by := source()
	# The turn may be over by the time its headline reaches the front of the queue.
	headlines.append({"text":text, "original":by.get("original", ""), "points":narrator.story.points(), "yours":yours, "app":by.app if not yours and by.app != "" else worked, "turn":by.turn, "session":by.get("session", 0), "asks":not yours and Chat.question(text) != ""})
	advance_delivery()

# Plane shows which of several planes said it.
func tell(turn: String) -> void:
	if "speaker" in view: view.speaker = turn

func draw_headline(text: String, points: Array, original: String) -> void:
	if selected == "plane": view.display_headline(text, points, original)
	else: view.display_headline(text, points)

# One live display decision. Replays and typed messages never become reconnect snapshots.
func present_headline(text: String, points := [], app := worked, turn: String = source().turn, original: String = source().get("original", "")) -> void:
	# A filtered replacement or a clear will never call speak() to interrupt the old line.
	if not replay.playing and speech.last != "" and speech.last != text: speech.cancel()
	tell(turn)
	draw_headline(text, points, original)
	if iphone != null: iphone.share.headline(text,points,app,turn,original)

func present() -> void:
	if showing.yours:
		view.show_message(showing.text, showing.points)
	else:
		present_headline(showing.text, showing.points, showing.app, showing.turn, showing.original)
	footer()

# A headline stays until it has been read aloud, unless your message is next or a question waits.
func voice_holds() -> bool:
	if not speech.reading() or (not headlines.is_empty() and headlines[0].yours): return false
	return showing.get("asks", false) or not headlines.any(func(one): return one.asks)

# Every headline shows. Reading each one aloud would fall behind, so of those that wait only the newest and questions are.
func gets_voice(item: Dictionary) -> bool:
	if item.yours or client.pattern.search(item.text): return false
	return not speech.listening() or item.asks or headlines.all(func(one): return one.yours)

func advance_delivery() -> void:
	if replay.playing: return
	if not showing.is_empty() and not view.headline_ready(): return
	if voice_holds(): return
	showing = {}
	while not headlines.is_empty():
		var item := headlines.pop_front() as Dictionary
		if item.yours and not view.has_method("show_message"): continue
		showing = item
		present()
		# Speak once, as the headline appears. Showing it again after a view switch stays silent.
		if gets_voice(item):
			speech.speak(item.text, true, item.session)
		return

func resume_delivery() -> void:
	if showing.get("yours", false) and not view.has_method("show_message"): showing = {}
	if not showing.is_empty(): present()
	elif not headlines.is_empty(): advance_delivery()
	else: display_live()

# An automatic switch lets the headlines of this project finish first, but a busy one must not keep the window.
func delivering() -> bool:
	return not showing.is_empty() or not headlines.is_empty() or narrator.pending != null or not narrator.queue.is_empty()

# A fresh scene owns every workspace-bound object, including speech, phone,
# narration and replay. Only the window, view choice and turn offsets carry over.
func follow_turn() -> void:
	if pending_project.is_empty() or client.worker.is_started() or client.tracker == null: return
	if replay.playing or replay.waiting or screen.cover.visible or not ui.visible or (iphone and iphone.dialog.visible): return
	if pending_project.has("file") and delivering():
		if switch_by == 0: switch_by = Time.get_ticks_msec() + 30000
		if Time.get_ticks_msec() < switch_by: return
	var item := pending_project
	pending_project = {}
	if not DirAccess.dir_exists_absolute(item.path): return
	var next = load("res://main.tscn").instantiate()
	next.destination = item
	next.automatic_view = selected
	next.automatic_model = narrator.model
	next.narrator.configure(narrator.base_url,narrator.api_key)
	next.client.tracker = client.tracker
	next.client.window_owner = client.window_owner
	# Keep the pending HTTPS request alive while the reader changes folders.
	next.sites = sites
	sites = null
	var tree := get_tree()
	var parent := get_parent()
	var main := tree.current_scene == self
	parent.remove_child(self)
	queue_free()
	parent.add_child(next)
	if main: tree.current_scene = next
	print("following ", "home" if next.client.project == next.arg("project") else "away")

func _exit_tree() -> void:
	if window_state: rest_when_minimized(true)
	if is_instance_valid(sites): sites.queue_free()
	settings.flush()

# Godot keeps rendering a minimized window. Leave the GPU to Ollama. Reading, sharing and speech go on.
func rest_when_minimized(exiting := false) -> void:
	var window := get_window()
	var rest := DisplayServer.window_get_mode(window.get_window_id()) == DisplayServer.WINDOW_MODE_MINIMIZED
	if rest != window.get_meta("resting", false):
		window.set_meta("resting", rest) # On the window, as another host can take it over.
		RenderingServer.viewport_set_active(window.get_viewport_rid(), not rest)
	elif not exiting or not window.get_meta("window_unsaved", false): return
	# Retry a failed write at shutdown, never on every frame.
	if window_state:
		var saved := window_state.remember("minimized" if rest else "normal")
		window.set_meta("window_unsaved", not saved)
		if not saved: push_warning("Could not save the window state.")

func update_music(now: int, d: float) -> void:
	if view == null: return
	var count: int = view.act.live_turns().size()
	if music_fade:
		if client.up:
			if count > 0: music_fade.work(now)
			else: music_fade.rest(now)
		music.idle_scale = music_fade.factor(now)
	# Plane drives this same player after updating its formation and Airshow.
	if selected != "plane":
		music.follow(music.for_turns(count), 0.0 if view.past.visible else settings.gain("music"), d)

func _process(d: float) -> void:
	rest_when_minimized()
	settings.step(d)
	if observed_relay != null and Time.get_ticks_msec() >= check_relay_at:
		check_relay_at = Time.get_ticks_msec() + 1500
		check_site_setup()
	if pending_project.is_empty(): switch_by = 0
	else: follow_turn.call_deferred()
	update_music(Time.get_ticks_msec(), d)
	if not showing.is_empty() or not headlines.is_empty(): advance_delivery()
	interval -= d
	if interval > 0 or request.is_empty(): return
	interval = 0.25
	if FileAccess.file_exists(request):
		var key := FileAccess.get_file_as_string(request).strip_edges()
		if client.windows: get_window().grab_focus()
		if key == "focus": key = selected
		if VIEWS.has(key):
			if client.tracker and client.tracker.locked_to == "" and not client.matches_project(arg("project")):
				pending_project = {"path":arg("project")}
				return
			select_view(key)
			if selected == key: DirAccess.remove_absolute(request)


# One source for the headline: Ollama's story while a model is on, else what agents say.
func live_text() -> String:
	return client.visible_text if narrator.model == "" else narrator.story.headline

# A readback borrows the local headline. It never enters delivery, sharing or speech streaming.
func can_acknowledge(receipt_chat := 0) -> bool:
	if not client.echo or narrator.model == "": return false
	return user_headline_free(receipt_chat)

func user_headline_free(chat: int) -> bool:
	if selected == "kart" or not pending_project.is_empty(): return false
	if replay.playing or replay.waiting or not ui.visible or not view.act.questions.is_empty(): return false
	if narrator.pending != null or not narrator.queue.is_empty() or not headlines.is_empty() or speech.busy(): return false
	if selected == "plane" and view.notice: return false
	if Chat.question(live_text()) != "" and source().get("session", 0) != chat: return false
	return showing.is_empty() or showing.yours

func acknowledge(text: String, chat: int, owners: Array) -> void:
	if not can_acknowledge(chat): return
	var job := Server.Update.new()
	receipt_job = job
	get_tree().create_timer(8.0).timeout.connect(func():
		if receipt_job == job: cancel_receipt())
	var line := await narrator.acknowledge(job, text, owners)
	if receipt_job != job: return
	receipt_job = null
	if line == "" or not can_acknowledge(chat): return
	show_user_headline(line)
	if speech.listening() and speech.engine() != "": speech.read_line(line, false, chat)

# Original previews and echoes borrow the same space without becoming agent stories.
func show_user_headline(line: String) -> void:
	receipt = line
	stale_since = 0
	showing = {}
	tell("")
	if selected == "live-type": view.show_message(line, narrator.story.points())
	else: view.show_receipt(line, narrator.story.points())

func cancel_receipt(restore := true) -> void:
	if receipt_job != null:
		receipt_job.cancel()
		receipt_job = null
	if receipt == "": return
	if not speech.live and speech.last == receipt: speech.cancel()
	receipt = ""
	if selected == "live-type":
		# Discard in-flight glyph samples as well as both halves of the transition.
		if restore: select_view(selected, true)
	else:
		view.clear_receipt()
		if restore: draw_headline(live_text(), narrator.story.points(), source().get("original",""))

# In Living Type your message is the headline, until something newer than it arrives.
func ask(text: String, chat := 0) -> void:
	if view.has_method("show_message"):
		asked = text; stale_since = Time.get_ticks_msec()
		enqueue_headline(text, true)
	elif user_headline_free(chat):
		show_user_headline(text)

func stale() -> bool:
	return stale_since > 0 and (narrator.model == "" or narrator.asked_at < stale_since)

func display_live() -> void:
	if selected == "plane" and client.passing and live_text() == "": return
	if view.has_method("show_message"):
		if stale(): view.show_message(asked, narrator.story.points()); footer(); return
		if live_text() == "" and client.passing: return # The headline stays after its turn.
	if live_text() == "": present_headline("")
	else: present_headline(live_text(), narrator.story.points())
	footer()

func style_picker(ui: CanvasLayer, button: OptionButton, left: int, right: int) -> void:
	ui.add_child(button)
	Controls.bottom_row(button, Control.PRESET_BOTTOM_RIGHT, left, right)
	button.add_theme_font_size_override("font_size",22)
	button.get_popup().add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed","hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(18)
		style.set_border_width_all(1)
		style.content_margin_left = 12
		style.content_margin_right = 10
		style.draw_center = false
		style.border_color = Color(0.7,0.8,1.0,0.35 if state == "normal" else 0.95)
		button.add_theme_stylebox_override(state,style)
