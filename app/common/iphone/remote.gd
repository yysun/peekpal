# The direct desktop socket always wins. Remote reads never participate in pairing.
extends Node
const Address := preload("res://common/relay_address.gd")
const Listener := preload("res://common/iphone/relay_listener.gd")
var stream: Listener
var watch := preload("res://common/iphone/watch.gd").new()
var phone
var origin := ""
var read_key := ""
var due := 0
var initial_wait := true
var active := false
var quiet := false
var run := ""
var publisher := ""
var sequence := -1
var roster := []
var headline := {}
var message := ""

var vault: Callable
var saved_site := "" # Keep the account scope even when Keychain is temporarily locked.

func attach(viewer: Node) -> void:
	phone = viewer
	if OS.get_name() == "iOS" and Engine.has_meta("peekpal_sites_keychain"):
		vault = Engine.get_meta("peekpal_sites_keychain")
	# Compatibility for an earlier Mac that can send only a browser URL.
	phone.panel.open_relay.pressed.connect(func():
		if available() and Address.sites(origin) and read_key == "": OS.shell_open(origin))

func forget_key() -> bool:
	var site := saved_site if saved_site != "" else origin
	if not Address.sites(site): return true
	if vault.is_valid(): return vault.call("clear",(phone.token + "\n" + site).sha256_text(),"") == "ok"
	return OS.get_name() != "iOS"

func available() -> bool:
	return origin != "" and phone.token != "" and phone.state == "" and not phone.offline and not phone.suspended

func restore() -> void:
	saved_site = ""
	if phone.pair_path() == "" or phone.token == "": return
	var file := FileAccess.open(phone.pair_path() + ".relay",FileAccess.READ)
	if not file or file.get_length() > 1024: return
	var saved = JSON.parse_string(file.get_as_text())
	if saved is Dictionary and saved.get("pair") == phone.token.sha256_text():
		configure(saved.get("relay"),false)

func configure(info, save := true) -> bool:
	if not info is Dictionary or phone.token == "": return false
	var url: String = info.get("url","") if info.get("url","") is String else ""
	var key := ""
	var stored := {}
	if not info.is_empty():
		if url == "" or Address.origin(url) != url: return false
		stored.url = url
		if Address.sites(url):
			var scope: String = (phone.token + "\n" + url).sha256_text()
			if info.size() == 2:
				if not vault.is_valid(): return false
				if save and info.get("sites") is String:
					key = info.sites
				elif not save and info.get("keychain") == true:
					saved_site = url
					key = vault.call("get",scope,"")
				else: return false
				if key.length() < 16 or key.length() > 2048 or key.contains("\n") or not RegEx.create_from_string("^[!-~]+$").search(key): return false
				if save:
					if vault.call("set",scope,key) != "ok" or vault.call("get",scope,"") != key: return false
					stored.keychain = true
			elif info.size() != 1: return false
		else:
			if info.size() != 2 or not info.get("read") is String: return false
			key = info.read
			if key.length() != 64 or RegEx.create_from_string("^[a-f0-9]{64}$").search(key) == null: return false
			stored.read = key
	if save and (url != saved_site or not stored.has("keychain")) and not forget_key(): return false
	stop()
	origin = url
	saved_site = url if Address.sites(url) else ""
	read_key = key
	if not save or phone.pair_path() == "" or not FileAccess.file_exists(phone.pair_path()): return true
	var path: String = phone.pair_path() + ".relay"
	if url == "": return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	var file := FileAccess.open(path + ".new",FileAccess.WRITE)
	if not file: return false
	var written := file.store_string(JSON.stringify({"pair":phone.token.sha256_text(),"relay":stored}))
	file.close()
	return written and DirAccess.rename_absolute(path + ".new",path) == OK

func authorization() -> String:
	return ("OAI-Sites-Authorization: Bearer " if Address.sites(origin) else "Authorization: PeekPalRead ") + read_key

# Only an explicit sky tap asks for Git data. The normal stream never carries it.
func changes() -> void:
	if not active or not available() or not run.is_valid_hex_number(false): return
	var gift: Dictionary = phone.view.live.gift
	var id := run + "." + Crypto.new().generate_random_bytes(16).hex_encode()
	var headers := PackedStringArray([authorization(), "X-PeekPal-Changes: " + id])
	var http := HTTPRequest.new()
	http.max_redirects = 0
	http.body_size_limit = 1024
	http.timeout = 3
	add_child(http)
	var until := Time.get_ticks_msec() + 11000
	while active and available() and is_same(gift, phone.view.live.gift) and Time.get_ticks_msec() < until:
		if http.request(origin + "/api/flight", headers) != OK: break
		var result: Array = await http.request_completed
		if not active or not is_same(gift, phone.view.live.gift): break
		if result[1] == 200:
			if phone.tell_changes(JSON.parse_string(result[3].get_string_from_utf8())):
				http.queue_free()
				return
			break
		if result[1] != 202: break
		await get_tree().create_timer(0.7).timeout
	http.queue_free()
	if is_same(gift, phone.view.live.gift): phone.view.live.fill("Git unavailable")

func close_stream() -> void:
	if stream:
		if stream.dual:
			phone.lines = phone.Speech.new()
			phone.voice.silence()
		stream.close()
	stream = null

func voice_changed() -> void:
	close_stream()
	if not active: return
	phone.voice.silence()
	due = 1

func play(kind: String, bytes: PackedByteArray) -> bool:
	match kind:
		"voice.start 24000": phone.voice.begin(24000)
		"voice.stop": phone.voice.silence()
		"voice.end": phone.voice.complete = true
		"pcm":
			if phone.voice.opened: phone.voice.sound.append_array(bytes)
	return true

func clear(quiet_update := false) -> void:
	if quiet_update: watch.waiting()
	else:
		if not stream or not stream.dual: watch.end()
		watch.reset()
	if active:
		phone.clear_activity(quiet_update, stream != null and stream.dual)
		phone.status_bar.live.hide()
	active = false
	quiet = false
	run = ""
	publisher = ""
	sequence = -1
	roster = []
	headline = {}

func stop() -> void:
	close_stream()
	clear()
	message = ""
	due = 0
	initial_wait = true
	phone.panel.open_relay.hide()

func tick(now: int) -> void:
	if not available(): return
	if due == 0: due = now + 4000
	if initial_wait and phone.skip_direct(): due = now
	if now < due: return
	# Let the first LAN attempts finish, including a stale last address.
	# Bound the delay so repeated stale advertisements cannot starve Relay.
	if not stream and not active and now < due + 11000 and phone.local_pending(now): return
	if Address.sites(origin) and read_key == "":
		phone.panel.open_relay.show()
		message = "Wi-Fi unavailable · Settings → Open relay"
		return
	if not stream:
		if not active and phone.query >= 0: return
		initial_wait = false
		stream = Listener.new(origin, authorization(), run, sequence, phone.voice.level > 0, play, Callable())
		stream.foreground = apply_snapshot
		stream.shared_sound = phone.shared_sound
	if stream.step(now): return
	message = "Reconnecting to relay" if stream.retry else "Relay refused access"
	due = now + (2000 if stream.retry else 7000)
	close_stream()
	clear()

func publisher_id(id: String) -> String:
	if not Address.sites(origin): return phone.hosts.active
	var match_id := ""
	for saved_id in phone.hosts.saved:
		var key: String = phone.hosts.saved[saved_id].key
		if preload("res://common/iphone/link.gd").site_feed(origin,key.sha256_text(),id.left(20)) == id:
			if match_id != "": return "" # Ambiguous. Never guess from the picker.
			match_id = saved_id
	return match_id

func set_feed(id: String) -> void:
	if run == id: return
	run = id
	publisher = publisher_id(id)

func source_label(id: String) -> String:
	return phone.hosts.identity(id) if id in phone.hosts.saved else "Source unknown"

func connection_text() -> String:
	if stream and stream.both_live():
		var other = stream.feeds[1 - stream.focus]
		return "Relay · " + source_label(publisher) + "\nRelay · " + source_label(publisher_id(other.run))
	if publisher not in phone.hosts.saved: return "Relay · Source unknown"
	return ("Relay · Last from " if quiet else "Relay · From ") + phone.hosts.identity(publisher)

# Render only the bounded, anonymized roster and the visible story.
func apply_snapshot(packet) -> bool:
	if not packet is Dictionary or not packet.get("run") is String or packet.run.length() != 32: return false
	if not packet.get("seq") is float or packet.seq != floor(packet.seq) or packet.seq < 0 or packet.seq > 1e12: return false
	var sample = packet.get("snapshot")
	if packet.has("snapshot") and sample == null:
		if run == packet.run and packet.seq < sequence: return true
		# Idle Sites frames can restore a generated title after a fresh launch.
		# A newer quiet sequence may already belong to a cleared or replaced message.
		var same: bool = run == packet.run and sequence == int(packet.seq)
		if not quiet or not same: clear(same)
		if packet.has("headline"): phone.last_summary = packet.headline
		set_feed(packet.run)
		sequence = int(packet.seq)
		active = true
		quiet = true
		phone.idle_music.quiet_relay(Time.get_ticks_msec())
		message = Listener.CONNECTED
		return true
	if not sample is Dictionary or not sample.get("ready") is bool: return false
	if not sample.ready:
		clear()
		message = "Relay · Sharing paused"
		return true
	var flight = sample.get("flight")
	if not flight is Dictionary or not flight.get("crew") is Array or flight.crew.size() > 8: return false
	var seen := {}
	for row in flight.crew:
		if not row is Array or row.size() != 3 or not row[0] is float or row[0] < 1 or row[0] > 1e9 or row[0] != floor(row[0]): return false
		if seen.has(row[0]) or row[1] not in ["codex","claude"] or not row[2] is bool: return false
		seen[row[0]] = true
	var story = sample.get("story",{})
	if not story is Dictionary: return false
	if not story.is_empty():
		if not story.get("text") is String or story.text.length() > 8192 or not story.get("points") is Array or story.points.size() > 4: return false
		for point in story.points:
			if not point is Dictionary or not point.get("name") is String or point.name.length() > 512: return false
		if story.has("turn") and not seen.has(story.turn): return false
	if run == packet.run and packet.seq <= sequence: return true
	var fresh: bool = not active or run != packet.run # Already there, so not news.
	if run != packet.run: clear()
	set_feed(packet.run)
	sequence = int(packet.seq)
	if not active: print("PeekPal remote connected via ", "Sites" if Address.sites(origin) else "Node")
	active = true
	quiet = false
	watch.relay(sample)
	phone.idle_music.relay(sample, Time.get_ticks_msec())
	message = connection_text()
	phone.status_bar.live.show()
	var view = phone.view
	if roster != flight.crew:
		var asked := roster.filter(func(row): return row[2]).map(func(row): return row[0])
		if not fresh and flight.crew.any(func(row): return row[2] and row[0] not in asked): phone.nudge("question")
		view.act.clear()
		roster = flight.crew
		for row in roster:
			var turn := {"app":row[1],"turn":str(int(row[0]))}
			view.act.receive("turn.started",turn)
			if row[2]: view.act.receive("question.asked",turn)
	# A stable roster can remain active for hours. A fresh snapshot confirms
	# these turns without replaying the original takeoff and its sound.
	for row in roster:
		var id := str(int(row[0]))
		if view.act.turns.has(id): view.act.turns[id].touched = view.act.clock
	if headline != story or (story.is_empty() and phone.last_summary != ""):
		headline = story
		view.speaker = str(int(story.turn)) if story.has("turn") else ""
		phone.show_story(story,source_label(publisher) if stream and stream.dual else "")
		if not fresh and story.get("text","") != "": phone.nudge("message")
	return true
