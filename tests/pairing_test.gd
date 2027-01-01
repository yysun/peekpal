# Real clicks and keys while the pairing window is open.
extends SceneTree
var viewer

# Discovery is injected, while both TCP ports and the phone handshake are real.
class Phone extends "res://phone.gd":
	var mac
	var browsing := false
	func discover(now: int) -> void:
		if browsing or token != "":
			super.discover(now)
			return
		ip = "127.0.0.1"
		pem = mac.pem
		connect_pinned(now)

# Exercise the actual retry loop without dialing an external Relay.
class Locked extends "res://common/iphone/listening.gd":
	var attempts := []
	func poll(_peer: WebSocketPeer) -> bool: return true
	func reconnect() -> WebSocketPeer:
		attempts.append("local")
		return null
	func poll_relay(read: Relay) -> bool:
		attempts.append(read.origin)
		return false

func _initialize() -> void:
	run.call_deferred()
	create_timer(55.0).timeout.connect(quit.bind(1)) # A failed check stops run() for good.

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
	var pid: int = share.ad.pid
	if OS.get_name() == "Windows":
		await create_timer(0.6).timeout
		assert(pid != OS.get_process_id() and OS.is_process_running(pid))
	share.shutdown()
	if OS.get_name() == "Windows": await until(func(): return not OS.is_process_running(pid))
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
	quit()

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
	phone.cache = OS.get_environment("HOME").path_join("test-pair.json")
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
	phone.view.idle = 1000.0 # Reconnecting counts as something new, also without a headline.
	await until(func(): return share.paired and phone.state != "")
	print("Automatic reconnect after ",Time.get_ticks_msec() - reopened," ms")
	assert(Time.get_ticks_msec() - reopened < 3000, "Waited on Bonjour despite a reachable paired Mac")
	assert(phone.query == -1 and phone.last_ip == "127.0.0.1")
	assert(phone.view.pops.heads.is_empty())
	assert(phone.view.idle < 100.0)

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
	assert(phone.offline and phone.query == -1 and phone.socket == null)
	phone.reconnect.pressed.emit()
	assert(phone.query == -1 and phone.last_ip == "" and phone.retry == 0)
	await computers(phone,share)

func computers(phone,share) -> void:
	phone.go_offline()
	var first: String = phone.pem.sha256_text()
	var mac = share.get_script().new()
	mac.key = share.key
	mac.cert = share.cert
	mac.pem = share.pem
	mac.verifier = share.verifier
	mac.source = share.source
	mac.store = share.store
	var base: String = phone.cache
	# The original version has no platform or preference.
	assert(phone.hosts.write(base,{"version":1,"pem":phone.pem,"key":phone.token}))
	phone.restore()
	var vault := {}
	phone.remote.vault = func(action,scope,key):
		if action == "set": vault[scope] = key
		if action == "get": return vault.get(scope,"")
		if action == "clear": vault.erase(scope)
		return "ok"
	var site := "https://example.owner.chatgpt.site"
	assert(phone.remote.configure({"url":site,"sites":"first-computer-access"}))
	check_wifi(phone)
	phone.apply_home(["Toronto",43.6,-79.4])
	phone.panel.another.pressed.emit()
	assert(phone.token == "" and phone.remote.origin == "" and phone.view.city.given.is_empty())
	phone.cancel_pair.pressed.emit()
	assert(phone.offline and phone.hosts.active == first and phone.remote.read_key == "first-computer-access")
	assert(phone.view.city.given[0] == "Toronto")
	share.toggle()
	assert(not share.store.load_pair().enabled)
	share.forget()
	assert(not FileAccess.file_exists(share.store.path))
	share.toggle()
	share.next_check = Time.get_ticks_msec() + 3600000
	assert(share.server.listen(share.Link.PORT,"127.0.0.1") == OK)
	assert(share.certificates.listen(share.Link.CERT_PORT,"127.0.0.1") == OK)
	share.address = "127.0.0.1"
	var second: String = share.pem.sha256_text()
	var services := {"Windows-"+second.left(16):"127.0.0.1"}
	phone.hosts.browser = func(_action): return JSON.stringify(services)
	phone.browsing = true
	share.relay_info = func(): return null
	share.preferences = null
	var prefix := second.left(16)
	var other := "1122334455667788"
	services["Mac-"+first.left(16)] = "192.168.1.2"
	services["PeekPal"] = "192.168.1.2"
	services["Mac-"+other] = "127.0.0.1"
	phone.add_computer()
	var panel = phone.panel
	await until(func(): return panel.listed.size() == 2)
	assert(not phone.confirm.visible and phone.probe == null and panel.nearby.visible)
	assert(panel.listed.has(prefix) and panel.listed.has(other))
	services.erase("Windows-"+prefix)
	phone.hosts.next_poll = 0
	phone.pick_nearby(prefix,"127.0.0.1")
	assert(phone.probe == null)
	services["Windows-"+prefix] = "127.0.0.1"
	phone.hosts.next_poll = 0
	# A stale service points at the real listener with a different certificate.
	phone.pick_nearby(other,"127.0.0.1")
	assert(phone.probe != null)
	await until(func(): return phone.probe == null and phone.selected_prefix == "")
	assert(not phone.confirm.visible and not share.offered)
	panel.cancel.pressed.emit()
	assert(phone.offline and phone.hosts.active == first)
	phone.add_computer()
	await until(func(): return panel.listed.size() == 2)
	var label: String = panel.listed[prefix].label
	for button in panel.choices.get_children():
		if button.text == label: button.pressed.emit()
	await until(func(): return phone.confirm.visible)
	phone.cancel_pair.pressed.emit()
	assert(phone.offline and phone.hosts.active == first and phone.hosts.saved.size() == 1)
	services.clear()
	services["Windows-"+prefix] = "127.0.0.1"
	phone.add_computer()
	await until(func(): return panel.listed.size() == 1)
	panel.choices.get_child(0).pressed.emit()
	await until(func(): return phone.confirm.visible)
	assert(phone.hosts.saved.size() == 1)
	phone.confirm.pressed.emit()
	await until(func(): return phone.state != "" and share.mirror)
	assert(phone.hosts.active == second and phone.hosts.saved.size() == 2)
	assert(phone.remote.configure({"url":site,"sites":"second-computer-access"}))
	assert(vault.size() == 2 and phone.view.city.given.is_empty())
	share.status("watching",1)
	for app in ["codex","claude"]:
		share.forward("turn.started",{"turn":"private-"+app,"app":app})
	await until(func(): return phone.view.act.turns.size() == 2)
	assert(not phone.view.act.turns.has("private-codex"))
	await two_mirrors(phone,share,mac,services,first,second)
	var registry = phone.hosts.get_script().new()
	assert(phone.hosts.rename(first,"Office") and phone.hosts.rename(second,"Office"))
	assert(phone.hosts.label(first) != phone.hosts.label(second))
	var original: String = phone.hosts.saved[second].path
	phone.hosts.saved[second].path = ""
	assert(not phone.hosts.rename(second,"Lost") and phone.hosts.saved[second].nickname == "Office")
	phone.hosts.saved[second].path = original
	registry.restore(base)
	assert(registry.active == second and registry.saved.size() == 2)
	assert(registry.label(second).begins_with("Office · Windows"))
	services["Mac-"+first.left(16)] = "192.168.1.9"
	registry.browser = phone.hosts.browser
	assert(registry.target(100,false).id == second)
	registry.failed[second + "127.0.0.1"] = 10000
	assert(registry.target(2200,false).id == first)
	services.erase("Mac-"+first.left(16))
	services["PeekPal"] = "127.0.0.1"
	assert(registry.target(2700,false).id == first)
	registry.saved[second].platform = "Mac"
	assert(registry.target(3200,false).id == first)
	registry.failed.clear()
	registry.saved[second].platform = "Windows"
	registry.active = first
	assert(registry.target(3700,false).id == first)
	registry.failed[first + "127.0.0.1"] = 10000
	assert(registry.target(4200,false).id == second)
	services.erase("PeekPal")
	phone.open_settings()
	phone.panel.computers.item_selected.emit(1)
	assert(phone.hosts.manual == first and phone.token == registry.saved[first].key)
	assert(phone.view.act.turns.is_empty() and phone.remote.read_key == "first-computer-access")
	registry.restore(base)
	assert(registry.manual == first and registry.active == first)
	assert(phone.hosts.target(3000,false).is_empty())
	phone.panel.relay_only.button_pressed = true
	registry.restore(base)
	assert(registry.saved[first].relay_only and not registry.saved[second].get("relay_only", false))
	phone.choose(second)
	assert(not phone.skip_direct())
	phone.choose(first)
	assert(phone.skip_direct())
	phone.panel.relay_only.button_pressed = false
	# A quiet relay never changes a manual choice.
	var quiet := {"run":"a".repeat(32),"seq":1.0,"snapshot":null}
	assert(phone.remote.apply_snapshot(quiet))
	var now := Time.get_ticks_msec()
	phone.hosts.started = now - 2000
	phone.discover(now)
	assert(phone.socket == null and phone.remote.quiet)
	phone.choose("")
	assert(phone.hosts.active == second)
	# Forgetting offline C must prefer last success B over the first entry A.
	var crypto := Crypto.new()
	var third := crypto.generate_self_signed_certificate(crypto.generate_rsa(2048)).save_to_string()
	assert(phone.hosts.remember(base,third,"c".repeat(64),"Windows"))
	phone.choose(third.sha256_text())
	phone.forget_mac()
	assert(phone.hosts.active == second and phone.hosts.manual == "")
	registry.restore(base)
	assert(registry.active == second and registry.saved.size() == 2)
	# Last success unavailable. Automatic may use a different saved service.
	phone.hosts.last = first
	phone.choose("")
	phone.hosts.started = now - 2000
	# A stale Mac attempt at Relay's deadline. Browser-only Relay keeps this
	# check offline even if the scheduling guard regresses.
	phone.remote.read_key = ""
	phone.remote.due = now
	phone.socket = WebSocketPeer.new()
	phone.remote.tick(now)
	assert(not phone.panel.open_relay.visible)
	# A missed Mac retry must leave time for Windows on the same address.
	phone.ip = "127.0.0.1"
	phone.last_ip = phone.ip
	phone.lost()
	assert(phone.hosts.failed[first + phone.ip] >= now + 9000)
	assert(not phone.hosts.failed.has(second + phone.ip))
	phone.remote.tick(now + 100)
	assert(not phone.panel.open_relay.visible and phone.local_pending(now + 100))
	phone.remote.tick(now + 12000)
	assert(phone.panel.open_relay.visible)
	# A late local service can still be used while a relay stream is pending.
	phone.remote.stream = phone.remote.Listener.new("https://example.org","","",-1,false,phone.remote.play,Callable())
	phone.remote.due = now + 60000
	phone.discover(now + 200)
	assert(phone.trying == second and phone.socket != null and phone.hosts.active == first)
	assert(phone.remote.apply_snapshot(quiet))
	assert(phone.trying == second and phone.remote.quiet and phone.hosts.active == first)
	await until(func(): return phone.state != "" and phone.hosts.active == second)
	assert(phone.remote.read_key == "second-computer-access" and phone.remote.stream == null)
	phone.forget_mac()
	registry.restore(base)
	assert(registry.label(first).begins_with("Office · Mac"))
	assert(registry.saved.keys() == [first] and phone.hosts.active == first)
	assert(vault.values() == ["first-computer-access"] and phone.remote.read_key == "first-computer-access")
	phone.go_offline()
	share.forget()
	print("Saved computers passed")

func two_mirrors(phone,windows,mac,services,first,second) -> void:
	assert(mac.server.listen(0,"127.0.0.1") == OK)
	OS.set_environment("SECOND_PORT",str(mac.server.get_local_port()))
	mac.address = "127.0.0.1"
	mac.next_check = Time.get_ticks_msec() + 3600000
	mac.enabled = true
	root.add_child(mac)
	mac.status("watching",1)
	phone.open_settings()
	await until(func(): return phone.panel.link.text.contains("Searching"))
	assert(phone.panel.link.text.contains(phone.hosts.identity(first)) and phone.route.text == "Wi-Fi")
	services["Mac-"+first.left(16)] = "10.0.0.12"
	await until(func(): return mac.listening and windows.listening and phone.route.text == "Wi-Fi · 2")
	assert(phone.panel.link.text.count("Wi-Fi connected") == 2)
	assert(phone.hosts.active == second and phone.remote.read_key == "second-computer-access")
	for app in ["codex","claude"]:
		mac.headline("Mac "+app,[],app)
		await until(func(): return phone.extra_story and phone.view.live.heads.back().name == "Mac "+app)
		assert(phone.view.live.heads.back().project == phone.hosts.identity(first))
		windows.headline("PC "+app,[],app)
		await until(func(): return not phone.extra_story and phone.view.live.heads.back().name == "PC "+app)
		assert(phone.view.live.heads.back().project == phone.hosts.identity(second))
	assert(phone.view.act.turns.size() == 2)
	# Keep the first line open while the other computer finishes its line.
	var sample := PackedByteArray([1,0,2,0])
	windows.socket.send_text("voice.start 24000")
	windows.socket.send(sample)
	await until(func(): return phone.voice.sound == sample)
	mac.socket.send_text("voice.start 16000")
	mac.socket.send(sample)
	mac.socket.send_text("voice.end")
	await until(func(): return phone.lines.complete)
	assert(phone.voice.rate == 24000 and phone.lines.sound == sample)
	windows.socket.send_text("voice.end")
	await until(func(): return phone.voice.rate == 16000 and phone.voice.complete)
	await until(func(): return not phone.voice.opened)
	# Keep the second connection during a primary outage, without pulling
	# the shared Relay or trying a second login to the remaining desktop.
	windows.drop()
	await until(func(): return phone.state == "" and phone.route.text == "Wi-Fi")
	mac.headline("Mac still live",[],"codex")
	await until(func(): return phone.extra_story and phone.view.live.heads.back().name == "Mac still live")
	assert(phone.remote.stream == null and mac.paired)
	await until(func(): return windows.listening and phone.route.text == "Wi-Fi · 2")
	# Lock the phone with both mirrors alive. One audio worker owns both
	# sockets until unlock. Check both cards and both PCM lines in order.
	var first_line := Semaphore.new()
	var second_line := Semaphore.new()
	var first_audio := Semaphore.new()
	var second_audio := Semaphore.new()
	var idle := Semaphore.new()
	phone.watch.output = func(_cmd,_status,_project,line):
		if _status == "Waiting" and line == "": idle.post()
		if line.ends_with("Mac locked"): first_line.post()
		if line.ends_with("PC locked"): second_line.post()
	phone.settings.keep("music",0)
	phone.audio_output = func(kind,_value := "",bytes := PackedByteArray()):
		if kind == "pcm":
			if bytes[0] == 1: first_audio.post()
			if bytes[0] == 2: second_audio.post()
		return "ok"
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(phone.listener and phone.listener.thread.is_started())
	mac.headline("Mac locked",[],"codex")
	await until(first_line.try_wait)
	windows.headline("PC locked",[],"claude")
	await until(second_line.try_wait)
	for host in [mac,windows]:
		host.socket.send_text("voice.start 24000")
		host.socket.send(sample if host == mac else PackedByteArray([2,0,2,0]))
		host.socket.send_text("voice.end")
	await until(first_audio.try_wait)
	await until(second_audio.try_wait)
	windows.status("watching",0)
	await until(idle.try_wait)
	mac.socket.send_text("voice.start 24000")
	mac.socket.send(sample)
	mac.socket.send_text("voice.end")
	await until(first_audio.try_wait)
	windows.status("watching",1)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	phone.audio_output = Callable()
	phone.settings.keep("music",40)
	await until(func(): return phone.extra.confirmed and phone.route.text == "Wi-Fi · 2")
	mac.shutdown()
	await until(func(): return phone.route.text == "Wi-Fi" and phone.panel.link.text.contains("Searching"))
	assert(windows.paired and phone.state == "watching")
	services.erase("Mac-"+first.left(16))
	mac.queue_free()
	phone.panel.close()
	print("Two Wi-Fi mirrors passed")

func check_wifi(phone) -> void:
	var path := ["unknown"]
	phone.wifi_status = func(): return path[0]
	var worker := Locked.new()
	worker.wifi = phone.wifi_status
	phone.offline = false
	var remote = phone.remote
	var key: String = remote.read_key
	remote.read_key = "" # Existing browser-only route, no external request.
	phone.update_wifi()
	remote.tick(1000)
	assert(not phone.no_wifi and not worker.without_wifi() and remote.due == 5000)
	phone.socket = WebSocketPeer.new()
	phone.state = "waiting"
	path[0] = "absent"
	phone.update_wifi()
	assert(phone.no_wifi and worker.without_wifi() and phone.socket == null and phone.state == "")
	path[0] = "no_network"
	phone.update_wifi()
	assert(phone.no_network and worker.without_wifi())
	path[0] = "absent"
	phone.update_wifi()
	assert(not phone.no_network and worker.without_wifi())
	worker.audio = func(_kind, _value = ""): return "ok"
	worker.voice_only = true
	worker.ip = "127.0.0.1"
	worker.origin = remote.origin
	worker.run(WebSocketPeer.new(),null)
	assert(worker.attempts == [remote.origin])
	# A Relay failure must still respect backoff. Cancel on a second poll.
	var polls := [0]
	worker.audio = func(_kind):
		polls[0] += 1
		return "ok" if polls[0] == 1 else "stop"
	assert(worker.wait_before_retry(60000,true))
	polls[0] = 0
	assert(not worker.wait_before_retry(60000,false))
	assert(not phone.local_pending(1050))
	remote.tick(1050)
	assert(remote.due == 1050 and phone.panel.open_relay.visible)
	remote.initial_wait = false
	remote.due = 3050
	remote.tick(1100)
	assert(remote.due == 3050)
	phone.go_offline()
	remote.tick(4000)
	assert(remote.due == 0 and remote.stream == null)
	path[0] = "available"
	phone.update_wifi()
	assert(not phone.no_wifi and not worker.without_wifi() and phone.offline)
	phone.retry_now()
	remote.tick(5000)
	assert(remote.due == 9000)
	remote.read_key = key
	phone.wifi_status = Callable()
	phone.go_offline()
