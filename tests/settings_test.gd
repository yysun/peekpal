# The settings screen in the real window, by key and by mouse, in every view. `--step` says which launch this is.
extends SceneTree
var host

func _initialize() -> void:
	run.call_deferred()

func press(code: Key, unicode := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code; e.physical_keycode = code; e.unicode = unicode; e.pressed = down
		root.push_input(e, true)

func click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		root.push_input(e, true)

func fail(code: int, about = "") -> void:
	print("failed ", code, " ", about); quit(code)

func values() -> String:
	var s = host.settings
	return "%d %d %d %s %s %s" % [s.read("main"), s.read("music"), s.read("effects"), s.read("muted"), s.read("home"), s.read("city")]

func click_choice(row: Dictionary, value) -> void: row[value].pressed.emit()

# Every kind of words on its own, in every view: shown, hidden, and taken away while it shows.
func messages() -> bool:
	var screen = host.screen
	if screen.yours.echo.text != "Echo": quit(54); return false
	var legacy = preload("res://common/settings.gd").new("", "")
	legacy.chosen.messages = "cue"
	if legacy.read("messages") != "off": quit(55); return false
	var tell := func(event: String, more := {}):
		var d := {"turn":"m","session":9,"app":"claude"}; d.merge(more)
		host.receive(event, d)
	for view in host.VIEWS:
		host.select_view(view)
		await process_frame
		var words := func() -> Array:
			await process_frame
			host.view._process(0.03); host.view.act._process(0.03)
			var found := []
			if view in ["plane", "kart"]:
				for one in (host.view.planes if view == "plane" else host.view.karts):
					for l in one.get_children():
						if "text" in l and not l.is_queued_for_deletion(): found.append(l.text)
				if view == "kart":
					for h in host.view.pops.heads: found.append(h.name)
				if view == "plane":
					for p in host.view.planes:
						if p.tool_text.text != "": found.append(p.tool_text.text)
					for h in host.view.live.heads: found.append(h.name)
			elif view == "voyage":
				for h in host.view.live.heads: found.append(h.story.head)
				if host.view.below.text != "": found.append(host.view.below.text)
			else:
				found = host.view.act.words.map(func(w): return w.text) + [host.view.act.tool.text]
				if host.view.live_story.contains("Dry the old paint"): found.append("Dry the old paint")
			return found.filter(func(w): return w != "")
		var play := func():
			tell.call("turn.started")
			tell.call("user.words", {"text":"Dry the old paint"})
			tell.call("tool.started", {"kind":"edit","tool":"a","label":"wings.md"})
			if view == "kart": host.view.pops.say({"words":{"edit":1},"kind":"edit","car":host.view.star,"color":Color.WHITE})
			tell.call("tool.finished", {"kind":"edit","tool":"b","ok":true})
		var has := func(list: Array, what: String) -> bool: return list.any(func(w): return w.replace("\n", " ").contains(what))
		# Which words each view can show at all.
		var can := {"plane":["Dry","go!","wings","edit"], "voyage":["Dry","go!","wings"], "kart":["Dry","go!","edit"], "live-type":["Dry","wings","edit"]}[view] as Array
		for setup in [["on", true, true], ["echo", false, true], ["off", true, false], ["on", false, false], ["off", false, false]]:
			click_choice(screen.yours, "off"); click_choice(screen.labels, false); click_choice(screen.events, false)
			host.view.act.clear()
			var left: Array = await words.call()
			if not left.is_empty(): print(left); quit(40); return false
			click_choice(screen.yours, setup[0]); click_choice(screen.labels, setup[1]); click_choice(screen.events, setup[2])
			play.call()
			var seen: Array = await words.call()
			var want := {"Dry": setup[0] == "on", "go!": setup[0] == "on" and view == "kart", "wings": setup[1], "edit": setup[2]}
			for what in want:
				var shows: bool = seen.any(func(w): return w == "edit") if what == "edit" else has.call(seen, what)
				if shows != (want[what] and what in can): print(view, " ", setup, " ", what, " ", seen); quit(41); return false
		# Off during a turn also hides labels that a replay brings from before.
		host.view.past.receive("tool.started", {"turn":"p","app":"claude","kind":"edit","tool":"z","label":"old.md"})
		host.view.past._process(0.03)
		if host.view.past.doing != "": quit(42); return false
		host.view.past.clear()
	click_choice(screen.yours, "on"); click_choice(screen.labels, false); click_choice(screen.events, true)
	host.receive("turn.finished", {"turn":"m","app":"claude","outcome":"completed","total":{"elapsedMs":1000,"tools":{"finished":0}}})
	host.select_view("plane")
	return true

func run() -> void:
	host = load("res://main.tscn").instantiate()
	root.add_child(host)
	for i in 3: await process_frame
	var screen = host.screen
	print("start ", values())
	match host.arg("step"):
		"shortcuts":
			screen.open()
			await process_frame
			var tab = screen.tabs[screen.PAGES.find("Shortcuts")]
			if not tab.is_visible_in_tree(): return fail(90)
			click(tab.get_global_rect().get_center())
			for key in ["codex", "claude", "codex", "desktop"]:
				if key == "desktop" and OS.get_name() != "macOS": continue
				for i in 3: await process_frame
				var button = screen.shortcuts[key]
				if not button.is_visible_in_tree() or button.disabled: return fail(91, key)
				click(button.get_global_rect().get_center())
				if not button.disabled: return fail(92, key)
				while button.disabled: await process_frame
				print(key, " result ", screen.shortcut_note.text)
			screen.close()
			host.queue_free()
			await process_frame
			await create_timer(0.2).timeout
			return quit()
		"read":
			assert(not host.speech.qwen.faster_playback)
			return quit()
		"fast", "restore-fast":
			var player = host.speech.qwen
			player.available = true
			host.speech.kokoro.available = true
			player.windows = false
			screen.open()
			screen.show_page(screen.PAGES.find("Voice"))
			var buttons = screen.qwen_fast
			assert(not buttons[true].is_visible_in_tree())
			player.windows = true
			screen.sync()
			await process_frame
			assert(buttons[true].is_visible_in_tree() and not host.speech.listening())
			assert(buttons[false].get_parent().get_child(-1).text.contains("pause"))
			# Submit synchronously and close before the next frame can start a worker.
			if host.arg("step") == "fast":
				assert(buttons[false].button_pressed and not player.faster_playback)
				player.speak("Original.", "en", "ryan")
				for value in [true, false, true]:
					var pending = player.saying
					click_choice(buttons, value)
					assert(player.saying == pending and player.fast_line != value)
					player.speak("Next.", "en", "ryan")
					assert(player.fast_line == value and not host.speech.listening())
				player.close()
				click_choice(screen.speakers, "kokoro")
				assert(not buttons[true].is_visible_in_tree())
				click_choice(screen.speakers, "qwen")
				assert(buttons[true].is_visible_in_tree() and buttons[true].button_pressed)
				print("voice fast on")
			else:
				assert(buttons[true].button_pressed and player.faster_playback)
				screen.ask_reset()
				screen.ask_reset()
				player.speak("Default.", "en", "ryan")
				assert(not player.fast_line and buttons[false].button_pressed)
				player.close()
				print("voice fast reset")
			screen.close()
			return quit()
		"language":
			print("language ", host.narrator.language)
			return quit()
		"dialect":
			print("voice ", host.settings.read("speaker"), " ", host.settings.read("cosyvoice_zh"))
			return quit()
		"voice":
			screen.open()
			print("voice ", "on" if host.speech.listening() and screen.voice_playback[true].button_pressed else "off")
			return quit()
		"fixed":
			host.settings.write("messages", "off")
			host.settings.write("labels", host.client.messages == "off")
			screen.open()
			print("fixed ", host.client.words, " ", host.client.labels, " ", screen.launched.visible, " ", screen.yours.on.disabled, " ", screen.yours.on.button_pressed, " ", screen.events[true].disabled)
			host.settings.reset()
			return quit()
		"unsaved":
			screen.open()
			host.settings.set_main(70)
			host.settings.flush()
			await process_frame
			if host.settings.read("main") != 70 or not screen.saved.text.begins_with("Could not save"): return fail(30)
			print("not saved")
			return quit()
	for view in host.VIEWS:
		host.select_view(view)
		await process_frame
		if view == "plane":
			press(KEY_P)
			if not host.view.photo or host.ui.visible or screen.visible or not host.view.cities.visible or host.view.foot.is_visible_in_tree(): return fail(80)
			host.view.display_headline("A headline while framing the shot")
			var word = host.view.live.heads[-1].words.get_child(0)
			if not (word.layers & host.view.eye.cull_mask) or host.view.star.tool_text.layers & host.view.eye.cull_mask: return fail(82)
			press(KEY_ESCAPE)
			if not (host.view.star.tool_text.layers & host.view.eye.cull_mask): return fail(83)
			host.view.display_headline("")
			if host.view.photo or not host.ui.visible or not screen.visible or screen.cover.visible: return fail(81)
		press(KEY_ESCAPE)
		await process_frame
		if not screen.cover.visible: return fail(1, view)
		# Nothing reaches the view: no stunt, homing, mute, camera move or replay.
		var before := values()
		var eye = host.view.get("eye")
		for i in screen.tabs.size(): screen.show_page(i); await process_frame
		if root.gui_get_focus_owner() not in screen.tabs: return fail(2, view)
		# No Kokoro here and a headless system has no voice, so nothing offers to read.
		if screen.tabs[screen.PAGES.find("Voice")].visible: return fail(25)
		for code in [KEY_P, KEY_Q, KEY_H, KEY_M, KEY_MINUS, KEY_R, KEY_1]: press(code)
		for at in [Vector2(30, 600), Vector2(960, 640)]: click(at)
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP; wheel.pressed = true; wheel.position = Vector2(30, 600); root.push_input(wheel, true)
		var drag := InputEventMouseMotion.new()
		drag.button_mask = MOUSE_BUTTON_MASK_LEFT; drag.position = Vector2(40, 600); drag.relative = Vector2(40, 0); root.push_input(drag, true)
		var pan := InputEventPanGesture.new()
		pan.position = Vector2(30, 600); pan.delta = Vector2(0, 5); root.push_input(pan, true)
		if values() != before or host.replay.waiting or host.replay.playing: return fail(3, view)
		if eye != null and "moved" in eye and eye.moved: return fail(4, view)
		if view == "plane" and (host.view.photo or host.view.homing or host.view.queued_stunts > 0 or host.view.star.requested): return fail(5)
		# Tab goes round inside the screen, and what has the focus can be seen.
		for i in 30:
			press(KEY_TAB)
			var at := root.gui_get_focus_owner()
			if at == null or not screen.cover.is_ancestor_of(at) or not at.is_visible_in_tree(): return fail(6, at)
		var rows: int = screen.keys.get_child_count() / 2
		if rows != {"plane":14, "voyage":7, "kart":4, "live-type":4}[view]: return fail(7, rows)
		var window := Rect2(Vector2.ZERO, screen.cover.size)
		for i in screen.tabs.size():
			screen.show_page(i); await process_frame; await process_frame
			if screen.tabs.filter(func(tab): return tab.button_pressed) != [screen.tabs[i]]: return fail(24, i)
			if not window.encloses(screen.cover.get_child(0).get_child(0).get_global_rect()): return fail(8, "%d %s %s" % [i, window, screen.cover.get_child(0).get_child(0).get_global_rect()])
		# The layout check includes hidden pages. Reopen on a focusable tab
		# when the last page isn't available on this platform.
		if not screen.tabs[-1].visible: screen.show_page(0)
		press(KEY_ESCAPE)
		if screen.cover.visible: return fail(9)
		await process_frame
		click(screen.gear.get_global_rect().get_center())
		if not screen.cover.visible: return fail(10, view)
		await process_frame
		screen.close()
	# The longest bottom row, that of a replay, leaves room for the menus and the gear.
	host.select_view("plane")
	host.replay.playing = true
	host.replay.paused = true
	for i in 3: await process_frame
	var row = [host.view.controls.live, host.models, host.picker, screen.gear].map(func(c): return c.get_global_rect())
	for i in 3: if row[i].end.x > row[i + 1].position.x: return fail(26, row)
	host.replay.playing = false
	# While a replay loads or runs, Escape is its own.
	host.replay.waiting = true
	press(KEY_ESCAPE)
	if screen.cover.visible or host.replay.waiting: return fail(11)
	host.select_view("plane")
	await process_frame
	# Keys and sliders agree. The focused slider moves by arrow key.
	press(KEY_EQUAL)
	press(KEY_ESCAPE)
	screen.show_page(1)
	await process_frame
	if screen.sliders.main.value != 50: return fail(12)
	screen.sliders.music.grab_focus()
	press(KEY_LEFT); press(KEY_LEFT)
	screen.sliders.effects.grab_focus()
	press(KEY_LEFT)
	if values() != "50 80 90 false zone ": return fail(13, values())
	# At zero, Main disables the local mix. On restores it from the keyboard.
	screen.sliders.main.grab_focus()
	for i in 5: press(KEY_LEFT)
	if not host.settings.read("muted") or screen.sound_playback[true].button_pressed: return fail(14)
	if not screen.sound_playback[true].has_focus(): return fail(45)
	press(KEY_ENTER)
	if host.settings.read("main") != 10 or host.settings.read("muted"): return fail(44)
	screen.sliders.main.value = 60
	click_choice(screen.sound_playback, false)
	await process_frame
	for key in ["main", "music", "effects"]:
		var control = screen.sliders[key]
		if control.editable or control.focus_mode != Control.FOCUS_NONE or control.get_parent().modulate.a >= 1: return fail(40, key)
		click(control.get_global_rect().get_center())
	if values() != "60 80 90 true zone " or screen.sliders.voice.editable or screen.reset.disabled: return fail(41, values())
	host.settings.set_main(80)
	if not host.settings.read("muted") or host.settings.read("main") != 80: return fail(42)
	click_choice(screen.sound_playback, true)
	for key in ["main", "music", "effects"]:
		var control = screen.sliders[key]
		if not control.editable or control.focus_mode != Control.FOCUS_ALL or control.get_parent().modulate.a != 1: return fail(43, key)
	screen.sliders.main.value = 60
	if values() != "60 80 90 false zone ": return fail(15, values())
	click_choice(screen.voice_playback, false)
	if not host.speech.muted or not screen.sound_playback[true].button_pressed or not screen.sliders.main.editable: return fail(46)
	click_choice(screen.voice_playback, true)
	if host.speech.muted: return fail(47)
	# Home: the time zone, then a city found by typing.
	var city = host.view.city
	city.zone = "Tokyo Standard Time"
	screen.show_page(0)
	if not screen.search.is_visible_in_tree() or host.settings.read("home") != "zone": return fail(16)
	if not screen.zone.is_empty() and not screen.now.text.contains(screen.zone[0]): return fail(18)
	city.update(false)
	if city.label != "Tokyo" or host.view.earth.city != Vector3.ZERO: return fail(17)
	screen.search.grab_focus(); screen.search.edit()
	await process_frame
	for letter in "montre": press(OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	await process_frame
	screen.regions.Asia.pressed.emit()
	if screen.list.item_count != 0: return fail(27, "Montreal in Asia")
	screen.search.text = ""
	var total := 0
	for name in screen.REGIONS:
		screen.regions[name].pressed.emit()
		if screen.list.item_count == 0 or screen.regions.values().filter(func(b): return b.button_pressed) != [screen.regions[name]]: return fail(28, name)
		if name != "All": total += screen.list.item_count
	if total != host.settings.Cities.CITIES.size(): return fail(29, total)
	if screen.regions.values().any(func(b): return b.position.y != 0.0): return fail(31, "filters wrap")
	screen.regions["North America"].pressed.emit()
	screen.search.text = "montre"
	screen.fill_list()
	screen.search.grab_focus(); screen.search.edit()
	if screen.list.item_count != 1: return fail(19, screen.list.item_count)
	press(KEY_ENTER)
	if host.settings.read("city") != "Montreal, Canada" or not screen.now.text.contains("Montreal"): return fail(20, values())
	# Return to the default without resetting any other settings, then pick again.
	if not screen.zone.is_empty():
		screen.search.text = ""
		screen.choose_region("All")
		screen.pick(0)
		city.update(false)
		if city.label != "Tokyo" or host.settings.read("home") != "zone": return fail(25)
		screen.search.text = "montre"
		screen.fill_list()
		screen.pick(0)
	# The change reaches a flight that already began.
	city.update(true)
	if city.label != "Montreal" or not city.target.is_equal_approx(host.view.earth.spot(45.5, -73.6)): return fail(21, city.label)
	press(KEY_ESCAPE)
	host.view.awake_to = 1.0
	city.flying = false
	press(KEY_H)
	host.view._process(0.03)
	host.receive("turn.started", {"turn":"one", "app":"codex"})
	if not host.view.homing or host.view.cities.home_name != "Montreal" or not host.view.foot.text.ends_with("Flying home to Montreal"): return fail(22, host.view.foot.text)
	# With the longest country and a long music name the line may take three lines. It stays in the window and beside the replay buttons.
	host.view.sample_in = 99.0
	host.view.country = "Central African Republic"
	host.footer()
	for i in 2: await process_frame
	var foot: Rect2 = host.view.foot.get_global_rect()
	if foot.end.x > host.view.controls.title.get_global_rect().position.x or foot.end.y > root.get_visible_rect().end.y or host.view.foot.get_line_count() > 3: return fail(33, [foot, host.view.foot.get_line_count()])
	host.view.sample_in = 0.0
	# Another city during the flight changes the words too.
	host.settings.write("city", "Osaka, Japan")
	host.view._process(0.03)
	if not host.view.foot.text.ends_with("Flying home to Osaka"): return fail(32, host.view.foot.text)
	host.settings.write("city", "Montreal, Canada")
	host.view._process(0.03)
	if not await messages(): return
	# The shared language reaches the narrator at once and outlives a model change.
	screen.show_page(screen.PAGES.find("Headlines"))
	if host.narrator.language != "auto" or not screen.languages.auto.button_pressed: return fail(45)
	# Without a model the agents write, and the language has no effect.
	screen.open()
	var source = screen.headline_source
	if source.get_parent().get_child(0).text != "Headline source": return fail(51)
	await process_frame
	await process_frame
	var fields = [screen.headline_url, screen.headline_key, screen.headline_apply, source]
	for i in range(1,fields.size()):
		if fields[i-1].get_global_rect().end.y > fields[i].get_global_rect().position.y: return fail(53)
	if not screen.languages.values().all(func(b): return b.disabled) or source.text != "Agent messages": return fail(48)
	host.narrator.models.assign(["fixture"])
	host.narrator.discovered.emit()
	source.item_selected.emit(1)
	if screen.languages.values().any(func(b): return b.disabled) or source.text != "fixture" or host.models.text != "fixture": return fail(49)
	screen.show_page(screen.PAGES.find("Messages"))
	await process_frame
	await process_frame
	var messages_page = screen.pages[screen.PAGES.find("Messages")]
	if messages_page.get_child(0) != screen.languages.auto.get_parent() or not screen.languages.auto.is_visible_in_tree(): return fail(56)
	if screen.languages_text.get_global_rect().end.y > screen.yours.echo.get_global_rect().position.y: return fail(57)
	host.models.item_selected.emit(0)
	if source.text != "Agent messages" or not screen.languages.auto.disabled: return fail(52)
	screen.close()
	# The old playback shortcuts no longer change settings.
	screen.notice.text = ""
	press(KEY_V); press(KEY_M)
	if screen.notice.text != "" or host.speech.muted or host.settings.read("muted"): return fail(50)
	click_choice(screen.languages, "zh")
	host.narrator.reset()
	if host.narrator.story.language != "zh" or not screen.languages.zh.button_pressed or screen.languages.auto.button_pressed: return fail(46)
	if host.arg("step") == "reset":
		screen.open()
		screen.reset.pressed.emit()
		if host.settings.read("main") != 60: return fail(23)
		screen.reset.pressed.emit()
		if host.narrator.story.language != "auto" or not screen.languages.auto.button_pressed: return fail(47)
	print("end ", values())
	host.queue_free() # Leaving saves at once.
	await process_frame
	await create_timer(0.2).timeout
	quit()
