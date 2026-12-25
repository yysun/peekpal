# One viewer action. Closing an unpaired request stops discovery, while a saved phone can reconnect.
extends Button
const Mac := preload("res://common/iphone/mac.gd")
var share := Mac.new()
var dialog := ConfirmationDialog.new()
var forget: Button
var reconnect: Button

func attach(reader: Node) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_top = 18
	offset_bottom = 68
	offset_left = -124
	offset_right = 124
	add_theme_font_size_override("font_size",24)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	add_child(dialog)
	dialog.title = "Pair iPhone"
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
	dialog.popup_centered()

func accept() -> void:
	if share.candidate != "":
		share.approve()
	elif share.verifier != "":
		share.toggle()
		if share.problem == "": dialog.hide()

func cancel() -> void:
	if share.verifier == "" and share.enabled: share.toggle()

func refresh() -> void:
	var known := share.verifier != "" and not share.stale
	var comparing := share.candidate != ""
	text = "iPhone connected" if share.paired else "iPhone waiting" if share.enabled else "Resume iPhone" if known else "Pair iPhone"
	if share.stale: text = "Reopen PeekPal"
	tooltip_text = "Share live activity for this workspace" if not share.enabled else "Manage sharing for this workspace"
	forget.visible = known or share.broken
	reconnect.visible = share.enabled and not comparing
	dialog.get_cancel_button().text = "Close" if known or share.broken else "Cancel"
	dialog.get_ok_button().visible = known or (comparing and not share.mac_ok)
	dialog.ok_button_text = ("Stop sharing" if share.enabled else "Resume sharing") if known else "Codes match"
	if share.problem != "": dialog.dialog_text = share.problem
	elif known:
		var status := "Connected" if share.paired else "Waiting for your iPhone" if share.enabled else "Sharing stopped"
		dialog.dialog_text = status + "\n\nReconnect retries with the saved pairing. Stop sharing keeps it. Forget iPhone removes access for this workspace."
	elif comparing:
		var code := share.Link.code(share.pem,share.candidate)
		var prompt := "Confirm on your iPhone." if share.mac_ok else "Check that your iPhone shows this same code."
		dialog.dialog_text = "%s\n\n%s   %s   %s\n\nShare Codex and Claude Code headlines, visible previews, tool labels and Git counts when this workspace opens." % [prompt,code.left(4),code.substr(4,4),code.right(4)]
	else:
		dialog.dialog_text = "Open PeekPal on your iPhone on the same Wi-Fi.\n\nThis includes progress headlines. Visible messages and tool labels may reveal project details. Review Settings → Messages first."
