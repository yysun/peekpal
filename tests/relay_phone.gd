# Actual desktop Settings, TLS phone and relay. Only this fixture substitutes
# loopback addresses for Bonjour and the test server's HTTPS origin.
extends SceneTree
class Phone extends "res://phone.gd":
	var wifi := true
	func look_up(now: int) -> void: super.discover(now)
	func discover(now: int) -> void:
		if not wifi: return
		ip = "127.0.0.1"
		connect_pinned(now)

func _initialize() -> void:
	if "--adaptive" in OS.get_cmdline_user_args():
		quiet_listening.call_deferred()
		return
	root.content_scale_size = Vector2i(2596,1200)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	create_timer(80.0).timeout.connect(quit.bind(1))
	run.call_deferred()

func wait_for(condition: Callable, seconds := 8, label := "Relay transition") -> void:
	var until := Time.get_ticks_msec() + seconds * 1000
	while not condition.call():
		if Time.get_ticks_msec() > until:
			quit(2)
			assert(false, label + " timed out")
			return
		await process_frame

func run() -> void:
	check_cursor()
	check_recovery()
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	await wait_for(func(): return host.client.up)
	for engine in ["qwen", "kokoro"]: check_pacing(host, engine)
	var screen = host.screen
	screen.open()
	assert(screen.tabs[6].visible)
	screen.show_page(screen.PAGES.find("Relay"))
	assert(not screen.relay_url.is_visible_in_tree())
	screen.relay_advanced.button_pressed = true
	assert(screen.relay_url.is_visible_in_tree())
	screen.relay_url.text = "https://relay.example.org/?key=bad"
	screen.relay_save.pressed.emit()
	assert(screen.relay_error.text != "" and host.sites == null)
	screen.relay_url.text = "https://relay.example.org/"
	screen.relay_save.pressed.emit()
	await wait_for(func(): return screen.relay_copy.visible)
	assert(screen.relay_code.visible)
	var command: PackedStringArray = screen.relay_instruction.text.split(" ")
	assert(host.sites == null and command.size() == 4 and command[2] == "approve")
	var shell = preload("res://common/shell.gd")
	assert(shell.run(OS.get_environment("TEST_NODE"),[OS.get_environment("TEST_CLI"),command[2],command[3]]) == 0)
	await wait_for(func(): return host.sites != null)
	var restored = preload("res://common/sites.gd").new()
	assert(restored.restore(host.client) and restored.token == host.sites.token)
	# A second publisher uses the same saved credentials but has its own run.
	var first = host.sites
	await wait_for(func(): return first.note == "Relay live")
	host.sites = restored
	restored.host = host
	restored.reset()
	root.add_child(restored)
	await wait_for(func(): return screen.relay_note.text == "Another window is sharing")
	assert(host.view.foot.text.contains("Another window is sharing"))
	assert(first.note == "Relay live" and restored.token != "" and restored.due > Time.get_ticks_msec())
	host.sites = first
	restored.free()
	host.footer()
	screen.sync()
	screen.relay_save.pressed.emit()
	assert(screen.approval == null)
	print("Node approved and remembered")
	await wait_for(func(): return screen.pair_browser.visible)
	screen.pair_browser.pressed.emit()
	var pending = screen.pair_request
	screen.relay_url.text = "https://different.example.org"
	screen.pair_result(HTTPRequest.RESULT_SUCCESS,200,[],"AAAA-AAAA-AAAA-AAAA".to_utf8_buffer(),pending)
	assert(screen.pair_request == null and screen.relay_instruction.text == "")
	screen.pair_browser.pressed.emit()
	assert(screen.pair_request == null)
	screen.relay_url.text = host.sites.origin()
	screen.pair_browser.pressed.emit()
	screen.pair_result(HTTPRequest.RESULT_SUCCESS,404,[],PackedByteArray(),screen.pair_request)
	assert(screen.relay_error.text.contains("Update") and not screen.relay_code.visible)
	screen.pair_browser.pressed.emit()
	screen.pair_result(HTTPRequest.RESULT_SUCCESS,200,[],"unexpected response".to_utf8_buffer(),screen.pair_request)
	assert(not screen.relay_code.visible and screen.relay_instruction.text == "")
	assert(screen.relay_error.text.contains("Could not pair"))
	screen.pair_browser.pressed.emit()
	await wait_for(func(): return screen.relay_code.visible)
	var browser_code: String = screen.relay_instruction.text
	assert(browser_code.length() == 19 and browser_code != command[3])
	var browser := HTTPRequest.new()
	browser.max_redirects = 0
	browser.timeout = 3
	root.add_child(browser)
	var origin := OS.get_environment("TEST_HTTP")
	for expected in [303,403]:
		var headers := ["Origin: " + origin,"Content-Type: application/x-www-form-urlencoded"]
		assert(browser.request(origin + "/pair",headers,HTTPClient.METHOD_POST,"code=" + browser_code) == OK)
		var response: Array = await browser.request_completed
		assert(response[1] == expected, "Unexpected browser pairing response " + str(response[1]))
	browser.queue_free()
	screen.pair_until = 1
	await wait_for(func(): return not screen.relay_code.visible)
	assert(screen.relay_instruction.text == "")
	screen.pair_browser.pressed.emit()
	screen.show_page(0)
	assert(screen.pair_request == null and screen.relay_instruction.text == "")
	screen.show_page(screen.PAGES.find("Relay"))
	print("Browser paired from Settings")
	screen.close()
	var mac = host.iphone.share
	mac.toggle()
	mac.verifier = "a".repeat(64).sha256_text()
	assert(mac.store.remember(true,mac.key,mac.pem,mac.verifier))
	var phone := Phone.new()
	phone.retry = Time.get_ticks_msec()+60000
	root.add_child(phone)
	await wait_for(func(): return phone.is_processing() and mac.address != "")
	await shared_relay(phone)
	phone.token = "a".repeat(64)
	phone.pem = mac.pem
	phone.platform = "Windows" if OS.get_name() == "Windows" else "Mac"
	phone.cache = host.client.store_home.path_join("test-phone.json")
	assert(phone.save_pair())
	phone.retry = 0
	await wait_for(func(): return phone.remote.read_key != "")
	assert(phone.remote.read_key != host.sites.token and phone.remote.read_key != phone.token)
	assert(not FileAccess.get_file_as_string(phone.cache+".relay").contains(host.sites.token))
	print("Direct pairing shared read access")
	await fallback(phone, host, mac)
	# The paired desktop remains reachable throughout a forced Relay session.
	phone.open_settings()
	await wait_for(func(): return phone.panel.relay_only.is_visible_in_tree())
	phone.panel.relay_only.button_pressed = true
	assert(phone.socket == null and phone.skip_direct() and not phone.no_wifi)
	await wait_for(func(): return phone.remote.active and not mac.paired)
	assert(phone.panel.relay_only.text == "On" and phone.state == "")
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	await wait_for(func(): return phone.remote.active)
	assert(not mac.paired and phone.socket == null)
	phone.panel.relay_only.button_pressed = false
	assert(phone.remote.active)
	await wait_for(func(): return mac.mirror and not phone.remote.active)
	phone.panel.close()
	phone.wifi = false
	phone.lost()
	phone.remote.stop()
	phone.remote.origin = ""
	phone.remote.restore()
	assert(phone.remote.origin == "https://relay.example.org")
	phone.remote.due = 1
	host.view.crew()
	var desktop = host.view.planes.filter(func(p): return p.app == "codex" and p.turn != null)
	assert(desktop.size() == 2 and desktop[0].turn != desktop[1].turn)
	host.present_headline("Remote flight",[],"codex",desktop[1].turn,"Both planes took off.")
	await wait_for(func(): return host.view.speaking() == desktop[1], 5, "Desktop speaker")
	await wait_for(func(): return phone.remote.active and phone.view.act.turns.size() == 3)
	var agents := {}
	for row in phone.remote.roster: agents[row[1]] = true
	assert(agents.has("codex") and agents.has("claude"))
	phone.view.crew()
	var pilots = phone.view.planes.filter(func(p): return p.app == "codex" and p.turn != null)
	assert(pilots.size() == 2 and pilots[0].turn != pilots[1].turn)
	print("Two Codex chats assigned distinct planes")
	assert(phone.idle_music.idle_since == -1)
	await wait_for(func(): return phone.remote.headline.get("text") == "Remote flight")
	assert(phone.view.original == "Both planes took off.")
	await wait_for(func(): return phone.route.text == "Relay")
	assert(phone.route.is_visible_in_tree() and not phone.gear.visible)
	phone.tap_sky(false)
	await wait_for(func(): return phone.gear.visible)
	phone.peek = Time.get_ticks_msec() - 1
	await wait_for(func(): return not phone.gear.visible)
	phone.view.act.clock += 901.0
	assert(phone.view.act.live_turns().is_empty())
	phone.lost()
	assert(phone.status_bar.live.visible)
	host.sites.commits += 1
	await wait_for(func(): return phone.view.act.live_turns().size() == 3)
	var current = phone.remote.sequence
	assert(phone.remote.apply_snapshot({"run":phone.remote.run,"seq":float(current),"snapshot":null}))
	assert(phone.remote.active and phone.remote.quiet and phone.remote.headline.is_empty())
	host.sites.commits += 1
	await wait_for(func(): return not phone.remote.quiet and phone.remote.sequence > current)
	await relay_audio(phone, host, "codex")
	phone._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not phone.remote.active and not phone.remote.available() and phone.remote.stream == null)
	phone._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active)
	assert(phone.link_text() == "Relay · From " + phone.hosts.identity(phone.hosts.active))
	print("Node fallback showed both agents and a headline")
	phone.wifi = true
	phone.retry = 0
	await wait_for(func(): return phone.state != "" and not phone.remote.active)
	var vault := {}
	phone.remote.vault = func(action,scope,key):
		if action == "set": vault[scope] = key
		if action == "get": return vault.get(scope,"")
		if action == "clear": vault.clear()
		return "ok"
	var site := {"url":"https://example.owner.chatgpt.site","sites":"test-site-access-token"}
	mac.relay_info = func(): return site.duplicate()
	await wait_for(func(): return phone.remote.read_key == site.sites)
	assert(not FileAccess.get_file_as_string(phone.cache+".relay").contains(site.sites))
	phone.wifi = false
	phone.lost()
	phone.remote.read_key = ""
	phone.remote.restore()
	assert(phone.remote.read_key == site.sites)
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active)
	assert(not phone.panel.open_relay.visible and phone.remote.roster.size() == 3)
	await wait_for(func(): return phone.route.text == "Relay" and not phone.gear.visible)
	assert(phone.link_text() == "Relay · Source unknown")
	await relay_audio(phone, host, "claude")
	phone.remote.stop()
	phone.remote.due = 1
	# The relay and the search for the Mac never wait in the same lookup queue.
	phone.query = 99
	phone.remote.due = 1
	for i in 3: await process_frame
	assert(phone.remote.stream == null)
	phone.query = -1
	await wait_for(func(): return phone.remote.stream != null)
	phone.look_up(Time.get_ticks_msec())
	assert(phone.query == -1)
	# Let the next socket restore the flight without a manual reconnect.
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active and phone.remote.roster.size() == 3)
	assert(phone.link_text() == "Relay · Source unknown")
	# A restarted Mac does not know yet whether it may share the key. The phone keeps its own.
	mac.relay_info = func(): return null
	phone.wifi = true
	phone.retry = 0
	await wait_for(func(): return phone.state != "" and not phone.remote.active)
	await wait_for(func(): return phone.route.text == "Wi-Fi" and phone.route.is_visible_in_tree())
	assert(not phone.gear.visible)
	await create_timer(0.5).timeout
	assert(phone.state != "" and mac.sent_relay == "")
	assert(phone.remote.read_key == site.sites and vault.values() == [site.sites])
	print("Sites fallback restored and direct Wi-Fi resumed")
	mac.relay_info = func(): return {"url":"https://example.owner.chatgpt.site"}
	await wait_for(func(): return vault.is_empty())
	await wait_for(func(): return phone.remote.origin.ends_with(".chatgpt.site"))
	assert(phone.remote.read_key == "" and not phone.panel.open_relay.visible)
	phone.wifi = false
	phone.lost()
	phone.remote.due = 1
	await wait_for(func(): return phone.panel.open_relay.visible)
	assert(phone.route.is_visible_in_tree() and phone.route.text == "Reconnecting…" and phone.gear.visible)
	assert(phone.remote.stream == null)
	phone.go_offline()
	assert(not phone.panel.open_relay.visible and not phone.remote.available())
	phone.forget_mac()
	assert(not FileAccess.file_exists(phone.cache + ".relay") and phone.remote.origin == "")
	screen.open()
	screen.relay_advanced.button_pressed = true
	var original = host.sites
	screen.relay_url.text = "https://fixture.owner.chatgpt.site"
	screen.relay_save.pressed.emit()
	screen.relay_save.pressed.emit()
	assert(screen.approval == null and original.access.current())
	screen.relay_save.pressed.emit()
	assert(not screen.relay_code.visible)
	screen.approval.deadline = 1
	await wait_for(func(): return screen.approval == null)
	assert(host.sites == original and original.access.current() and screen.relay_error.text.contains("expired"))
	for target in ["https://wrong.owner.chatgpt.site","https://fixture.owner.chatgpt.site"]:
		screen.relay_save.pressed.emit()
		assert(screen.relay_copy.visible and screen.relay_error.text.contains("Codex") and screen.relay_instruction.text.contains("fixture.owner.chatgpt.site"))
		assert(screen.relay_instruction.text.contains("web/relay/SITES.md") and screen.relay_instruction.text.contains(screen.approval.code))
		var request_id = screen.approval.code
		if OS.get_name() == "Windows":
			var delivered: bool = shell.run(OS.get_environment("TEST_NODE"),[OS.get_environment("TEST_HANDOFF"),host.client.project,target,request_id,host.client.store_home]) == 0
			if target.contains("wrong"):
				assert(not delivered and screen.approval != null and host.sites == original and original.access.current())
				screen.cancel_approval()
				continue
			assert(delivered)
		else:
			var handoff := """cd "$1" && printf '%s\n' test-site-access-token | /bin/sh "$TEST_AUTHORIZE" "$2" "$3" --history-home "$4" """
			assert(shell.run("/bin/sh",["-c",handoff,"peekpal",host.client.project,target,request_id,host.client.store_home]) == 0)
		await wait_for(func(): return screen.approval == null)
		if target.contains("wrong"):
			assert(host.sites == original and original.access.current() and screen.relay_error.text.contains("match"))
		else:
			assert(host.sites.origin() == target and host.sites.writer != host.sites.token)
			await wait_for(func(): return host.sites.protected_site)
			assert(host.sites.answered and host.sites.phone_access().has("sites"))
			host.sites.answered = false
			assert(host.sites.phone_access() == null)
			host.sites.answered = true
			assert(not screen.can_pair())
			restored = preload("res://common/sites.gd").new()
			assert(restored.restore(host.client) and restored.writer == host.sites.writer and restored.token == "test-site-access-token")
			restored.free()
			print("Guarded Site approved and remembered")
	screen.stop_sites.pressed.emit()
	await wait_for(func(): return host.sites.token == "")
	assert(host.sites.access.stopped() and screen.stop_sites.text == "Start")
	screen.relay_forget.pressed.emit()
	assert(screen.relay_url.text == "" and screen.relay_url.is_visible_in_tree())
	assert(preload("res://common/relay_access.gd").new(host.client).record == "")
	print("Wi-Fi resumed, Safari offered, stop and forget passed")
	quit()

# Observe native commands after joining the real polling worker.
class Sink extends RefCounted:
	var pcm := PackedByteArray()
	var stop := Semaphore.new()
	var call_started := Semaphore.new()
	var call_held := Semaphore.new()
	var call_finished := Semaphore.new()
	var received := Semaphore.new()
	var changed := Semaphore.new()
	var headlines := []
	var ended := false
	var plays := 0
	var speech_only := false
	var gap := Semaphore.new()
	var recovered := Semaphore.new()
	var offline := false
	func play(kind, value := "", bytes := PackedByteArray()) -> String:
		if kind == "playing" and stop.try_wait(): return ""
		if kind == "playing" and call_started.try_wait():
			call_held.post()
			return "paused"
		if kind == "rejoin": return "ok" if call_finished.try_wait() else "paused"
		if kind == "play": plays += 1
		if kind == "voice.only": speech_only = true
		if kind == "headline":
			if value == "Reconnecting…":
				offline = true
				gap.post()
			elif offline:
				offline = false
				recovered.post()
			headlines.append(value)
			changed.post()
		if kind == "pcm":
			assert(is_equal_approx(float(value), 0.4))
			pcm.append_array(bytes)
			received.post()
		if kind == "end": ended = true
		return "ok"

func emit_line(host, app: String, text: String, pcm: PackedByteArray, kind := "") -> void:
	host.iphone.share.headline(text, [], app, "", "", kind)
	host.speech.live = true
	host.speech.last = text
	host.speech.line_started.emit(24000)
	host.speech.line_sound.emit(pcm)
	host.speech.line_ended.emit()
	assert(not host.sites.voice.line.is_empty())

func fallback(phone, host, mac) -> void:
	host.speech.wanted = "qwen" if OS.get_name() == "Windows" else "kokoro"
	host.speech.get(host.speech.wanted).available = true
	var out := Sink.new()
	phone.audio_output = out.play
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	mac.set_process(false)
	mac.server.stop()
	mac.drop()
	await wait_for(func(): return out.gap.try_wait(), 8, "Detect outage")
	host.iphone.share.headline("Via Relay", [], "codex")
	# Give the phone a chance to connect before the next event.
	await create_timer(2.0).timeout
	host.sites.commits += 1
	await wait_for(func(): return out.recovered.try_wait(), 12, "Fresh Relay after gap")
	# Bring Wi-Fi back, then drop the Relay. Recovery stays on Relay.
	mac.address = ""
	mac.set_process(true)
	await wait_for(func(): return mac.server.is_listening())
	var mode := OS.get_environment("TEST_SITE_MODE")
	var down := FileAccess.open(mode, FileAccess.WRITE)
	down.store_string("down")
	down.close()
	await wait_for(func(): return out.gap.try_wait(), 8, "Detect outage")
	assert(DirAccess.remove_absolute(mode) == OK)
	await create_timer(1.0).timeout
	host.sites.commits += 1
	await wait_for(func(): return out.recovered.try_wait(), 12, "Fresh Relay after gap")
	assert(not mac.paired)
	host.sites.commits += 1
	await wait_for(func(): return host.sites.voice.listening(), 8, "Relay listener lease")
	var pcm := PackedByteArray()
	pcm.resize(48000)
	pcm.fill(13)
	emit_line(host, "codex", "After handoff", pcm)
	await wait_for(func(): return out.received.try_wait(), 8, "New voice after recovery")
	await create_timer(0.4).timeout
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(out.pcm == pcm and out.plays == 1 and out.headlines[-1] == "After handoff")
	phone.audio_output = Callable()
	host.speech.live = false
	host.sites.voice.cancel()
	await wait_for(func(): return mac.mirror)
	print("Direct to Relay recovery passed")

func relay_audio(phone, host, app: String) -> void:
	host.speech.wanted = "qwen" if app == "codex" else "kokoro"
	host.speech.get(host.speech.wanted).available = true
	host.sites.commits += 1
	await wait_for(func(): return host.sites.voice.listening() and phone.remote.stream and not phone.remote.stream.decoder.initial)
	var pcm := PackedByteArray()
	pcm.resize(48000)
	pcm.fill(17)
	emit_line(host, app, "Foreground " + app, pcm, "user")
	await wait_for(func(): return phone.voice.complete and phone.voice.sound == pcm)
	assert(phone.view.live.heads[-1].receipt)
	phone.open_settings()
	phone.panel.sliders.voice.value = 0
	assert(not phone.voice.opened and phone.remote.stream == null or not phone.remote.stream.enabled)
	phone.panel.sliders.voice.value = 40
	phone.panel.close()
	await wait_for(func(): return phone.remote.stream and not phone.remote.stream.decoder.initial)
	assert(not phone.voice.opened)
	var out := Sink.new()
	phone.audio_output = out.play
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(phone.listener.thread.is_started() and phone.remote.stream == null)
	await create_timer(0.9).timeout
	assert(phone.listener.thread.is_alive())
	var mode := OS.get_environment("TEST_SITE_MODE")
	if app == "claude":
		var down := FileAccess.open(mode, FileAccess.WRITE)
		down.store_string("down")
		down.close()
		await wait_for(func(): return out.gap.try_wait(), 8, "Detect outage")
		emit_line(host, app, "Missed", pcm)
		await create_timer(0.5).timeout
		assert(DirAccess.remove_absolute(mode) == OK)
		await create_timer(1.5).timeout
		host.sites.commits += 1
		await wait_for(func(): return out.recovered.try_wait(), 12, "Fresh Relay after gap")
	else:
		out.call_started.post()
		await wait_for(func(): return out.call_held.try_wait())
		emit_line(host, app, "While talking", pcm)
		await create_timer(0.6).timeout
		out.call_finished.post()
		await wait_for(func(): return out.gap.try_wait())
		await create_timer(1.1).timeout
		host.sites.commits += 1
		await wait_for(func(): return out.recovered.try_wait(), 12, "Post-call Relay reconnect")
	pcm.fill(28)
	emit_line(host, app, "Background " + app, pcm)
	await wait_for(func(): return out.received.try_wait(), 8, "New voice after recovery")
	if app == "claude":
		var file := FileAccess.open(mode, FileAccess.WRITE)
		file.store_string("revoked")
		file.close()
	else: out.stop.post()
	await wait_for(func(): return not phone.listener.thread.is_alive())
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(out.ended and out.pcm == pcm and phone.listener == null)
	assert(out.plays == 1)
	if app == "claude":
		assert(out.headlines == ["Foreground claude", "Reconnecting…", "Missed", "Background claude"])
		print("Temporary Relay outage recovered")
	else:
		assert(out.headlines == ["Foreground codex", "Reconnecting…", "While talking", "Background codex"])
		print("Call resumed Relay speech without missed audio")
	phone.audio_output = Callable()
	if app == "claude":
		var file := FileAccess.open(mode, FileAccess.WRITE)
		file.store_string("old")
		file.close()
		phone.remote.due = 1
		await wait_for(func(): return not phone.remote.active and phone.remote.message == "Relay refused access")
		assert(not phone.voice.opened)
		assert(DirAccess.remove_absolute(mode) == OK)
		phone.remote.stop()
		print("Revoked listener stopped and denied upgrades stayed offline")
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active and phone.remote.stream != null)
	assert(not phone.voice.opened)
	host.speech.live = false
	host.sites.voice.cancel()
	if app == "codex":
		phone.open_settings()
		phone.panel.sliders.voice.value = 0
		phone.panel.close()
		var muted := Sink.new()
		phone.audio_output = muted.play
		phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
		assert(muted.changed.try_wait())
		host.iphone.share.headline("Muted update", [{"name":"Private topic"}], app)
		await wait_for(func(): return muted.changed.try_wait())
		host.iphone.share.headline("", [])
		await wait_for(func(): return muted.changed.try_wait())
		phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
		assert(muted.headlines == ["Background codex", "Muted update", ""] and muted.pcm.is_empty())
		phone.audio_output = Callable()
		phone.panel.sliders.voice.value = 40
		phone.remote.due = 1
		await wait_for(func(): return phone.remote.active)
	phone.open_settings()
	phone.panel.sliders.music.value = 0
	phone.panel.close()
	await wait_for(func(): return phone.remote.stream and not phone.remote.stream.decoder.initial)
	var spoken := Sink.new()
	phone.audio_output = spoken.play
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_PAUSED)
	assert(phone.listener.voice_only)
	await create_timer(1.0).timeout
	emit_line(host, app, "Voice alone " + app, pcm)
	await wait_for(func(): return spoken.received.try_wait(), 8, "Voice-only Relay")
	phone.notification(MainLoop.NOTIFICATION_APPLICATION_RESUMED)
	assert(spoken.speech_only and spoken.plays == 0 and spoken.headlines.is_empty() and spoken.pcm == pcm)
	phone.audio_output = Callable()
	phone.panel.sliders.music.value = 40
	host.speech.live = false
	host.sites.voice.cancel()
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active)
	print("Foreground and background voice passed for ", app)

func check_recovery() -> void:
	var output := Sink.new()
	var read := preload("res://common/iphone/relay_listener.gd").new("https://relay.example.org", "", "", -1, false, Callable(), func(text): return output.play("headline", text) == "ok")
	var packet := {"run":"a".repeat(32), "seq":1.0, "snapshot":{"ready":true,"flight":{},"story":{"text":"stale"}}}
	assert(read.accept(packet, 100) and read.accept(packet, 200))
	assert(not read.live and output.headlines.is_empty())
	assert(not read.step(read.fresh_until) and read.retry)
	var resume := preload("res://common/iphone/relay_listener.gd").new("https://relay.example.org", "", packet.run, 100, false, Callable(), func(text): return output.play("headline", text) == "ok")
	resume.rejoining = true
	packet.snapshot.ready = false
	assert(resume.accept(packet, 300) and resume.rejoining)
	packet.snapshot.ready = true
	for seq in [99.0, 100.0, 100.0]:
		packet.seq = seq
		assert(resume.accept(packet, 400) and not resume.live and resume.seq == 100 and output.headlines.is_empty())
	packet.seq = 101.0
	packet.snapshot.story.text = "fresh"
	assert(resume.accept(packet, 500) and resume.live and output.headlines == ["fresh"])
	# A live Relay snapshot can show a question with zero active tasks.
	packet.snapshot.flight.crew = [[1.0, "codex", true]]
	var start := 1000
	for app in ["codex", "claude"]:
		packet.seq += 1.0
		packet.snapshot[app] = {"active":0.0}
		assert(resume.accept(packet, start))
		assert(is_equal_approx(resume.idle_music.factor(start + 305000), 0.05))
		packet.snapshot[app].active = 1.0
		assert(resume.accept(packet, start + 305000)) # Duplicate cannot wake music.
		assert(is_equal_approx(resume.idle_music.factor(start + 310000), 0.05))
		packet.seq += 1.0
		assert(resume.accept(packet, start + 310000))
		assert(is_equal_approx(resume.idle_music.factor(start + 312500), 0.525))
		assert(resume.idle_music.factor(start + 315000) == 1.0)
		packet.snapshot[app].active = 0.0
		start += 320000
	var quiet = {"run":packet.run,"seq":packet.seq,"snapshot":null}
	assert(resume.accept(quiet, start) and resume.live and output.headlines[-1] == "Relay connected")
	assert(resume.idle_music.idle_since == -1)
	var cold = preload("res://common/iphone/relay_listener.gd").new("https://relay.example.org", "", "", -1, false, Callable(), func(_text): return true)
	assert(cold.accept(quiet, start))
	assert(is_equal_approx(cold.idle_music.factor(start+125000), 0.5))
	assert(is_equal_approx(cold.idle_music.factor(start+305000), 0.05))
	assert(resume.accept(quiet, start+12000) and resume.fresh_until == start+27000)
	assert(not resume.accept({"run":packet.run,"seq":packet.seq}, start+12010))
	packet.seq += 1.0
	assert(resume.accept(packet, start+12020) and output.headlines[-1] == "fresh")
	packet.run = "c".repeat(32)
	packet.snapshot.story.text = "Next project"
	assert(resume.accept(packet, start+12030) and output.headlines[-1] == "Next project")
	assert(resume.accept(quiet, start+12040) and resume.run == quiet.run and not resume.retry)
	for code in [301, 302, 401, 403, 404]:
		assert(not read.failure(code) and not read.retry)
	for code in [408, 429, 503]:
		assert(not read.failure(code) and read.retry)

# Exercise the publisher with a delayed engine and irregular polls.
func check_pacing(host, engine: String) -> void:
	var voice := preload("res://common/sites_voice.gd").new()
	voice.host = host
	var speech = host.speech
	var player = speech.get(engine)
	var previous := [speech.wanted,player.available,speech.muted]
	speech.wanted = engine
	player.available = true
	speech.muted = true
	speech.live = true
	speech.last = "sample"
	player.saying = 1
	var story := {"text":"sample"}
	var saved_story = host.iphone.share.snapshot
	host.iphone.share.snapshot = story
	var start := Time.get_ticks_msec()
	voice.begin(24000)
	assert(voice.line.is_empty())
	voice.until = start + 12000
	voice.begin(24000)
	var chunk := PackedByteArray()
	chunk.resize(24000)
	voice.append(chunk)
	assert(not voice.sample(story,start).has("line"))
	assert(voice.needs_check(start + 10500,story))
	for n in range(1,8):
		chunk.fill(n)
		voice.append(chunk)
	assert(not voice.sample(story,start + 500).has("line"))
	player.started = true
	assert(not voice.sample(story,start + 900).has("line"))
	player.relay_ready = true
	var now := start + 2000
	assert(voice.sample(story,now).line.chunks.size() == 3)
	voice.finish()
	var seen := []
	for delay in [270,840,1170,1950,2710]:
		var line = voice.sample(story,now + delay).line
		assert(line.chunks.size() <= 5 and line.first <= seen.size())
		for i in range(seen.size() - line.first,line.chunks.size()):
			seen.append(Marshalls.base64_to_raw(line.chunks[i])[0])
		assert(seen.size() * 500 > delay)
	assert(seen == range(8) and voice.line.end)
	player.started = false
	player.relay_ready = false
	# The Mac muted-host fixture supplies two seconds in a single burst.
	voice.begin(24000)
	for i in 4: voice.append(chunk)
	voice.finish()
	var first = voice.sample(story, now).line
	assert(first.chunks.size() == 3 and not first.end)
	var last = voice.sample(story, now + 500).line
	assert(last.first == 0 and last.chunks.size() == 4 and last.end)
	voice.begin(24000)
	voice.append(PackedByteArray([1,2]))
	voice.finish()
	assert(voice.sample(story).line.end)
	voice.cancel()
	assert(not voice.sample(story).has("line"))
	host.iphone.share.snapshot = saved_story
	player.saying = 0
	speech.live = false
	speech.last = ""
	speech.wanted = previous[0]
	player.available = previous[1]
	speech.muted = previous[2]
	print("Relay voice pacing passed for ", engine)

func shared_relay(phone) -> void:
	phone.token = "a".repeat(64)
	phone.remote.origin = "https://fixture.owner.chatgpt.site"
	phone.remote.read_key = "fixture-both"
	phone.panel.relay_only.set_pressed_no_signal(true)
	phone.voice.hold(true)
	await wait_for(func(): return phone.lines.complete and phone.route.text == "Relay · 2",8,"Both Relay publishers")
	assert(phone.voice.sound == PackedByteArray([1,0]) and phone.lines.sound == PackedByteArray([2,0]))
	var titles = phone.view.live.heads.map(func(h): return h.name)
	assert("Mac progress" in titles and "Windows progress" in titles)
	phone.voice.hold(false)
	await wait_for(func(): return phone.voice.sound == PackedByteArray([2,0]))
	await wait_for(func(): return not phone.voice.opened)
	# Stop one publisher, then deliver a late frame from the other one.
	# Neither may erase the still-live current title or replay its audio.
	var stream = phone.remote.stream
	var now := Time.get_ticks_msec()
	var stopped := {"feed":0,"event":null,"audio":0}
	assert(stream.frame(JSON.stringify(stopped).to_utf8_buffer(),true,now))
	assert(not stream.both_live() and phone.remote.active and phone.remote.run == "1".repeat(32))
	var stale := {"feed":1,"event":{"run":"1".repeat(32),"seq":1,"snapshot":null},"audio":0}
	assert(stream.frame(JSON.stringify(stale).to_utf8_buffer(),true,now))
	assert(phone.remote.headline.text == "Windows progress" and not phone.voice.opened)
	stopped.feed = 1
	assert(not stream.frame(JSON.stringify(stopped).to_utf8_buffer(),true,now) and stream.retry)
	phone.remote.stop()
	phone.remote.read_key = ""
	phone.remote.origin = ""
	phone.panel.relay_only.set_pressed_no_signal(false)
	var out := Sink.new()
	var session := preload("res://common/iphone/listening.gd").new()
	var start := Time.get_ticks_msec()
	session.voice = 0.4
	session.audio = func(kind, value := "", bytes := PackedByteArray()):
		if kind == "playing" and (out.pcm.size() >= 4 or Time.get_ticks_msec() > start + 5000): return ""
		return out.play(kind,value,bytes)
	var listener = preload("res://common/iphone/relay_listener.gd").new(
		"https://fixture.owner.chatgpt.site","OAI-Sites-Authorization: Bearer fixture-both",
		"", -1, true, session.relay_sound, session.headline)
	session.poll_relay(listener)
	listener.close()
	assert(out.pcm == PackedByteArray([1,0,2,0]))
	assert("Mac progress" in out.headlines and "Windows progress" in out.headlines)
	print("Both Sites publishers reached the foreground and locked player")

func check_cursor() -> void:
	var sent := []
	var decoder = preload("res://common/iphone/relay_voice.gd").new(func(kind, data):
		sent.append(data.size() if kind == "pcm" else kind)
		return true)
	var bytes := PackedByteArray()
	bytes.resize(24000)
	var line := {"id":1.0,"first":0.0,"end":false}
	var sample := {"voice":{"state":"listening","line":line},"story":{"text":"sample"}}
	assert(decoder.accept(sample, bytes) and decoder.cursor() == "1.1" and sent.is_empty())
	line.id = 2.0
	assert(decoder.accept(sample, bytes) and decoder.accept(sample, bytes))
	assert(sent == ["voice.start 24000",24000])
	line.first = 2.0
	assert(decoder.accept(sample, bytes) and sent.pop_back() == "voice.stop")
	sent.clear()
	line.id = 3.0
	line.first = 0.0
	var huge := PackedByteArray()
	huge.resize(120002)
	for invalid in [PackedByteArray([1]), PackedByteArray([1,2]), huge]:
		assert(decoder.accept(sample, invalid) and sent.is_empty())
	assert(decoder.accept(sample, bytes))
	sample.story.text = "replacement"
	assert(decoder.accept(sample, bytes) and sent.pop_back() == "voice.stop")
	sent.clear()
	line.id = 1.0
	assert(decoder.accept(sample, bytes) and sent.is_empty())
	assert(decoder.accept({}) and sent.is_empty())
	var stream = preload("res://common/iphone/relay_listener.gd").new("", "", "", -1, true, Callable(), Callable())
	for malformed in [PackedByteArray([1]), PackedByteArray([255,255,255,255]), PackedByteArray([8,0,0,0,1])]:
		assert(not stream.frame(malformed, false, 0))

# Run the production background loop against a dedicated TLS Site fixture.
# Count wakeups at the native audio bridge, without playing anything.
func quiet_listening() -> void:
	var session := preload("res://common/iphone/listening.gd").new()
	var out := Sink.new()
	var wakes := [0]
	var start := Time.get_ticks_msec()
	session.voice = 0.4
	session.audio = func(kind, value := "", bytes := PackedByteArray()):
		if kind == "playing":
			var elapsed := Time.get_ticks_msec() - start
			if elapsed < 5000: wakes[0] += 1
			if elapsed > 15000 or out.pcm.size() >= 2 + 9 * 24000: return ""
		return out.play(kind, value, bytes)
	var reader := preload("res://common/iphone/relay_listener.gd").new(
		"https://example.owner.chatgpt.site", "OAI-Sites-Authorization: Bearer fixture-quiet",
		"a".repeat(32), 0, true, session.relay_sound, session.headline)
	session.poll_relay(reader)
	reader.close()
	var expected := PackedByteArray([1, 2])
	for n in 9:
		var chunk := PackedByteArray()
		chunk.resize(24000)
		chunk.fill(n + 1)
		expected.append_array(chunk)
	assert(out.headlines[0] == "Relay connected")
	assert(out.pcm == expected and reader.decoder.cursor() == "2.9")
	assert(wakes[0] > 0 and wakes[0] < 120)
	print("Quiet loop checks in 5 seconds: ", wakes[0])
	quit()
