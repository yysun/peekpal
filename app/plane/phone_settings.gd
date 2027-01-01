# The phone's own settings, over the flight: sound, background playback, Watch alerts and computer selection.
# It covers the whole screen, so no touch reaches the plane.
extends ColorRect
signal changed
signal closed
signal picked(prefix: String, address: String)
signal cancelled
var middle := CenterContainer.new()
var nearby := CenterContainer.new()
var choices := VBoxContainer.new()
var hint := Label.new()
var cancel := Button.new()
var rename_button := Button.new()
var editor := ConfirmationDialog.new()
var name_hint := Label.new()
var nickname := LineEdit.new()
var listed := {}
const AMBER := Color(1.0, 0.74, 0.40)
const QUIET := Color(0.84, 0.88, 0.95)
const TITLES := {"music":"Music", "effects":"Sound effects", "voice":"Voice"}
var settings
var listen := Button.new()
var alerts := Button.new()
var open_relay := Button.new()
var relay_only := Button.new()
var reconnect := Button.new()
var computers := OptionButton.new()
var another := Button.new()
var forget := Button.new()
var done := Button.new()
var link := Label.new()
var note := "" # A problem, until the panel closes.
var halves := BoxContainer.new()
var sliders := {}
var amounts := {}

func _init() -> void:
	hide()
	color = Color(0.01, 0.02, 0.06, 0.55)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = look()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var box := PanelContainer.new()
	middle.add_child(box)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 36)
	box.add_child(all)
	var top := HBoxContainer.new()
	all.add_child(top)
	var title := text("Settings", 60, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	done.text = "Done"
	done.custom_minimum_size = Vector2(240, 112)
	done.pressed.connect(close)
	top.add_child(done)
	all.add_child(halves)
	var sound := column(halves, "Sound", 1000)
	for part in TITLES: slider(sound, part)
	preference(sound, "Background playback", listen)
	preference(sound, "Watch alerts", alerts)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 40)
	halves.add_child(right)
	var computer := column(right, "Computer", 760)
	computers.custom_minimum_size.y = 112
	computers.fit_to_longest_item = false
	computers.clip_text = true
	computers.get_popup().add_theme_font_size_override("font_size", 44)
	computers.get_popup().add_theme_constant_override("v_separation", 58)
	computer.add_child(computers)
	computers.hide()
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 20)
	computer.add_child(actions)
	another.text = "Pair another"
	rename_button.text = "Rename"
	forget.text = "Forget"
	another.hide()
	rename_button.hide()
	for button in [another, rename_button, forget]:
		button.custom_minimum_size.y = 112
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 36)
		button.flat = true
		actions.add_child(button)
	forget.add_theme_color_override("font_color", Color("#ffa9a5"))

	var connection := column(right, "Connection", 760)
	link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	link.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	link.custom_minimum_size.y = 96
	link.add_theme_font_size_override("font_size", 36)
	connection.add_child(link)
	preference(connection, "Relay only", relay_only)
	relay_only.set_pressed_no_signal(false)
	reconnect.custom_minimum_size.y = 112
	connection.add_child(reconnect)
	open_relay.text = "Open relay"
	open_relay.custom_minimum_size.y = 100
	open_relay.hide()
	connection.add_child(open_relay)
	add_child(editor)
	editor.theme = theme
	editor.min_size = Vector2i(1000,390)
	editor.ok_button_text = "Save"
	var fields := VBoxContainer.new()
	editor.add_child(fields)
	name_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_hint.add_theme_font_size_override("font_size",36)
	fields.add_child(name_hint)
	nickname.placeholder_text = "Nickname on this iPhone"
	nickname.max_length = 24
	nickname.custom_minimum_size.y = 110
	fields.add_child(nickname)
	editor.register_text_enter(nickname)
	show_link("", false, false)
	build_picker()

func build_picker() -> void:
	add_child(nearby)
	nearby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	nearby.hide()
	var box := PanelContainer.new()
	nearby.add_child(box)
	var list := column(box,"Nearby computers",920)
	hint.custom_minimum_size.y = 112
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 460
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.add_child(scroll)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choices.add_theme_constant_override("separation",16)
	scroll.add_child(choices)
	cancel.text = "Cancel"
	cancel.custom_minimum_size.y = 112
	cancel.pressed.connect(func(): cancelled.emit())
	list.add_child(cancel)

func browse() -> void:
	middle.hide()
	nearby.show()
	show_choices({},"Looking for computers…")
	show()

func show_choices(found: Dictionary, message: String) -> void:
	hint.text = message
	if listed == found: return
	listed = found.duplicate(true)
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	var ids := found.keys()
	ids.sort()
	for id in ids:
		var row := Button.new()
		row.text = found[id].label
		row.custom_minimum_size.y = 112
		# A late discovery must never retarget a tap already in progress.
		row.pressed.connect(picked.emit.bind(id,found[id].ip))
		choices.add_child(row)

func arrange(portrait: bool) -> void:
	halves.vertical = portrait
	halves.add_theme_constant_override("separation", 52 if portrait else 100)

func look() -> Theme:
	var t := Theme.new()
	t.default_font_size = 40
	var fill := func(tint: Color, corner: int, margin: float) -> StyleBoxFlat:
		var b := StyleBoxFlat.new()
		b.bg_color = tint
		b.set_corner_radius_all(corner)
		b.set_content_margin_all(margin)
		return b
	t.set_stylebox("panel", "PanelContainer", fill.call(Color(0.05, 0.08, 0.16), 40, 56.0))
	# The question before forgetting the Mac.
	t.set_stylebox("panel", "AcceptDialog", fill.call(Color(0.12, 0.17, 0.27), 40, 48.0))
	t.set_constant("buttons_min_width", "AcceptDialog", 360)
	t.set_constant("buttons_min_height", "AcceptDialog", 112)
	t.set_constant("buttons_separation", "AcceptDialog", 32)
	t.set_stylebox("normal", "Button", fill.call(Color(0.22, 0.29, 0.42), 24, 16.0))
	t.set_stylebox("hover", "Button", fill.call(Color(0.22, 0.29, 0.42), 24, 16.0))
	t.set_stylebox("pressed", "Button", fill.call(Color(0.36, 0.48, 0.70), 24, 16.0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("slider", "HSlider", fill.call(Color(QUIET, 0.3), 7, 7.0))
	for part in ["grabber_area", "grabber_area_highlight"]: t.set_stylebox(part, "HSlider", fill.call(AMBER, 7, 7.0))
	# Round and as large as a finger needs.
	var edge := Gradient.new()
	edge.offsets = [0.0, 0.93, 1.0]
	edge.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
	var knob := GradientTexture2D.new()
	knob.gradient = edge
	knob.width = 68
	knob.height = 68
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]: t.set_icon(state, "HSlider", knob)
	return t

func text(words: String, pixels: int, ink: Color) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", pixels)
	l.add_theme_color_override("font_color", ink)
	return l

func column(halves: Control, title: String, wide: float) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.custom_minimum_size.x = wide
	made.add_theme_constant_override("separation", 20)
	halves.add_child(made)
	made.add_child(text(title, 36, AMBER))
	return made

func preference(page: Control, title: String, button: Button) -> void:
	var row := HBoxContainer.new()
	page.add_child(row)
	var label := text(title, 40, Color.WHITE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	button.custom_minimum_size = Vector2(240, 112)
	button.toggle_mode = true
	button.set_pressed_no_signal(true)
	button.tooltip_text = title
	button.toggled.connect(func(on): button.text = "On" if on else "Off")
	row.add_child(button)
	row.hide()

func slider(page: Control, part: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	page.add_child(row)
	var name_it := text(TITLES[part], 40, Color.WHITE)
	name_it.custom_minimum_size.x = 270
	row.add_child(name_it)
	var s := HSlider.new()
	s.max_value = 100
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 112
	s.focus_mode = Control.FOCUS_NONE
	s.value_changed.connect(func(value):
		settings.keep(part, value)
		amounts[part].text = "%d%%" % roundi(value)
		changed.emit())
	row.add_child(s)
	var amount := text("", 34, QUIET)
	amount.custom_minimum_size.x = 130
	row.add_child(amount)
	sliders[part] = s
	amounts[part] = amount

func open() -> void:
	middle.show()
	nearby.hide()
	note = ""
	sync()
	show()

func close() -> void:
	if not visible: return
	hide()
	nearby.hide()
	middle.show()
	closed.emit()

func show_link(words: String, paired: bool, connecting_or_live: bool) -> void:
	computers.get_parent().visible = computers.visible
	link.text = words if note == "" else note
	reconnect.text = "Disconnect" if connecting_or_live else ("Reconnect" if paired else "Connect")
	forget.visible = paired

func sync() -> void:
	for button in [listen, alerts, relay_only]:
		button.text = "On" if button.button_pressed else "Off"
	for part in sliders:
		var value: float = settings.level(part)
		sliders[part].set_value_no_signal(value)
		amounts[part].text = "%d%%" % roundi(value)
