# The project observer, timeline and soundtrack outlive the selected view.
# Each window queues speech from all its projects, but only shows and shares the selected one.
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
const CONNECTING := "Connecting to your workspace…"
var startup_note := ""
var awaiting_frame := false
var codex_paused := false
var message := CONNECTING
var request := ""
var interval := 0.0
# Keep each headline with the topics it arrived with, even across a view switch.
const SPEECH_GAP_MS := 700
var headlines: Array[Dictionary] = []
var showing := {}
var local_job: Server.Update
var carried: Array[Dictionary] = [] # Revalidate in the first scan before delivery.
var switch_by := 0 # When a waiting project switch no longer waits for headlines.
var receipt := "" # The gold headline can outlast its reading interval.
var echo_queue: Array[Dictionary] = [] # Private until a validated reply fills its slot.
var receipt_job: Server.Update:
	set(value):
		receipt_job = value
		narrator.priority = value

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
	narrator.shanghainese = func(): return speech.engine() == "cosyvoice" and speech.picked.cosyvoice_zh == "shanghai"
	add_child(narrator)
	models.narrator = narrator
	style_picker(ui, picker, -244, -68) # The gear is right of it.
	style_picker(ui, models, -470, -256)
	picker.tooltip_text = "Switch view"
	client.narrator = narrator
	client.request_received.connect(acknowledge)
	client.stop_echo.connect(cancel_generation)
	narrator.summary_queued.connect(func(): enqueue_headline("", "agent"))
	narrator.summary_skipped.connect(func(): resolve_slot("agent", {}))
	client.worktree_checked.connect(queue_changes)
	client.evidence_ready.connect(narrator.generate)
	client.sources_checked.connect(discard_local)
	client.local_updates.connect(queue_local)
	narrator.suspended = func():
		# Once the front slot needs a summary, do not let a continuous
		# stream of later selected-project requests take the model first.
		return switching() or local_job != null or (showing.is_empty() and not headlines.is_empty() and headlines[0].get("summarize",false))
	narrator.changed.connect(func():
		if narrator.story.headline.is_empty():
			discard_local({})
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
			enqueue_headline(text)
		elif not client.passing and text == "":
			clear_delivery()
			if not replay.playing: display_live())
	replay.speech = speech
	replay.bind_session(client)
	client.activity.connect(receive)
	client.nearby_changed.connect(func(rows):
		view.act.show_nearby(rows)
		view.awake_to = 1.0 if client.up or not rows.is_empty() else 0.0
		footer())
	client.invalidate.connect(reset_scene)
	replay.headline.connect(func(text):
		if replay.playing:
			tell(replay.telling)
			view.display_headline(text, [], narrator.Story.redact(replay.original, replay.owners) if narrator.model != "" else ""))
	replay.switch_view.connect(func(back):
		view.switch_view(back)
		if not back: resume_delivery())
	replay.note.connect(func(text):
		if replay.waiting:
			cancel_receipt()
			dismiss_notices()
		message = text
		footer())
	if DisplayServer.get_name() != "headless": print("startup workspace")
	client.follow_project(func(key, fallback):
		if key == "project" and not destination.is_empty(): return destination.path
		return arg(key,fallback))
	client.arrival = destination
	client.switched = not destination.is_empty()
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
		if key == "qwen_fast": speech.qwen.faster_playback = settings.read(key)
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
			# A carried line may now belong to this repository. Before
			# the first scan, carried lines are already held for validation.
			if locked and not client.selected_sessions.is_empty(): discard_local(client.selected_sessions)
			elif locked: prune_local(func(_id): return false, false)
			view.act.show_nearby({})
			footer()
			screen.say("Locked to " + project_lock.project_name if locked else "Showing active chats across projects"))
		client.project_started.connect(func(item):
			pending_project = {} if item.here else item
			if not item.here: cancel_receipt())
	if OS.get_name() in ["macOS", "Windows"] and client.uid != "" and client.project.is_absolute_path() and arg("session") == "":
		iphone = preload("res://common/iphone/button.gd").new()
		ui.add_child(iphone)
		iphone.attach(client)
	add_child(speech)
	speech.active_chats = func():
		var active := []
		for id in view.act.nearby: active.append(id.trim_prefix("local-").to_int())
		for turn in view.act.live_turns(): active.append(client.active.get(turn.id, 0))
		if narrator.pending != null: active.append(narrator.pending.session)
		for request in narrator.queue: active.append(request.get("by", {}).get("session", 0))
		for question in view.act.questions.values(): active.append(question.get("session", 0))
		for item in headlines:
			if item.get("session",0) != 0: active.append(item.session)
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
	if DisplayServer.get_name() != "headless": print("startup graphics")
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
	narrator.prepare_model()
	for menu in [models, screen.headline_source]:
		menu.picked.connect(func(name):
			narrator.prepare_model()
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

	if DisplayServer.get_name() != "headless":
		awaiting_frame = true
		refresh_startup()
		if awaiting_frame: RenderingServer.frame_post_draw.connect(finish_startup, CONNECT_ONE_SHOT)

# Warmup runs independently. A minimized viewport may never draw a frame.
func finish_startup() -> void:
	if not awaiting_frame: return
	awaiting_frame = false
	print("startup minimized" if get_window().mode == Window.MODE_MINIMIZED else "startup ready")

func refresh_startup() -> void:
	if awaiting_frame and get_window().mode == Window.MODE_MINIMIZED: finish_startup()
	var ollama := narrator.loading != null and narrator.base_url == narrator.OLLAMA
	var qwen := speech.qwen.on and not speech.qwen.loaded and speech.listening() and speech.engine() == "qwen"
	var phase := "workspace" if message == CONNECTING else "graphics"
	var note := CONNECTING if message == CONNECTING else ""
	if ollama or qwen:
		phase = "both" if ollama and qwen else ("ollama" if ollama else "qwen")
		note = "Starting Ollama and Qwen…" if ollama and qwen else ("Starting Ollama…" if ollama else "Starting Qwen…")
	if note == startup_note: return
	startup_note = note
	if awaiting_frame: print("startup ", phase)
	footer()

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
		screen.say("Cannot read the saved relay. Check permissions, then reopen PeekPal.")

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
		var script = load("res://" + SCRIPTS[key] + ".gd")
		if script == null or not script.can_instantiate():
			push_error("View unavailable: " + key)
			return
		var nearby := {}
		var previous := {}
		var questions := {}
		var stop_note := ""
		var stop_left := 0.0
		if view != null:
			nearby = view.act.nearby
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
		view.act.repository_label = client.repository_label
		view.act.show_nearby(nearby)
		view.act.turns.assign(previous)
		view.act.questions.assign(questions)
		view.act.desktop_live = true
		view.act.stop_note = stop_note
		view.act.stop_until = view.act.clock + stop_left
		view.awake_to = 1.0 if client.up or not nearby.is_empty() else 0.0
		replay.past = view.past
		if replay.playing: replay.seek(replay.spot)
		else: resume_delivery()
		picker.select(VIEWS.keys().find(key))
		get_window().title = "PeekPal · " + (project_lock.project_name + " · " if project_lock else "") + VIEWS[key]
		footer()
	print("view ", key)

func reset_scene() -> void:
	if sites != null: sites.reset()
	# Invalidate pending summaries before cancelling Echo can release them.
	narrator.reset()
	clear_delivery()
	if showing.is_empty(): speech.cancel()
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
	speech.qwen.faster_playback = settings.read("qwen_fast")
	speech.set_level(settings.read("voice") / 100.0)
	speech.set_muted(not settings.read("play_voice"))
	if not speech.listening(): discard_local({})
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
		var running: int = view.act.visible_turns().size()
		if startup_note != "": notes.append(startup_note)
		if codex_paused: notes.append("Codex paused, two accounts")
		if selected in ["plane","kart"] and running > 8: notes.append("%d waiting" % (running - 8))
	elif message == CONNECTING and startup_note != "": notes.append(startup_note)
	elif message != "": notes.append(message)
	if view.has_method("flight_note"):
		var flight: String = view.flight_note(live)
		if flight != "": notes.append(flight)
	if sites != null and sites.note != "": notes.append(sites.note)
	view.foot.text = "  ·  ".join(notes)

func receive(event: String, data: Dictionary) -> void:
	if event == "user.words":
		if client.words and can_read_user(): enqueue_headline(data.text, "user", data.get("session", 0))
		return # Deliver only the headline, never a second cockpit label.
	print(event, " failed" if data.get("ok") == false else "")
	view.act.receive(event,data)
	if iphone != null: iphone.share.forward(event,data)
	if sites != null: sites.receive(event,data)
	if event == "turn.started":
		# A short task can finish in the same reader batch, before the next frame.
		if music_fade: music_fade.work(Time.get_ticks_msec())
		note_agent(data.app)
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
	Activity.signs = mode == "on"
	Activity.events = settings.read("events")
	ToolLabel.on = client.labels
	if iphone != null: iphone.share.sync_display()
	if view == null: return
	for a in [view.act, view.past]: a.hush()
	if view.has_method("hush"): view.hush(client.words)

func clear_delivery() -> void:
	# Clear the entire live headline on access loss before removing individual receipts.
	if not client.up and view != null and not replay.playing: view.display_headline("")
	cancel_receipt()
	headlines.assign(headlines.filter(func(item): return item.kind == "local"))
	if showing.get("kind") != "local": showing = {}

# Lock, mute and a revoked reader must stop even a request that is still
# checking the model. Do not disturb another chat at the front of the queue.
func discard_local(eligible: Dictionary) -> void:
	prune_local(func(id): return eligible.has(id))

func prune_local(keep: Callable, checked := true) -> void:
	if checked: carried.assign(carried.filter(func(item): return keep.call(item.session)))
	headlines.assign(headlines.filter(func(item): return item.kind != "local" or keep.call(item.session)))
	if local_job and not keep.call(local_job.session):
		local_job.cancel()
		local_job = null
	if showing.get("kind") == "local" and not keep.call(showing.session):
		showing = {}
		if not replay.playing: speech.cancel()

func queue_local(updates: Array, last: bool) -> void:
	if not speech.listening():
		for update in updates:
			if update.file == pending_project.get("file"):
				pending_project.muted_until = client.tracker.sources[update.file].offset
		return
	if not carried.is_empty():
		headlines = carried + headlines
		carried.clear()
	# A free window reads the opening turn in its new scene. When busy,
	# queue the reply here instead and resume after the bytes already read.
	var immediate := last and not delivering() and can_switch() and pending_project.has("file") and updates.all(func(u): return u.file == pending_project.file)
	for update in updates:
		if update.file == pending_project.get("file"):
			if immediate: continue
			pending_project.offset = client.tracker.sources[update.file].offset
		if update.text == "":
			prune_local(func(id): return id != update.session)
			continue
		headlines.append(local_line(update.text,update.session,narrator.model != "",update.question))
	advance_delivery()

func local_line(text: String, session: int, summarize: bool, question := "") -> Dictionary:
	return {"kind":"local","session":session,"text":text,"summarize":summarize,"question":question,"asks":false}

# Generate only at the front. The selected project's story, cache and Echo
# never see this chat. An unanswered question keeps its own wording.
func summarize_local(item: Dictionary) -> void:
	var job := Server.Update.new()
	job.session = item.session
	job.independent = true
	local_job = job
	var line := await narrator.single_headline(job,item.text,client.window_owner,item.question)
	if local_job != job: return
	local_job = null
	if line != "":
		item.text = line
		item.summarize = false
	else: headlines.erase(item)

# Who said what the live headline tells.
func source() -> Dictionary:
	if narrator.model != "": return narrator.by
	return {"turn":client.telling, "app":client.speaker, "session":client.active.get(client.telling, 0)}

func enqueue_headline(text: String, kind := "agent", chat := 0, label := "", audible := true) -> void:
	var item := {"text":text, "kind":kind, "app":"", "turn":"", "original":"",
		"session":chat, "points":[], "asks":false, "label":label, "audible":audible}
	if kind == "user": item.points = narrator.story.points()
	if kind == "agent":
		var by := source()
		item.original = by.get("original", "")
		item.app = by.app if by.app != "" else worked
		item.turn = by.turn
		item.session = by.get("session", 0)
		item.points = narrator.story.points()
		item.asks = Chat.question(text) != ""
		# A generated reply fills the slot reserved by summary_queued.
		# A second change notification alone cannot create another message.
		if text != "" and narrator.model != "":
			resolve_slot("agent", item)
			return
	headlines.append(item)
	advance_delivery()

# Both producers finish their own requests in order. A rejected line releases
# only its reservation, even if another update arrived while it was generating.
func resolve_slot(kind: String, replacement: Dictionary) -> void:
	for i in headlines.size():
		if headlines[i].kind != kind or headlines[i].text != "": continue
		if replacement.is_empty(): headlines.remove_at(i)
		else: headlines[i] = replacement
		advance_delivery()
		if kind == "agent": start_echo()
		return

# Plane shows which of several planes said it.
func tell(turn: String) -> void:
	if "speaker" in view: view.speaker = turn

func headline_project() -> String:
	var activity: Activity = view.act
	if not activity.show_repository_names(activity.working_elsewhere, activity.asking_elsewhere, true): return ""
	return "" if client.pattern.search(activity.repository_label) else activity.repository_label

# Keep the raw headline as the identity for sharing, cancellation and replay.
func present_headline(text: String, points := [], app := worked, turn: String = source().turn, original: String = source().get("original", ""), kind := "", label := "") -> void:
	# A filtered replacement or a clear will never call speak() to interrupt the old line.
	if not replay.playing and showing.get("kind") != "local" and speech.last != "" and speech.last != text: speech.cancel()
	tell(turn)
	receipt = text if kind == "user" else ""
	var title := label if selected == "plane" and label != "" else text
	var project := headline_project() if title != "" and kind != "notice" else ""
	if selected == "plane" and project != "":
		view.display_headline(title, points, original, kind, project)
	else:
		view.display_headline(project + " · " + title if project != "" else title, points, original, kind)
	if iphone != null: iphone.share.headline(text,[] if kind == "user" else points,app,turn,original,kind)

func present() -> void:
	if showing.kind == "local": return
	present_headline(showing.text, showing.points, showing.app, showing.turn, showing.original, showing.kind, showing.label)
	footer()

func voice_holds() -> bool:
	if showing.is_empty(): return false
	if speech.reading(showing.kind == "local"):
		showing.reading = true
		return true
	if showing.kind != "local" and sites != null and sites.voice.holding(showing.text): return true
	# Start the pause once, after playback drains. An unclaimed offer stays silent.
	if showing.erase("reading"):
		showing.resume_at = Time.get_ticks_msec() + SPEECH_GAP_MS
	return Time.get_ticks_msec() < showing.get("resume_at", 0)

func advance_delivery() -> void:
	if replay.playing or voice_holds() or switching() or local_job or not carried.is_empty(): return
	if not showing.is_empty() and showing.kind != "local" and not view.headline_ready(): return
	var kind: String = showing.get("kind", "")
	showing = {}
	if kind == "notice" and (headlines.is_empty() or headlines[0].kind == "user"):
		if client.reminders.is_empty() or not headlines.is_empty(): restore_notice()
	if headlines.is_empty() or headlines[0].text == "": return
	var local: bool = headlines[0].kind == "local"
	if local and headlines[0].summarize:
		if narrator.pending == null: summarize_local(headlines[0])
		return
	showing = headlines.pop_front()
	present()
	# One playback path. Only selected headlines can request remote audio.
	var audible: bool = speech.listening() if local else showing.audible or not speech.listening()
	if audible and not client.pattern.search(showing.text):
		speech.speak(showing.text, not local, showing.session)
		if speech.reading(local): showing.reading = true

func resume_delivery() -> void:
	if not showing.is_empty(): present()
	elif not headlines.is_empty(): advance_delivery()
	else: display_live()

# An automatic switch lets the headlines of this project finish first, but a busy one must not keep the window.
func delivering() -> bool:
	return not showing.is_empty() or not headlines.is_empty() or narrator.pending != null or not narrator.queue.is_empty()

func can_switch() -> bool:
	return not (replay.playing or replay.waiting or screen.cover.visible or not ui.visible or (iphone and iphone.dialog.visible))

func switching() -> bool:
	return switch_by > 0 and Time.get_ticks_msec() >= switch_by and pending_project.has("file") and can_switch()

# At the deadline only the current line and request may finish. Every
# unstarted agent slot retains its position, without carrying a project story.
func carry_lines(next: Node) -> void:
	next.speech.rotations = speech.rotations
	if not speech.listening(): return
	var queued := 0
	for item in headlines:
		if item.kind == "local": next.carried.append(item)
		elif item.kind == "agent":
			if item.text != "": next.carried.append(local_line(item.text,item.session,false))
			elif queued < narrator.queue.size():
				var request: Dictionary = narrator.queue[queued]
				queued += 1
				var by: Dictionary = request.by
				if by.original != "": next.carried.append(local_line(by.original,by.session,true,request.sessions[0].get("asks","")))

# A fresh scene owns every workspace-bound object, including phone,
# narration and replay. Keep window-wide cooldowns, never queued notices.
func follow_turn() -> void:
	if pending_project.is_empty() or client.worker.is_started() or client.tracker == null: return
	if not can_switch() or not carried.is_empty(): return
	if not client.tracker.selectable(client,pending_project.path):
		pending_project = {}
		return
	if pending_project.has("file") and delivering():
		if switch_by == 0: switch_by = Time.get_ticks_msec() + 30000
		if Time.get_ticks_msec() < switch_by or voice_holds() or narrator.pending or local_job: return
	var item := pending_project
	pending_project = {}
	if speech.listening() and item.has("muted_until"):
		item.offset = maxi(item.offset,item.muted_until)
	var next = load("res://main.tscn").instantiate()
	next.destination = item
	next.automatic_view = selected
	next.automatic_model = narrator.model
	next.narrator.configure(narrator.base_url,narrator.api_key)
	next.client.tracker = client.tracker
	next.client.numbers = client.numbers
	if item.has("file"): carry_lines(next)
	next.client.window_owner = client.window_owner
	next.reminder_cooldowns = reminder_cooldowns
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
	if awaiting_frame or startup_note != "": refresh_startup()
	settings.step(d)
	if observed_relay != null and Time.get_ticks_msec() >= check_relay_at:
		check_relay_at = Time.get_ticks_msec() + 1500
		check_site_setup()
	if pending_project.is_empty(): switch_by = 0
	else: follow_turn.call_deferred()
	if narrator.pending == null and not narrator.queue.is_empty(): narrator.drain()
	update_music(Time.get_ticks_msec(), d)
	if not showing.is_empty() or not headlines.is_empty(): advance_delivery()
	if not client.reminders.is_empty(): remind()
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

func restore_notice() -> void:
	if selected == "plane" and view.notice:
		var old: Dictionary = view.previous
		present_headline(old.get("text",""), old.get("points",[]), worked, source().turn, old.get("excerpt",""))
	else:
		present_headline(live_text(), narrator.story.points())

func dismiss_notices() -> void:
	client.reminders.clear()
	if selected == "plane": view.clear_notices()
	if showing.get("kind") != "notice": return
	showing = {}
	if selected == "plane" and not view.notice: return
	speech.cancel()
	restore_notice()

const REMINDER_INTERVAL_MS := 15 * 60 * 1000
var reminder_clock := Time.get_ticks_msec
var reminder_cooldowns := {}

func queue_changes(info: Dictionary) -> void:
	# Observe clean checkouts and new commits even while notices are hidden.
	var last: Dictionary = reminder_cooldowns.get(info.tree, {})
	if info.files == 0 or last.get("tip") != info.tip:
		reminder_cooldowns.erase(info.tree)
	elif reminder_clock.call() < last.until:
		return
	var pending := client.reminders.find_custom(func(one): return one.tree == info.tree)
	if info.files == 0:
		if pending >= 0: client.reminders.remove_at(pending)
		return
	if replay.playing or replay.waiting or (selected == "plane" and (view.photo or view.pops != view.live)): return
	info.audible = speech.listening()
	if pending >= 0: client.reminders[pending] = info
	else: client.reminders.append(info)

# Keep each worktree check behind the turn’s pending model updates.
func remind() -> void:
	if client.reminders.is_empty() or replay.playing or replay.waiting: return
	if not speech.listening():
		for entry in client.reminders: entry.audible = false
	if speech.busy() or delivering() or not pending_project.is_empty() or not view.headline_ready(): return
	if sites != null and not sites.voice.line.is_empty() and sites.voice.listening(): return
	var info: Dictionary = client.reminders.pop_front()
	# A notice can wait behind speech or be discarded before it reaches the screen.
	reminder_cooldowns[info.tree] = {"tip":info.tip, "until":reminder_clock.call() + REMINDER_INTERVAL_MS}
	var branch: String = info.label
	if branch.begins_with("detached ") or "…" in branch or client.pattern.search(branch): branch = ""
	var repo: String = info.get("repo", "")
	if client.pattern.search(repo): repo = ""
	var chinese: bool = narrator.language == "zh" or speech.han.search(branch) != null or speech.han.search(repo) != null
	var label := branch if branch != "" else ("工作树 %d" if chinese else "worktree %d") % info.id
	var count := "%d uncommitted %s" % [info.files, "file" if info.files == 1 else "files"]
	if chinese: count = "%d 个文件尚未提交" % info.files
	var title := label + " · " + count if chinese else count + " on " + label
	var unmerged: int = info.get("unmerged", 0)
	if unmerged > 0:
		var extra := "%d %s not merged into main" % [unmerged, "branch" if unmerged == 1 else "branches"]
		if chinese: extra = "%d 个分支尚未合并到 main" % unmerged
		title += " · " + extra
		count += ("，" if chinese else " and ") + extra
	var spoken := "有 " + count + "。" if chinese else "You have " + count + "."
	if repo != "":
		title = repo + " · " + title
		spoken = repo + " " + spoken if chinese else repo + " has " + count + "."
	enqueue_headline(spoken, "notice", info.get("reader", 0), title, info.audible)

func can_read_user() -> bool:
	return (client.words or client.echo) and not replay.playing and not replay.waiting and pending_project.is_empty() and not (selected == "plane" and view.photo)

func can_acknowledge(chat := 0) -> bool:
	if not client.echo or narrator.model == "" or not can_read_user(): return false
	if not ui.visible or not view.act.questions.is_empty() or headlines.any(func(one): return one.asks): return false
	return Chat.question(live_text()) == "" or source().get("session", 0) == chat

# Reserve the voice slot before a fast agent answer can overtake the acknowledgment.
func acknowledge(text: String, chat: int, owners: Array) -> void:
	if not can_acknowledge(chat): return
	echo_queue.append({"text":text,"owners":owners})
	enqueue_headline("", "user", chat)
	await start_echo()

func start_echo(previous: Server.Update = null) -> void:
	if receipt_job != previous: return
	if echo_queue.is_empty():
		receipt_job = null
		return
	# Let an earlier summary finish before starting the next generation budget.
	for item in headlines:
		if item.text != "": continue
		if item.kind != "user":
			receipt_job = null
			return
		break
	var request: Dictionary = echo_queue.pop_front()
	var job := Server.Update.new()
	receipt_job = job
	var ready := await narrator.prepare_model()
	if receipt_job != job: return
	if not ready or not can_read_user():
		finish_echo("")
		return
	get_tree().create_timer(8.0).timeout.connect(func():
		if receipt_job == job:
			job.cancel()
			finish_echo(""))
	var line := await narrator.acknowledge(job, request.text, request.owners)
	if receipt_job == job: finish_echo(line if can_read_user() else "")

func finish_echo(line: String) -> void:
	var replacement := {}
	if line != "":
		for item in headlines:
			if item.kind == "user" and item.text == "":
				replacement = item.duplicate()
				replacement.text = line
				break
	resolve_slot("user", replacement)
	# Transfer the single model slot directly to an adjacent Echo. Releasing it
	# first would wake a later summary before the next acknowledgment.
	start_echo(receipt_job)

func cancel_generation() -> void:
	echo_queue.clear()
	if receipt_job != null: receipt_job.cancel()
	headlines.assign(headlines.filter(func(item): return item.get("kind") != "user" or item.text != ""))
	receipt_job = null

func cancel_receipt() -> void:
	cancel_generation()
	headlines.assign(headlines.filter(func(item): return item.get("kind") != "user"))
	if showing.get("kind") == "user":
		showing = {}
		speech.cancel()
	if view == null: return
	if selected != "live-type": view.clear_receipt()
	if receipt == "": return
	receipt = ""
	if selected == "live-type": select_view(selected, true)
	else: present_headline(live_text(), narrator.story.points())

func display_live() -> void:
	if showing.get("kind") == "user": return
	if selected in ["plane", "live-type"] and client.passing and live_text() == "": return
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
