# One viewer action. Closing an unpaired request stops discovery, while a saved phone can reconnect.
extends Button
const Mac := preload("res://common/iphone/mac.gd")
var share := Mac.new()
var dialog := ConfirmationDialog.new()
var forget: Button
var reconnect: Button

func attach(reader: Node) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_top = 31
	offset_bottom = 75
	offset_left = -124
	offset_right = 124
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_theme_font_size_override("font_size",22)
	for state in ["normal","hover","pressed"]:
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(18)
		box.set_border_width_all(1)
		box.bg_color = Color(0.30,0.38,0.52,0.16 if state == "normal" else 0.42)
		box.border_color = Color(0.62,0.70,0.82,0.35)
		box.content_margin_left = 18
		box.content_margin_right = 18
		add_theme_stylebox_override(state,box)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	add_child(dialog)
	dialog.title = "Pair iPhone"
	dialog.exclusive = false # The viewer, and the settings this window points to, stay usable.
	dialog.dialog_autowrap = true
	dialog.dialog_hide_on_ok = false
	dialog.min_size = Vector2i(760,330)
	dialog.get_label().add_theme_font_size_override("font_size",25)
	dialog.get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forget = dialog.add_button("Forget iPhone",true,"forget")
	reconnect = dialog.add_button("Reconnect",true,"reconnect")
	dialog.custom_action.connect(func(action):
		if action == "reconnect":
			share.reconnect()
		elif action == "forget":
			share.forget()
			dialog.hide())
	dialog.confirmed.connect(accept)
	dialog.canceled.connect(cancel)
	pressed.connect(open)
	add_child(share)
	share.attach(reader)
	share.changed.connect(refresh)
	refresh()

func open() -> void:
	if not share.enabled and share.verifier == "" and not share.broken: share.toggle()
	refresh()
	if dialog.visible:
		dialog.grab_focus()
		return
	# Above the pickers at the bottom right, away from the headline and most of the plane. It can be dragged.
	dialog.reset_size()
	var room := get_viewport_rect().size
	dialog.get_ok_button().focus_mode = Control.FOCUS_ALL # The window gives it the focus as it opens.
	dialog.popup(Rect2i(Vector2i(room) - dialog.size - Vector2i(24,78),dialog.size))
	dialog.get_ok_button().focus_mode = Control.FOCUS_NONE # A stray Space must never stop sharing.

func accept() -> void:
	if share.verifier != "":
		share.toggle()
		if share.problem == "": dialog.hide()

func cancel() -> void:
	if share.verifier == "" and share.enabled: share.toggle()

func refresh() -> void:
	var known := share.verifier != "" and not share.stale
	var comparing := share.candidate != ""
	text = "iPhone connected" if share.paired else "iPhone waiting" if share.enabled else "Resume iPhone" if known else "Pair iPhone"
	if share.stale: text = "Reopen PeekPal"
	tooltip_text = "Share what this window shows" if not share.enabled else "Manage iPhone sharing"
	forget.visible = known or share.broken
	reconnect.visible = share.enabled and not share.offered
	dialog.get_cancel_button().text = "Close" if known or share.broken else "Cancel"
	dialog.get_ok_button().visible = known
	dialog.ok_button_text = "Stop sharing" if share.enabled else "Resume sharing"
	if share.problem != "": dialog.dialog_text = share.problem
	elif known:
		var status := "Connected" if share.paired else "Waiting for your iPhone" if share.enabled else "Sharing stopped"
		var other := " If it is not yours, choose it now." if share.paired else ""
		dialog.dialog_text = status + "\n\nReconnect retries with the saved pairing. Stop sharing keeps it. Forget iPhone removes its access." + other
	elif comparing:
		var code := share.Link.code(share.pem,share.candidate)
		var prompt := "Same code on your iPhone? Tap Codes match there." if share.offered else "On iPhone, tap Connect or Settings → Pair another."
		dialog.dialog_text = "%s\n\n%s   %s   %s\n\nThis shares every project this window shows, with its name, headlines, visible messages, tool labels and Git counts. The padlock keeps other projects out. Review Settings → Messages first." % [prompt,code.left(4),code.substr(4,4),code.right(4)]
	else: dialog.dialog_text = "Close this window and click Pair iPhone again."
	if share.pem != "" and share.problem == "":
		dialog.title = "Pair iPhone · " + ("Windows" if OS.get_name() == "Windows" else "Mac") + " " + share.pem.sha256_text().left(6).to_upper()
