# A real viewer in a disposable workspace. Only the test harness writes controls.
extends SceneTree

func _initialize() -> void:
	create_timer(45.0).timeout.connect(quit.bind(1))
	run.call_deferred()

func run() -> void:
	var host = load("res://main.tscn").instantiate()
	root.add_child(host)
	while not host.client.up: await process_frame
	var screen = host.screen
	var folder := OS.get_environment("HOME")
	var last := ""
	print("ready")
	while true:
		await process_frame
		var relay = host.sites
		if relay != null and last != relay.run + relay.note:
			last = relay.run + relay.note
			print("status ",relay.note)
			if relay.protected_site and relay.note == "Sites live":
				print("live ",relay.origin()," ",relay.run)
			if relay.note == "Stopped" or last.ends_with(" stopped"):
				assert(relay.token == "" and relay.phone_access().is_empty())
				print("stopped")
		var path := folder.path_join("action")
		if not FileAccess.file_exists(path): continue
		var action := FileAccess.get_file_as_string(path)
		DirAccess.remove_absolute(path)
		if action == "quit":
			quit()
			return
		if action == "hold":
			# Deterministically press a control after refresh but before either poll.
			host.check_relay_at = Time.get_ticks_msec() + 15000
			relay.check_cache = host.check_relay_at
			print("held")
			continue
		if action == "heartbeat":
			relay.heartbeat = 0
			continue
		if action == "check":
			assert(not screen.cover.visible and relay != null and relay.protected_site)
			print("checked ",relay.run)
			continue
		screen.open()
		screen.show_page(screen.PAGES.find("Relay"))
		assert(not screen.relay_url.is_visible_in_tree())
		if action == "forget":
			screen.relay_advanced.button_pressed = true
			screen.relay_forget.pressed.emit()
			assert(screen.relay_url.is_visible_in_tree() and screen.relay_url.text == "")
			assert(relay.access.record == "")
			assert(screen.relay_url.has_focus() and screen.relay_url.is_editing())
			screen.relay_url.insert_text_at_caret("https://replacement.owner.chatgpt.site")
			assert(screen.relay_url.text == "https://replacement.owner.chatgpt.site" and not screen.relay_save.disabled)
			print("forgotten")
		elif action == "empty":
			assert(not screen.stop_sites.visible and relay == null)
			print("empty")
		else:
			assert(screen.stop_sites.visible and screen.stop_sites.text == action)
			screen.stop_sites.pressed.emit()
		screen.close()
		host.check_relay_at = 0
