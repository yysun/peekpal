# The settings screen, over any view. Escape or the gear opens it while live. Every change applies at once.
# A full-window control takes the mouse, and keys stop here before the view and the replay see them.
extends CanvasLayer
const City := preload("res://plane/city.gd")
const AMBER := Color(1.0, 0.74, 0.40)
const QUIET := Color(0.84, 0.88, 0.95)
const PAGES := ["Home", "Sound", "Headlines", "Voice", "Messages", "Controls", "Relay", "Shortcuts"]
const YOURS := {
	"on":"Show and read the start of your message. Connected phones and web viewers receive it too.",
	"echo":"Show and read a local model’s acknowledgment. Connected phones and web viewers receive it too.",
	"off":"Hide your messages and skip spoken acknowledgments."}
const REGIONS := ["All", "Africa", "Asia", "Europe", "North America", "South America", "Oceania"]
const CAMERA := [["Drag", "Look around"], ["Scroll or pinch", "Zoom"], ["R or double-click", "Back to the usual camera"]]
const PLANE := [["Click a plane", "Follow it, with a solo stunt. Click again to chain"], ["Double-click sky", "Show the Git changes balloon"], ["Space", "Group stunt"], ["Q", "Airshow, again to stop"], ["H", "Fly home, again to move on"], ["I", "Toggle flight instruments"], ["P", "Toggle photo mode"]]
const SOUND := [["−  +", "Main volume"]]
const REPLAY := [["1  2  3", "Replay the last hour, day or week"], ["Space", "Pause or play the replay"], ["Escape", "Settings, or leave a replay"]]
var host: Node
var gear := Button.new()
var cover := ColorRect.new()
var tabs: Array[Button] = []
var pages: Array[Control] = []
var zone := [] # The time zone's city, read when the screen opens.
var now := Label.new()
var search := LineEdit.new()
var list := ItemList.new()
var region := "All"
var regions := {}
var sliders := {}
var amounts := {}
var sound_playback := {}
var voice_playback := {}
var speakers := {}
var qwen_fast := {}
var no_kokoro: Label
var heavy: Label
var chinese_label: Label
var installed := {} # A list of voices per language.
var yours := {}
var yours_text: Label
var labels := {}
var events := {}
var headline_source := preload("res://common/model_picker.gd").new()
var headline_url := LineEdit.new()
var headline_key := LineEdit.new()
var headline_apply := Button.new()
var headline_note: Label
var languages := {}
var languages_text: Label
var launched: Label
var keys := GridContainer.new()
var shortcuts := {}
var shortcut_note: Label
var installer := Thread.new()
var relay_url := LineEdit.new()
const Approval := preload("res://common/relay_approval.gd")
var approval: Approval
var relay_copy := Button.new()
var relay_code := Button.new()
var pair_browser := Button.new()
var pair_request: HTTPRequest
var pair_owner: Node
var pair_until := 0
var relay_instruction: Label
var relay_save := Button.new()
var relay_note: Label
var relay_error: Label
var stop_sites := Button.new()
var relay_advanced := Button.new()
var relay_options := VBoxContainer.new()
var relay_forget := Button.new()
var reset := Button.new()
var sure := 0.0 # Seconds left to confirm the reset.
var saved := Label.new()
var font := SystemFont.new()
var notice := Label.new()
var fade: Tween

func _ready() -> void:
	layer = 20
	font.font_names = ["Avenir Next", "Segoe UI", "Helvetica Neue"]; font.font_weight = 600
	add_child(notice)
	notice.add_theme_font_override("font", font)
	notice.add_theme_font_size_override("font_size", 24)
	notice.add_theme_constant_override("outline_size", 6)
	notice.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.16))
	notice.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	notice.offset_top = -108
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(gear)
	gear.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	gear.offset_left = -58; gear.offset_right = -22; gear.offset_top = -51; gear.offset_bottom = -15
	gear.focus_mode = Control.FOCUS_NONE; gear.flat = true; gear.tooltip_text = "Settings (Escape)"
	gear.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gear.pressed.connect(open)
	gear.draw.connect(draw_gear)
	add_child(cover); cover.hide()
	cover.color = Color(0.01, 0.02, 0.06, 0.55)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.theme = look()
	var middle := CenterContainer.new(); cover.add_child(middle); middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new(); panel.custom_minimum_size = Vector2(1180, 900); middle.add_child(panel)
	var all := VBoxContainer.new(); all.add_theme_constant_override("separation", 28); panel.add_child(all)
	var top := HBoxContainer.new(); all.add_child(top)
	var title := text("Settings", 44, Color.WHITE); title.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(title)
	var close_it := Button.new(); close_it.text = "Close"; close_it.pressed.connect(close); top.add_child(close_it)
	var body := HBoxContainer.new(); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; body.add_theme_constant_override("separation", 44); all.add_child(body)
	var side := VBoxContainer.new(); side.custom_minimum_size.x = 220; side.add_theme_constant_override("separation", 12); body.add_child(side)
	var group := ButtonGroup.new()
	for i in PAGES.size():
		var tab := Button.new(); tab.text = PAGES[i]; tab.toggle_mode = true; tab.button_group = group; tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.pressed.connect(show_page.bind(i)); side.add_child(tab); tabs.append(tab)
		var page := VBoxContainer.new(); page.add_theme_constant_override("separation", 18); page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(page); pages.append(page)
	build_relay(pages[6])
	build_shortcuts(pages[7])
	build_home(pages[0]); build_sound(pages[1]); build_headlines(pages[2]); build_voice(pages[3]); build_messages(pages[4])
	keys.columns = 2; keys.add_theme_constant_override("h_separation", 48); keys.add_theme_constant_override("v_separation", 16); pages[5].add_child(keys)
	var low := HBoxContainer.new(); all.add_child(low)
	saved.add_theme_color_override("font_color", AMBER); saved.size_flags_horizontal = Control.SIZE_EXPAND_FILL; low.add_child(saved)
	reset.pressed.connect(ask_reset); low.add_child(reset)
	host.settings.changed.connect(func(_key): if cover.visible: sync())
	show_page(0)

func build_shortcuts(page: Control) -> void:
	page.add_child(text("Add PeekPal to", 36, Color.WHITE))
	page.add_child(text("Each shortcut opens the latest release.", 24, QUIET))
	var rows := GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 26)
	rows.add_theme_constant_override("v_separation", 28)
	page.add_child(rows)
	for item in [
		["codex", "Codex toolbar", "Add a Run action to this project’s .codex folder. You can share it through Git."],
		["claude", "Claude Code", "Type /peekpal in any local project to open PeekPal there."],
		["desktop", "Desktop", "Open PeekPal without a project and follow new tasks automatically."]]:
		var button := Button.new()
		button.text = item[1]
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.pressed.connect(add_shortcut.bind(item[0]))
		rows.add_child(button)
		shortcuts[item[0]] = button
		var description := text(item[2], 24, QUIET)
		description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rows.add_child(description)
	var project := text("Current folder  ·  " + str(host.client.label), 23, QUIET)
	project.max_lines_visible = 2
	project.tooltip_text = host.client.project
	page.add_child(project)
	shortcut_note = text("", 24, AMBER)
	shortcut_note.max_lines_visible = 4
	page.add_child(shortcut_note)
	tabs[7].visible = host.arg("node").is_absolute_path() and host.arg("session") == ""

func add_shortcut(target: String) -> void:
	if installer.is_started(): return
	var script := ProjectSettings.globalize_path("res://scripts/shortcuts.mjs")
	var args := [script, target, host.client.project, host.client.claude_home]
	if installer.start(install_shortcut.bind(host.arg("node"), args)) != OK:
		shortcut_note.text = "Could not start the shortcut installer."
		return
	for button in shortcuts.values(): button.disabled = true
	shortcut_note.text = "Adding PeekPal…"

# A desktop permission prompt can stay open while the viewer keeps running.
static func install_shortcut(node: String, args: Array) -> String:
	var pipe := preload("res://common/shell.gd").start(node, args)
	if not pipe.is_empty():
		var message: String = pipe.stdio.get_line()
		if message != "": return message
	return "Could not run the shortcut installer. Reopen PeekPal from the terminal and retry."

func _exit_tree() -> void:
	if installer.is_started(): installer.wait_to_finish()

func build_relay(page: Control) -> void:
	page.add_child(text("Remote viewing",36,Color.WHITE))
	relay_note = text("",24,AMBER)
	page.add_child(relay_note)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",14)
	page.add_child(controls)
	stop_sites.pressed.connect(toggle_sharing)
	controls.add_child(stop_sites)
	relay_advanced.text = "Advanced"
	relay_advanced.toggle_mode = true
	relay_advanced.toggled.connect(show_relay_options)
	controls.add_child(relay_advanced)
	relay_options.add_theme_constant_override("separation",12)
	relay_options.hide()
	page.add_child(relay_options)
	relay_forget.text = "Forget"
	relay_forget.pressed.connect(forget_relay)
	relay_options.add_child(text("Relay address",26,Color.WHITE))
	relay_url.placeholder_text = "https://your-site.your-account.chatgpt.site"
	relay_url.max_length = 270
	relay_options.add_child(relay_url)
	relay_url.text_changed.connect(func(_value): cancel_approval())
	var actions := HBoxContainer.new()
	relay_options.add_child(actions)
	relay_save.text = "Connect"
	relay_save.pressed.connect(save_relay)
	actions.add_child(relay_save)
	actions.add_child(relay_forget)
	pair_browser.text = "Pair browser"
	pair_browser.pressed.connect(invite_browser)
	pair_browser.hide()
	actions.add_child(pair_browser)
	relay_copy.pressed.connect(func(): DisplayServer.clipboard_set(relay_instruction.text))
	relay_copy.hide()
	actions.add_child(relay_copy)
	relay_code.text = "Copy code"
	relay_code.pressed.connect(func():
		if approval != null: DisplayServer.clipboard_set(approval.code)
		elif pair_current(): DisplayServer.clipboard_set(relay_instruction.text))
	relay_code.hide()
	actions.add_child(relay_code)
	relay_error = text("",23,AMBER)
	relay_options.add_child(relay_error)
	relay_instruction = text("",25,Color.WHITE)
	relay_options.add_child(relay_instruction)
	relay_options.add_child(text("Only connect to a server you trust. It receives activity, headlines and topics. Your account protects saved access. The relay follows the selected project. Lock the window to prevent automatic switching.",23,QUIET))
	relay_options.add_child(text("Your paired iPhone learns the relay over Wi-Fi. A protected Site shares its viewing token. Rotate that token if you lose the phone.",23,QUIET))

func show_relay_options(opened: bool) -> void:
	relay_options.visible = opened
	if not opened: cancel_approval()
	relay_url.text = host.sites.origin() if host.sites != null and (host.sites.token != "" or relay_forget.visible) else ""

func toggle_sharing() -> void:
	cancel_approval()
	if host.sites == null or host.sites.stopping: return
	# A sign-in failure can interrupt the feed while sharing is still enabled.
	if host.sites.access != null and host.sites.access.stopped():
		if not host.load_relay(host.sites.access,true):
			say("Check saved access or ask Codex to reconnect this computer.")
	else:
		host.sites.stop()
	sync()

func forget_relay() -> void:
	if host.sites == null or host.sites.stopping: return
	cancel_approval()
	host.sites.stop(true)
	if host.sites.access.record == "":
		relay_url.clear()
		relay_url.grab_focus()
		relay_url.edit()
	sync()

# Only use the publisher's authenticated origin. The editable field is a
# visibility check and never supplies the destination for this credential.
func can_pair() -> bool:
	var relay = host.sites
	return cover.visible and pages[6].visible and relay_options.visible and approval == null and is_instance_valid(relay) \
		and relay.destination == "Relay" \
		and relay.note == "Relay live" and not relay.stopping and relay.token != "" \
		and relay_url.text == relay.origin()

func pair_current() -> bool:
	return can_pair() and pair_owner == host.sites and Time.get_ticks_msec() < pair_until

func clear_pair() -> void:
	if pair_until == 0: return
	if pair_request != null:
		pair_request.cancel_request()
		pair_request.queue_free()
		pair_request = null
	pair_owner = null
	pair_until = 0
	pair_browser.disabled = false
	relay_error.text = ""
	relay_instruction.text = ""
	relay_code.hide()

func invite_browser() -> void:
	if not can_pair() or pair_request != null: return
	clear_pair()
	pair_owner = host.sites
	pair_until = Time.get_ticks_msec() + 300000
	pair_browser.disabled = true
	relay_error.text = "Requesting a browser code…"
	pair_request = HTTPRequest.new()
	pair_request.timeout = 5.0
	pair_request.max_redirects = 0
	pair_request.body_size_limit = 128
	add_child(pair_request)
	pair_request.request_completed.connect(pair_result.bind(pair_request))
	var headers := ["Authorization: Bearer " + str(pair_owner.token)]
	if pair_request.request(pair_owner.origin() + "/api/publisher/pair",headers,HTTPClient.METHOD_POST) != OK:
		pair_result(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray(),pair_request)

func pair_result(result: int, status: int, _headers, body: PackedByteArray, source: HTTPRequest) -> void:
	if source != pair_request: return
	if not pair_current():
		clear_pair()
		return
	pair_request.queue_free()
	pair_request = null
	pair_browser.disabled = false
	var code := body.get_string_from_utf8()
	if result != HTTPRequest.RESULT_SUCCESS or status != 200 or code.length() != 19 or RegEx.create_from_string("^[A-F0-9]{4}(-[A-F0-9]{4}){3}$").search(code) == null:
		relay_error.text = "Update the Node relay or run node server.mjs pair on the server." if status == 404 else "Could not pair. Check the relay connection and try again."
		return
	relay_error.text = "Open the relay address in your browser. Enter this code once within five minutes for read-only access."
	relay_instruction.text = code
	relay_code.show()

func cancel_approval() -> void:
	clear_pair()
	if approval != null: approval.cancel()
	approval = null
	relay_save.text = "Connect"
	relay_error.text = ""
	relay_instruction.text = ""
	relay_copy.hide()
	relay_code.hide()

func save_relay() -> void:
	clear_pair()
	if approval != null:
		cancel_approval()
		return
	var url := preload("res://common/relay_address.gd").origin(relay_url.text)
	if url == "":
		relay_error.text = "Enter an HTTPS server address without a path, query or password."
		return
	relay_url.text = url
	if host.sites != null and host.sites.access != null and host.sites.access.stopped() and host.sites.origin() == url:
		relay_error.text = "Choose Start to resume sharing."
		return
	if host.sites != null and url == host.sites.origin() and host.sites.token != "" and not host.sites.stopping:
		if host.sites.access != null and host.sites.access.current():
			relay_error.text = "Already connected."
		else:
			accept_relay(host.sites.token,"")
		return
	approval = Approval.new()
	add_child(approval)
	relay_save.text = "Cancel"
	approval.progress.connect(func(message, instruction):
		relay_error.text = message
		relay_instruction.text = instruction
		relay_copy.text = "Copy command" if instruction.begins_with("node ") else "Copy request"
		relay_code.visible = instruction.begins_with("node ")
		relay_copy.visible = instruction != "")
	approval.finished.connect(accept_relay)
	approval.begin(host.client,url)

func accept_relay(secret: String, problem: String) -> void:
	var url := relay_url.text
	if approval != null and approval.url != url:
		cancel_approval()
		return
	cancel_approval()
	if problem != "":
		relay_error.text = problem
	elif not host.remember_relay(url,secret):
		relay_error.text = "Could not save Relay access. Check account permissions and reconnect."
	sync()

# --- Looks

func look() -> Theme:
	var t := Theme.new(); t.default_font = font; t.default_font_size = 26
	var box := func(fill: Color, line: Color, wide: int) -> StyleBoxFlat:
		var b := StyleBoxFlat.new(); b.bg_color = fill; b.border_color = line; b.set_border_width_all(wide); b.set_corner_radius_all(12)
		b.content_margin_left = 20; b.content_margin_right = 20; b.content_margin_top = 10; b.content_margin_bottom = 10; return b
	var edge := Color(QUIET, 0.35)
	var back: StyleBoxFlat = box.call(Color(0.05, 0.08, 0.16, 0.96), edge, 1); back.set_content_margin_all(44); back.set_corner_radius_all(24); t.set_stylebox("panel", "PanelContainer", back)
	var ring: StyleBoxFlat = box.call(Color.TRANSPARENT, AMBER, 3); ring.draw_center = false
	for kind in ["Button", "LineEdit", "ItemList"]:
		t.set_stylebox("normal", kind, box.call(Color(0.30, 0.38, 0.52, 0.16), edge, 1)); t.set_stylebox("focus", kind, ring)
	t.set_stylebox("hover", "Button", box.call(Color(0.30, 0.38, 0.52, 0.42), edge, 1))
	for state in ["pressed", "hover_pressed"]: t.set_stylebox(state, "Button", box.call(Color(0.36, 0.48, 0.70, 0.55), Color(0.75, 0.85, 1.0, 0.8), 1))
	for state in ["font_color", "font_hovered_color", "font_selected_color"]: t.set_color(state, "ItemList", Color.WHITE)
	t.set_stylebox("panel", "ItemList", box.call(Color(0.02, 0.04, 0.09, 0.8), edge, 1))
	for part in [["slider", QUIET, 0.3], ["grabber_area", AMBER, 0.9], ["grabber_area_highlight", AMBER, 1.0]]:
		var bar := StyleBoxFlat.new(); bar.bg_color = Color(part[1], part[2]); bar.set_corner_radius_all(5); bar.content_margin_top = 5; bar.content_margin_bottom = 5; t.set_stylebox(part[0], "HSlider", bar)
	return t

func text(words: String, size: int, ink: Color) -> Label:
	var l := Label.new(); l.text = words; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", ink); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l

# Drawn, as not every system font has a gear.
func draw_gear() -> void:
	var ink := Color(1, 1, 1, 1.0 if gear.is_hovered() else 0.75); var c := gear.size / 2.0
	for i in 8:
		var out := Vector2.from_angle(TAU * i / 8.0); gear.draw_line(c + out * 8.0, c + out * 12.5, ink, 4.5, true)
	gear.draw_arc(c, 7.0, 0, TAU, 32, ink, 4.0, true)

# --- Pages

func build_home(page: Control) -> void:
	page.add_child(text("Where H and the idle flight in Plane go.", 24, QUIET))
	now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; now.custom_minimum_size.y = 44; page.add_child(now)
	var picker := VBoxContainer.new()
	picker.size_flags_vertical = Control.SIZE_EXPAND_FILL; picker.add_theme_constant_override("separation", 12); page.add_child(picker)
	search.placeholder_text = "Search for a city or country"; search.text_changed.connect(func(_t): fill_list()); picker.add_child(search)
	search.text_submitted.connect(func(_t):
		fill_list() # A fast Enter comes before the list has changed.
		if list.item_count > 0: pick(0))
	var filters := HFlowContainer.new(); filters.add_theme_constant_override("h_separation", 8); filters.add_theme_constant_override("v_separation", 8); picker.add_child(filters)
	for name in REGIONS:
		var b := Button.new(); b.text = name; b.toggle_mode = true; b.add_theme_font_size_override("font_size", 20); b.pressed.connect(choose_region.bind(name)); filters.add_child(b); regions[name] = b
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]: # Narrow, so that all fit in one row.
			var box: StyleBox = cover.theme.get_stylebox(state, "Button").duplicate(); box.content_margin_left = 12; box.content_margin_right = 12; b.add_theme_stylebox_override(state, box)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL; list.item_selected.connect(pick); picker.add_child(list)

# A row of buttons, one of which is chosen. Returns them by value.
func choices(page: Control, title: String, options: Array, chosen: Callable) -> Dictionary:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); page.add_child(row)
	if title != "": var l := text(title, 26, Color.WHITE); l.custom_minimum_size.x = 260; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(l)
	var made := {}
	for one in options:
		var b := Button.new(); b.text = one[1]; b.toggle_mode = true; b.pressed.connect(func(): chosen.call(one[0])); row.add_child(b); made[one[0]] = b
	return made

# The source controls summaries. Playback is on the Voice page.
func build_headlines(page: Control) -> void:
	page.add_theme_constant_override("separation",14)
	page.add_child(text("OpenAI-compatible server", 30, Color.WHITE))
	for pair in [["Base URL",headline_url],["API key",headline_key]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation",12)
		var label := text(pair[0],26,Color.WHITE)
		label.custom_minimum_size.x = 260
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(label)
		var field: LineEdit = pair[1]
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.add_theme_font_size_override("font_size",23)
		field.text_submitted.connect(func(_value): apply_server())
		line.add_child(field)
		page.add_child(line)
	headline_url.placeholder_text = host.narrator.OLLAMA
	headline_key.secret = true
	headline_key.placeholder_text = "Optional · kept until this window closes"
	headline_url.text_changed.connect(func(_value):
		headline_key.clear()
		server_edited())
	headline_key.text_changed.connect(func(_value): server_edited())
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation",18)
	page.add_child(actions)
	headline_apply.text = "Apply and check"
	headline_apply.pressed.connect(apply_server)
	actions.add_child(headline_apply)
	headline_note = text("",22,QUIET)
	headline_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	headline_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(headline_note)
	page.add_child(HSeparator.new())
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); page.add_child(row)
	var name_it := text("Headline source", 26, Color.WHITE); name_it.custom_minimum_size.x = 260; name_it.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(name_it)
	headline_source.narrator = host.narrator
	headline_source.in_settings = true
	headline_source.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(headline_source)
	page.add_child(text("The model receives chat excerpts from every project you follow. Use a trusted local server.", 22, QUIET))

func load_server() -> void:
	headline_url.text = host.narrator.base_url
	headline_key.text = host.narrator.api_key
	headline_note.text = "Use port 11434 for Ollama or 10100 for Magnitude."
	headline_source.disabled = false

func server_edited() -> void:
	headline_source.disabled = true
	headline_note.text = "Applying changes returns to Agent messages."

func apply_server() -> void:
	var server = host.narrator
	var url: String = server.normalize(headline_url.text)
	if url.is_empty():
		headline_note.text = "Use a local URL like " + server.OLLAMA
		return
	var before: int = server.connection
	if not server.configure(url,headline_key.text.strip_edges()):
		headline_note.text = "Check the API key for spaces or line breaks."
		return
	load_server()
	if before != server.connection: headline_source.picked.emit("")
	if server.discovering: return
	headline_note.text = "Checking models…"
	var current: int = server.connection
	await server.discover()
	if current != server.connection or headline_source.disabled: return
	headline_note.text = server.discovery_error
	if headline_note.text.is_empty():
		headline_note.text = "No local chat models found." if server.models.is_empty() else "Connected. Choose a model below."

func build_messages(page: Control) -> void:
	var switch := [[true, "On"], [false, "Off"]]
	var pick_it := func(key: String) -> Callable: return func(value): host.settings.write(key, value); sync()
	languages = choices(page, "Language", [["auto", "Automatic"], ["en", "English"], ["zh", "Chinese"]], pick_it.call("headline_language"))
	languages_text = text("", 22, QUIET); page.add_child(languages_text)
	yours = choices(page, "Your messages", [["on", "On"], ["echo", "Echo"], ["off", "Off"]], pick_it.call("messages"))
	yours_text = text("", 22, QUIET); yours_text.custom_minimum_size.y = 62; page.add_child(yours_text)
	labels = choices(page, "Tool labels", switch, pick_it.call("labels"))
	page.add_child(text("What a tool does, such as “Run the tests” or a file name. Not in Kart.", 22, QUIET))
	events = choices(page, "Event messages", switch, pick_it.call("events"))
	page.add_child(text("Labels such as “edit”, “!!!”, “?” or “3 files +40 −12”. Trails, gusts, stars and balloons stay. Voyage has no such words.", 22, QUIET))
	launched = text("PEEKPAL_SHOW_MESSAGES decides your messages and tool labels in this window.", 22, AMBER); page.add_child(launched)
	page.add_child(text("What the agents say still shows as the headline.", 22, QUIET))

func build_sound(page: Control) -> void:
	sound_playback = choices(page, "Play on this PC" if OS.get_name() == "Windows" else "Play on this Mac", [[true, "On"], [false, "Off"]], func(on): host.settings.set_muted(not on); sync())
	slider(page, "main", "Main"); slider(page, "music", "Music"); slider(page, "effects", "Sound effects")
	page.add_child(text("Music plays in all live views. Engine, wind and short cues play in Plane.", 24, QUIET))

# The tab shows only where something can read aloud.
func build_voice(page: Control) -> void:
	voice_playback = choices(page, "Play on this PC" if OS.get_name() == "Windows" else "Play on this Mac", [[true, "On"], [false, "Off"]], func(on): host.settings.write("play_voice", on); sync())
	slider(page, "voice", "Volume")
	page.add_child(text("Voice choices apply to all projects. Samples play only on this computer.", 24, QUIET))
	speakers = choices(page, "Engine", [["kokoro", "Kokoro"], ["system", "System"], ["qwen", "Qwen"], ["cosyvoice", "CosyVoice Wu"]], func(value): host.settings.write("speaker", value); sync())
	no_kokoro = text("Kokoro is not installed, so the system voice reads. Install Kokoro separately to use it on this computer.", 22, AMBER); page.add_child(no_kokoro)
	heavy = text("", 22, AMBER); page.add_child(heavy)
	qwen_fast = choices(page, "Faster playback", [[true, "On"], [false, "Off"]], func(on): host.settings.write("qwen_fast", on); sync())
	var warning := text("Speech may pause if the GPU gets busy.", 22, AMBER)
	warning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warning.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	qwen_fast[false].get_parent().add_child(warning)
	for one in [["en", "English"], ["zh", "Mandarin"]]:
		var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); page.add_child(row)
		var name_it := text(one[1], 26, Color.WHITE); name_it.custom_minimum_size.x = 260; name_it.size_flags_vertical = Control.SIZE_SHRINK_CENTER; row.add_child(name_it)
		if one[0] == "zh": chinese_label = name_it
		var menu := OptionButton.new(); menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL; menu.clip_text = true; row.add_child(menu)
		menu.item_selected.connect(func(index):
			host.settings.write(host.speech.key(one[0]), menu.get_item_metadata(index))
			host.speech.sample(one[0]))
		installed[one[0]] = menu
	page.add_child(text("Each viewer controls its own playback. Local engines other than System can read live headlines for a listening phone or browser even when this computer is silent.", 22, QUIET))

func slider(page: Control, key: String, title: String) -> void:
	var row := HBoxContainer.new(); row.add_theme_constant_override("separation", 12); page.add_child(row)
	var name_it := text(title, 26, Color.WHITE); name_it.custom_minimum_size.x = 260; row.add_child(name_it)
	var s := HSlider.new(); s.max_value = 100; s.step = 10; s.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.custom_minimum_size.y = 40; row.add_child(s)
	s.value_changed.connect(func(value):
		if key == "main": host.settings.set_main(int(value))
		else: host.settings.write(key, int(value)))
	# A slider has no focus ring of its own.
	var amount := text("", 26, QUIET); amount.custom_minimum_size.x = 80; amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; row.add_child(amount)
	s.focus_entered.connect(func(): name_it.add_theme_color_override("font_color", AMBER)); s.focus_exited.connect(func(): name_it.add_theme_color_override("font_color", Color.WHITE))
	sliders[key] = s; amounts[key] = amount

# Asked for only when the list shows, as the first answer takes a moment.
func fill_voices() -> void:
	if host.speech.engine() == "" or not pages[PAGES.find("Voice")].visible: return
	for language in installed:
		var menu: OptionButton = installed[language]
		var key: String = host.speech.key(language)
		menu.clear(); menu.disabled = false
		if host.speech.engine() != "system":
			var names: Dictionary = host.settings.Voices.of(key)
			for id in names:
				menu.add_item(names[id]); menu.set_item_metadata(menu.item_count - 1, id)
				if id == host.settings.read(key): menu.select(menu.item_count - 1)
			continue
		var all: Array = host.speech.installed(language)
		menu.disabled = all.is_empty()
		var automatic := "None installed"
		if not all.is_empty():
			automatic = "Automatic (no Mandarin voice)" if host.speech.cantonese(all[0].language) else "Automatic (%s)" % all[0].name
		menu.add_item(automatic); menu.set_item_metadata(0, "")
		for v in all:
			menu.add_item("%s (%s)" % [v.name, v.language]); menu.set_item_metadata(menu.item_count - 1, v.id)
			if v.id == host.speech.picked[key]: menu.select(menu.item_count - 1)

# Only what works in this view.
func fill_keys() -> void:
	for old in keys.get_children(): old.free()
	var rows := []
	if host.selected == "plane": rows += PLANE
	rows += SOUND
	if host.selected == "voyage": rows += CAMERA
	if host.selected == "plane": rows += CAMERA.slice(0, 2) + [["R", CAMERA[2][1]]] # A double click there is for Git.
	for row in rows + REPLAY:
		var key := text(row[0], 26, AMBER); key.custom_minimum_size.x = 250; keys.add_child(key)
		var does := text(row[1], 26, Color.WHITE); does.custom_minimum_size.x = 500; keys.add_child(does)

func show_page(index: int) -> void:
	if index != 6: relay_advanced.button_pressed = false
	clear_pair()
	for i in pages.size(): pages[i].visible = i == index; tabs[i].set_pressed_no_signal(i == index)
	fill_voices()

# --- Home

func mark(row: Dictionary, what) -> void:
	for one in row: row[one].set_pressed_no_signal(one == what)

func choose_region(name: String) -> void:
	region = name
	mark(regions, name)
	fill_list()

# The region and the search narrow the list together.
func fill_list() -> void:
	list.clear()
	var wanted := search.text.strip_edges().to_lower()
	var picked: String = host.settings.read("city") if host.settings.read("home") == "city" else ""
	if region == "All" and wanted == "" and not zone.is_empty():
		list.add_item("Default · " + zone[0] + " (time zone)")
		list.set_item_metadata(0, "zone")
		if picked == "": list.select(0)
	for name in host.settings.Cities.CITIES:
		if region != "All" and host.settings.Cities.CITIES[name][2] != region: continue
		if wanted != "" and not name.to_lower().contains(wanted): continue
		list.add_item(name)
		if name == picked: list.select(list.item_count - 1); list.ensure_current_is_visible()

func pick(index: int) -> void:
	if list.get_item_metadata(index) == "zone":
		host.settings.write("home", "zone")
	else:
		host.settings.write("city", list.get_item_text(index))
		host.settings.write("home", "city")
	sync()

func home_text() -> String:
	if host.settings.read("home") == "city" and host.settings.read("city") != "":
		return "Home is %s." % host.settings.read("city")
	if zone.is_empty(): return "Your time zone has no default city. Pick one below."
	return "Home is %s, from your time zone." % zone[0]

# --- Open, close and keep up

func sync() -> void:
	tabs[6].visible = host.iphone != null
	var relay = host.sites
	var remembered: bool = relay != null and relay.access != null and relay.access.record != ""
	var active: bool = relay != null and relay.token != ""
	var busy: bool = relay != null and relay.stopping
	relay_save.disabled = busy
	relay_forget.visible = remembered
	relay_forget.disabled = busy
	stop_sites.visible = remembered or active
	stop_sites.text = "Start" if remembered and relay.access.stopped() else "Stop"
	stop_sites.disabled = busy
	relay_note.text = "Ask Codex to connect this computer to a private Site."
	if not remembered and host.observed_relay != null and host.observed_relay.unreadable():
		relay_note.text = "Cannot read the saved relay. Check the files in ~/.peekpal/skills, then reopen PeekPal."
	elif busy:
		relay_note.text = "Stopping…"
	elif remembered and relay.access.stopped():
		relay_note.text = "Stopped"
	elif remembered or active:
		relay_note.text = relay.note if relay.note != "" else "Disconnected"
	var fixed: bool = host.fixed()
	var mine: String = ("on" if host.client.words else "off") if fixed else host.settings.read("messages")
	mark(yours, mine); mark(labels, host.client.labels); mark(events, host.settings.read("events")); mark(languages, host.settings.read("headline_language"))
	yours_text.text = YOURS[mine]; launched.visible = fixed
	for b in yours.values() + labels.values(): lock(b, fixed)
	now.text = home_text()
	mark(sound_playback, not host.settings.read("muted"))
	mark(voice_playback, host.settings.read("play_voice"))
	for key in sliders:
		var control: HSlider = sliders[key]
		var playback := voice_playback if key == "voice" else sound_playback
		var on: bool = playback[true].button_pressed
		var level: int = host.settings.read(key)
		control.set_value_no_signal(level)
		amounts[key].text = "%d%%" % level
		# Lowering Main to zero turns playback off. Keep On reachable from the keyboard.
		if not on and control.has_focus(): playback[true].grab_focus()
		control.editable = on
		control.focus_mode = Control.FOCUS_ALL if on else Control.FOCUS_NONE
		control.get_parent().modulate.a = 1.0 if on else 0.5
	var model: String = host.narrator.model
	for b in languages.values(): lock(b, model == "")
	languages_text.text = "Choose a model in Headlines to set the language for Echo and agent headlines." if model == "" else "Applies to your Echo and agent headlines. Automatic follows your messages. Agent questions stay in the original language."
	tabs[PAGES.find("Voice")].visible = host.speech.engine() != ""
	mark(speakers, host.speech.engine()); no_kokoro.visible = not host.speech.kokoro.available and host.speech.engine() == "system"
	qwen_fast[false].get_parent().visible = host.speech.qwen.windows and host.speech.engine() == "qwen"
	mark(qwen_fast, host.settings.read("qwen_fast"))
	var cosy: bool = host.speech.engine() == "cosyvoice"
	chinese_label.text = "Chinese dialect" if cosy else "Mandarin"
	heavy.visible = cosy or host.speech.engine() == "qwen"
	heavy.text = "CosyVoice2-Wu-SFT uses the same dialect for all chats. Shanghainese also asks the model to write Chinese headlines and Echo in 上海话." if cosy else "Qwen uses several GB of memory. The first headline can take a while as the voice loads."
	lock(speakers.cosyvoice, not host.speech.cosyvoice.available)
	lock(speakers.qwen, not host.speech.qwen.available)
	lock(speakers.kokoro, not host.speech.kokoro.available); lock(speakers.system, not host.speech.system)
	fill_voices()
	saved.text = "Could not save. These settings last until you close this window." if host.settings.failed else ""
	reset.text = "Press again to reset everything" if sure > 0.0 else "Reset to defaults"

# A disabled button still shows whether it is the chosen one.
func lock(b: Button, on: bool) -> void:
	b.disabled = on
	b.add_theme_stylebox_override("disabled", cover.theme.get_stylebox("pressed" if b.button_pressed else "normal", "Button"))
	b.add_theme_color_override("font_disabled_color", Color.WHITE if b.button_pressed else Color(QUIET, 0.45))

func open() -> void:
	if cover.visible: return
	load_server()
	relay_url.text = host.sites.origin() if host.sites != null else ""
	relay_error.text = ""
	zone = City.zone_city(City.system_zone()); sure = 0.0; search.text = ""
	fill_keys(); choose_region("All"); sync(); cover.show(); gear.hide()
	for tab in tabs: if tab.button_pressed: tab.grab_focus()

func close() -> void:
	headline_key.clear()
	relay_advanced.button_pressed = false
	cancel_approval()
	cover.hide(); gear.show(); host.settings.flush()

func ask_reset() -> void:
	if sure > 0.0:
		sure = 0.0
		host.settings.reset()
		if host.narrator.base_url != host.narrator.OLLAMA or host.narrator.api_key != "":
			host.narrator.configure(host.narrator.OLLAMA,"")
			headline_source.picked.emit("")
		load_server()
		fill_list()
	else: sure = 5.0
	sync()

func _process(d: float) -> void:
	if installer.is_started() and not installer.is_alive():
		shortcut_note.text = installer.wait_to_finish()
		shortcut_note.tooltip_text = shortcut_note.text
		for button in shortcuts.values(): button.disabled = false
	if cover.visible:
		pair_browser.visible = can_pair()
		if pair_until != 0 and not pair_current(): clear_pair()
	if approval != null and (approval.reader != host.client or approval.url != relay_url.text):
		cancel_approval()
	if sure > 0.0:
		sure -= d
		if sure <= 0.0: sync()

func sound_key(e: InputEventKey) -> bool:
	if not e.pressed or e.ctrl_pressed or e.meta_pressed or e.alt_pressed: return false
	match e.keycode:
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
			host.settings.set_main(host.settings.read("main") + 10)
		KEY_MINUS, KEY_KP_SUBTRACT:
			host.settings.set_main(host.settings.read("main") - 10)
		_: return false
	say("Sound muted" if host.settings.read("muted") else "Volume  %d%%" % host.settings.read("main"))
	return true

# What a key just changed, for a moment.
func say(words: String) -> void:
	notice.text = words
	notice.modulate.a = 1.0
	if fade: fade.kill()
	fade = create_tween()
	fade.tween_interval(1.1)
	fade.tween_property(notice, "modulate:a", 0.0, 0.3)

func _input(e: InputEvent) -> void:
	if cover.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		close(); get_viewport().set_input_as_handled()

# Runs after the controls and before every view.
func _shortcut_input(_e: InputEvent) -> void:
	if cover.visible: get_viewport().set_input_as_handled()

# Gestures pass through controls, so they stop here. The replay has its turn before this and keeps Escape while it runs.
func _unhandled_input(e: InputEvent) -> void:
	if cover.visible: get_viewport().set_input_as_handled()
	elif e is InputEventKey and sound_key(e): get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		open(); get_viewport().set_input_as_handled()
