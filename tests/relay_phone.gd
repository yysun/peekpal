# Actual desktop Settings, TLS phone and relay. Only this fixture substitutes
# loopback addresses for Bonjour and the test server's HTTPS origin.
extends SceneTree
class Phone extends "res://phone.gd":
	var wifi := true
	func discover(now: int) -> void:
		if not wifi: return
		ip = "127.0.0.1"
		connect_pinned(now)

func _initialize() -> void:
	root.content_scale_size = Vector2i(2596,1200)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	create_timer(32.0).timeout.connect(quit.bind(1))
	run.call_deferred()

func wait_for(condition: Callable) -> void:
	var until := Time.get_ticks_msec() + 8000
	while not condition.call():
		if Time.get_ticks_msec() > until:
			quit(2)
			assert(false,"Relay transition timed out")
			return
		await process_frame

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	await wait_for(func(): return host.client.up)
	var screen = host.screen
	screen.open()
	screen.show_page(screen.PAGES.find("Relay"))
	screen.relay_url.text = "https://relay.example.org/?key=bad"
	screen.relay_save.pressed.emit()
	assert(screen.relay_error.text != "" and host.sites == null)
	screen.relay_url.text = "https://relay.example.org/"
	screen.relay_key.text = OS.get_environment("TEST_PUBLISHER")
	screen.relay_save.pressed.emit()
	assert(host.sites != null and screen.relay_key.text == "")
	screen.close()
	var mac = host.iphone.share
	mac.toggle()
	mac.verifier = "a".repeat(64).sha256_text()
	assert(mac.store.remember(true,mac.key,mac.pem,mac.verifier))
	var phone := Phone.new()
	phone.retry = Time.get_ticks_msec()+60000
	root.add_child(phone)
	await wait_for(func(): return phone.is_processing() and mac.address != "")
	phone.token = "a".repeat(64)
	phone.pem = mac.pem
	phone.cache = host.client.store_home.path_join("test-phone.json")
	assert(phone.save_pair())
	phone.retry = 0
	await wait_for(func(): return phone.remote.read_key != "")
	assert(phone.remote.read_key != host.sites.token and phone.remote.read_key != phone.token)
	assert(not FileAccess.get_file_as_string(phone.cache+".relay").contains(host.sites.token))
	print("Direct pairing shared read access")
	phone.wifi = false
	phone.lost()
	phone.remote.stop()
	phone.remote.origin = ""
	phone.remote.restore()
	assert(phone.remote.origin == "https://relay.example.org")
	phone.remote.due = 1
	host.present_headline("Remote flight",[],"codex","")
	await wait_for(func(): return phone.remote.active and phone.view.act.turns.size() == 2)
	var agents := {}
	for row in phone.remote.roster: agents[row[1]] = true
	assert(agents.has("codex") and agents.has("claude"))
	await wait_for(func(): return phone.remote.headline.get("text") == "Remote flight")
	phone.view.act.clock += 901.0
	assert(phone.view.act.live_turns().is_empty())
	phone.lost()
	assert(phone.status_bar.live.visible)
	host.sites.heartbeat = 0
	await wait_for(func(): return phone.view.act.live_turns().size() == 2)
	phone._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert(not phone.remote.active and not phone.remote.available() and phone.remote.http == null)
	phone._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	phone.remote.due = 1
	await wait_for(func(): return phone.remote.active)
	print("Node fallback showed both agents and a headline")
	phone.wifi = true
	phone.retry = 0
	await wait_for(func(): return phone.state != "" and not phone.remote.active)
	mac.relay_info = func(): return {"url":"https://example.owner.chatgpt.site"}
	await wait_for(func(): return phone.remote.origin.ends_with(".chatgpt.site"))
	assert(phone.remote.read_key == "" and not phone.panel.open_relay.visible)
	phone.wifi = false
	phone.lost()
	phone.remote.due = 1
	await wait_for(func(): return phone.panel.open_relay.visible)
	assert(phone.remote.http == null)
	phone.go_offline()
	assert(not phone.panel.open_relay.visible and not phone.remote.available())
	phone.forget_mac()
	assert(not FileAccess.file_exists(phone.cache + ".relay") and phone.remote.origin == "")
	screen.stop_sites.pressed.emit()
	await wait_for(func(): return host.sites.token == "")
	assert(preload("res://common/relay_access.gd").new(host.client).record == "")
	print("Wi-Fi resumed, Safari offered, stop and forget passed")
	quit()
