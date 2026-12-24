# One project observer and one timeline outlive the selected scene.
extends Node
const Controls := preload("res://common/controls.gd")
const ModelChoice := preload("res://common/model_choice.gd")
const VIEWS := {"plane":"Plane", "voyage":"Voyage", "kart":"Kart", "live-type":"Living Type"}
const SCRIPTS := {"plane":"plane_view", "voyage":"voyage_view", "kart":"kart_view", "live-type":"type_view"}
var client := preload("res://common/session.gd").new()
var replay := preload("res://common/replay.gd").new()
var picker := OptionButton.new()
var narrator := preload("res://common/ollama.gd").new()
var models := preload("res://common/model_picker.gd").new()
var view
var selected := ""
var session_count := 0
var codex_paused := false
var message := "Reading sessions…"
var request := ""
var interval := 0.0
var silent := false # A story came while no agent had anything on screen.
var remembered := "" # The model to start with, until it runs or something is picked in the menu.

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
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	narrator.unsafe = client.pattern
	add_child(narrator)
	models.narrator = narrator
	style_picker(ui, picker, -204, -28)
	style_picker(ui, models, -430, -216)
	picker.tooltip_text = "Switch view"
	client.narrator = narrator
	client.evidence_ready.connect(narrator.generate)
	client.narration.connect(func(_text): silent = false) # Before the replay, which redraws on it.
	narrator.changed.connect(func():
		if client.visible_text == "": silent = true
		if narrator.story.headline.is_empty():
			# Changing models must also discard any old animated text.
			if view != null: select_view(selected,true)
		elif not replay.playing: display_live())
	for label in VIEWS.values(): picker.add_item(label)
	picker.item_selected.connect(func(index): select_view(VIEWS.keys()[index]))
	replay.bind_session(client)
	client.activity.connect(receive)
	client.invalidate.connect(reset_scene)
	replay.headline.connect(func(text):
		if replay.playing: view.display_headline(text)
		else: display_live())
	replay.switch_view.connect(func(back):
		view.switch_view(back)
		if not back and has_story(): display_live())
	replay.note.connect(func(text):
		message = text
		footer())
	client.status.connect(status)
	select_view(arg("view","plane"))
	client.follow_project(arg)
	var choice := ModelChoice.new(client.project, client.store_home, client.uid)
	models.picked.connect(func(name):
		remembered = ""
		if not choice.remember(name): push_warning("Could not save the model choice."))
	remembered = narrator.DEFAULT if arg("ollama") == "on" else choice.recall()
	if remembered != "":
		print("narrator checking")
		narrator.discover(remembered)
	else: print("narrator off")

func select_view(key: String, force := false) -> void:
	if not VIEWS.has(key): return
	if key != selected or force:
		var script = load("res://" + SCRIPTS[key] + ".gd")
		if script == null or not script.can_instantiate():
			push_error("View unavailable: " + key)
			return
		var previous := {}
		if view != null:
			previous = view.act.turns.duplicate(true)
			for t in previous.values():
				t.since -= view.act.clock
				t.touched -= view.act.clock
			view.free()
		selected = key
		for button in [picker, models]:
			for state in ["font_color","font_hover_color","font_pressed_color"]:
				button.add_theme_color_override(state,Color.WHITE)
		view = script.new()
		add_child(view)
		view.foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		view.foot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		view.foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Controls.bottom_row(view.foot, Control.PRESET_BOTTOM_LEFT, 48, 438)
		view.act.turns.assign(previous)
		view.awake_to = 1.0 if client.up else 0.0
		replay.past = view.past
		if replay.playing: replay.seek(replay.spot)
		else: display_live()
		picker.select(VIEWS.keys().find(key))
		get_window().title = "PeekPal · " + VIEWS[key]
		footer()
	print("view ", key)

func reset_scene() -> void:
	narrator.reset()
	replay.go_live()
	# Turns of the remaining sessions keep their start time and usage.
	var kept := {}
	for turn in client.active:
		var t: Dictionary = view.act.turns.get(turn, {})
		kept[turn] = [t.get("app", "codex"), t.get("total", {}), view.act.clock - t.since if t.has("since") else 0.0]
	view.act.clear()
	select_view(selected,true)
	for turn in kept:
		view.act.begin({"turn":turn,"app":kept[turn][0],"total":kept[turn][1]},kept[turn][2])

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

func footer() -> void:
	var count := "%d session%s" % [session_count,"" if session_count == 1 else "s"]
	view.foot.text = message if message != "" else "LIVE   ·   %s   ·   %d active" % [count,view.act.turns.size()]
	if message == "" and codex_paused: view.foot.text += "   ·   Codex paused, two accounts"
	if message == "" and selected in ["plane","kart"] and view.act.turns.size() > 8:
		view.foot.text += "   ·   %d waiting" % (view.act.turns.size() - 8)

	if message == "" and not replay.playing and has_story() and live_text() != "":
		view.foot.text += "   ·   Ollama"

func receive(event: String, data: Dictionary) -> void:
	if event == "user.words" and selected != "plane": return
	print(event, " failed" if data.get("ok") == false else "")
	view.act.receive(event,data)
	if event in ["turn.started","user.followup"]: check_model()
	if event.begins_with("turn."):
		if not replay.playing and not replay.waiting: message = ""
		footer()
		print("active ", view.act.turns.size())

# Ollama may not have been ready when the window opened. A message is a good time to look again.
func check_model() -> void:
	if narrator.model != "": remembered = ""
	if remembered != "" and not models.get_popup().visible: narrator.discover(remembered)

func _process(d: float) -> void:
	interval -= d
	if interval > 0 or request.is_empty(): return
	interval = 0.25
	if FileAccess.file_exists(request):
		var key := FileAccess.get_file_as_string(request).strip_edges()
		if VIEWS.has(key):
			select_view(key)
			if selected == key: DirAccess.remove_absolute(request)


# What agents say is the headline, and Ollama adds the topics beside it. Only a story that is written while
# no agent's words are up has the headline, until an agent speaks.
func live_text() -> String:
	return client.visible_text if client.visible_text != "" else narrator.story.headline if silent else ""

func display_live() -> void:
	if live_text() == "": view.display_headline("")
	else: view.display_headline(live_text(), narrator.story.streams, narrator.story.context)
	footer()

func has_story() -> bool: return not narrator.story.headline.is_empty()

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
