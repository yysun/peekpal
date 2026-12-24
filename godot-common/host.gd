# One project observer and one timeline outlive the selected scene.
extends Node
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
	style_picker(ui, picker, -12)
	style_picker(ui, models, -72)
	picker.tooltip_text = "Switch view"
	client.narration.connect(narrator.update)
	narrator.changed.connect(func():
		if not replay.playing: view.display_headline(live_text()))
	if arg("ollama") == "on":
		print("narrator checking")
		narrator.discover(true)
	else: print("narrator off")
	for label in VIEWS.values(): picker.add_item(label)
	picker.item_selected.connect(func(index): select_view(VIEWS.keys()[index]))
	replay.bind_session(client)
	client.activity.connect(receive)
	client.invalidate.connect(reset_scene)
	replay.headline.connect(func(text): view.display_headline(text if replay.playing else live_text()))
	replay.switch_view.connect(func(back):
		view.switch_view(back))
	replay.note.connect(func(text):
		message = text
		footer())
	client.status.connect(status)
	select_view(arg("view","plane"))
	client.follow_project(arg)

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
		view = script.new()
		add_child(view)
		view.act.turns.assign(previous)
		view.awake_to = 1.0 if client.up else 0.0
		replay.past = view.past
		if replay.playing: replay.seek(replay.spot)
		else: view.display_headline(live_text())
		picker.select(VIEWS.keys().find(key))
		get_window().title = "PeekPal · " + VIEWS[key]
		footer()
	print("view ", key)

func reset_scene() -> void:
	narrator.update("")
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

func receive(event: String, data: Dictionary) -> void:
	print(event, " failed" if data.get("ok") == false else "")
	view.act.receive(event,data)
	if event.begins_with("turn."):
		if not replay.playing and not replay.waiting: message = ""
		footer()
		print("active ", view.act.turns.size())

func _process(d: float) -> void:
	interval -= d
	if interval > 0 or request.is_empty(): return
	interval = 0.25
	if FileAccess.file_exists(request):
		var key := FileAccess.get_file_as_string(request).strip_edges()
		if VIEWS.has(key):
			select_view(key)
			if selected == key: DirAccess.remove_absolute(request)


func live_text() -> String:
	return client.visible_text if narrator.headline.is_empty() else narrator.headline

func style_picker(ui: CanvasLayer, button: OptionButton, bottom: int) -> void:
	ui.add_child(button)
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.offset_left = -285
	button.offset_right = -58
	button.offset_top = bottom - 50
	button.offset_bottom = bottom
	button.add_theme_font_size_override("font_size",24)
	button.get_popup().add_theme_font_size_override("font_size",24)
	button.add_theme_color_override("font_color", Color.WHITE)
	for state in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(18)
		style.set_border_width_all(1)
		style.content_margin_left = 20
		style.content_margin_right = 14
		style.bg_color = Color(0.04,0.08,0.16,0.76 if state == "normal" else 0.95)
		style.border_color = Color(0.7,0.8,1.0,0.55)
		button.add_theme_stylebox_override(state,style)
