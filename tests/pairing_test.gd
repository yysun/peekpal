# Real clicks and keys while the pairing window is open.
extends SceneTree
var viewer

# Only the first pairing skips discovery and the certificate port.
class Phone extends "res://phone.gd":
	var mac
	func discover(now: int) -> void:
		if token != "":
			super.discover(now)
			return
		ip = "127.0.0.1"
		pem = mac.pem
		connect_pinned(now)

func _initialize() -> void:
	run.call_deferred()
	create_timer(35.0).timeout.connect(quit.bind(1)) # A failed check stops run() for good.

func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = at; e.global_position = at
		root.push_input(e, true)
		await process_frame

func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = key; e.physical_keycode = key; e.pressed = down
		root.push_input(e, true)
		await process_frame

func run() -> void:
	viewer = load("res://main.tscn").instantiate()
	root.add_child(viewer)
	for i in 5: await process_frame
	var button = viewer.iphone
	var share = button.share
	var dialog: ConfirmationDialog = button.dialog
	var cover: Control = viewer.screen.cover
	share.set_process(false)
	# Another window has the port. This one says so, and takes over when that window closes.
	var other := TCPServer.new()
	assert(other.listen(share.Link.PORT, "127.0.0.1") == OK)
	share.listen()
	assert(share.problem.begins_with("Another window is sharing") and share.address == "")
	other.stop()
	await until(func():
		share.check_listener(share.next_check)
		return share.address != "")
	assert(share.problem == "" and share.server.is_listening())
	share.shutdown()
	await click(button.get_global_rect().get_center())
	assert(dialog.visible and share.enabled)
	var first := shown()
	assert(first.length() == 18 and not dialog.get_ok_button().visible) # Before any phone is there.
	var room := Rect2i(root.get_visible_rect())
	assert(room.encloses(Rect2i(dialog.position, dialog.size)))
	assert(not Rect2i(dialog.position, dialog.size).has_point(room.get_center()))

	# The window has the keys until you click the viewer.
	await click(viewer.screen.gear.get_global_rect().get_center())
	assert(cover.visible)
	await press(KEY_ESCAPE)
	assert(not cover.visible)
	await press(KEY_ESCAPE)
	assert(cover.visible)
	viewer.screen.close()
	viewer.select_view("voyage")
	await process_frame
	assert(dialog.visible and share.enabled and shown() == first)

	# Pressing the button again keeps the window where it is.
	dialog.position = Vector2i(40, 200)
	await click(button.get_global_rect().get_center())
	assert(dialog.visible and dialog.position == Vector2i(40, 200) and shown() == first)

	# Escape in the window cancels, and the next try has another code.
	await press(KEY_ESCAPE)
	assert(not dialog.visible and not share.enabled and share.candidate == "" and not cover.visible)
	await click(button.get_global_rect().get_center())
	assert(shown() != first)
	await pair(share, dialog)
	print("pairing window passed")
	OS.kill(OS.get_process_id())

# The code that the Mac shows.
func shown() -> String:
	return viewer.iphone.dialog.dialog_text.get_slice("\n", 2)

func until(what: Callable) -> void:
	var end := Time.get_ticks_msec() + 8000
	while Time.get_ticks_msec() < end:
		if what.call(): return
		await process_frame
	assert(false, "Waited too long")

# The phone app itself, over loopback. Only its tap is needed.
func pair(share, dialog: ConfirmationDialog) -> void:
	assert(share.server.listen(share.Link.PORT, "127.0.0.1") == OK)
	share.address = "127.0.0.1"
	share.next_check = Time.get_ticks_msec() + 3600000
	share.set_process(true)
	var phone = Phone.new()
	phone.mac = share
	root.add_child(phone)
	phone.open_settings()
	await until(func(): return phone.confirm.visible)
	assert(not phone.panel.visible) # It would hide the code.
	var second := shown()
	assert(phone.pairing.text.get_slice("\n", 1) == second and share.offered)
	assert(not share.paired and share.verifier == "" and phone.state == "")
	var seen: String = share.candidate

	# A phone that left without a tap knows a key that must never work.
	phone.lost()
	await until(func(): return share.candidate != seen and phone.confirm.visible)
	assert(shown() != second and phone.pairing.text.get_slice("\n", 1) == shown())
	assert(not share.paired and share.verifier == "")

	phone.confirm.pressed.emit()
	await until(func(): return share.paired and phone.state != "")
	assert(share.verifier == phone.token.sha256_text() and share.candidate == "" and phone.token != seen)
	assert(FileAccess.file_exists(share.store.path) and dialog.get_ok_button().text == "Stop sharing")
	assert(Rect2i(root.get_visible_rect()).encloses(Rect2i(dialog.position, dialog.size)))

	# Leave the paired workspace long enough for the first retry to miss.
	share.set_process(false)
	share.shutdown()
	await until(func(): return phone.state == "")
	assert(phone.project_name == "" and not phone.status_bar.live.visible)
	await create_timer(2.1).timeout
	assert(phone.state == "" and not phone.confirm.visible)
	# Return on the same address while Bonjour is still unavailable.
	assert(share.server.listen(share.Link.PORT, "127.0.0.1") == OK)
	share.address = "127.0.0.1"
	share.set_process(true)
	var reopened := Time.get_ticks_msec()
	# Alone for a while, its camera shows the whole Earth. Reconnecting brings it back, also without a headline.
	phone.view.idle = 1000.0
	phone.view.rest = 1.0
	await until(func(): return share.paired and phone.state != "")
	print("Automatic reconnect after ",Time.get_ticks_msec() - reopened," ms")
	assert(Time.get_ticks_msec() - reopened < 3000, "Waited on Bonjour despite a reachable paired Mac")
	assert(phone.query == -1 and phone.last_ip == "127.0.0.1")
	assert(phone.view.pops.heads.is_empty())
	await until(func(): return phone.view.rest == 0.0)

	# The gear leaves the picture alone while live. A tap brings it back for a moment, and a loss for good.
	assert(phone.state == "waiting" and phone.gear.visible)
	share.status("watching", 1)
	await until(func(): return phone.state == "watching" and not phone.gear.visible)
	await click(Vector2(600, 300))
	await until(func(): return phone.gear.visible)
	await until(func(): return not phone.gear.visible)
	assert(phone.state == "watching")
	phone.lost()
	await until(func(): return phone.gear.visible)
	assert(not phone.pair.visible)
	assert(share.candidate == "" and not phone.confirm.visible)
	phone.reconnect.pressed.emit()
	assert(phone.query == -1 and phone.last_ip == "" and phone.retry == 0)
