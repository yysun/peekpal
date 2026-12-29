# The direct Mac socket always wins. Remote reads never participate in pairing.
extends Node
const Address := preload("res://common/relay_address.gd")
const Voice := preload("res://common/iphone/relay_voice.gd")
var decoder: Voice
var legacy := false
var phone
var origin := ""
var read_key := ""
var due := 0
var http: HTTPRequest
var active := false
var quiet := false
var run := ""
var sequence := -1
var roster := []
var headline := {}
var message := ""

var vault: Callable

func attach(viewer: Node) -> void:
	phone = viewer
	if OS.get_name() == "iOS" and Engine.has_meta("peekpal_sites_keychain"):
		vault = Engine.get_meta("peekpal_sites_keychain")
	# Compatibility for an earlier Mac that can send only a browser URL.
	phone.panel.open_relay.pressed.connect(func():
		if available() and Address.sites(origin) and read_key == "": OS.shell_open(origin))

func forget_key() -> bool:
	if vault.is_valid(): return vault.call("clear","","") == "ok"
	return OS.get_name() != "iOS" or not Address.sites(origin)

func available() -> bool:
	return origin != "" and phone.token != "" and phone.state == "" and not phone.offline and not phone.suspended

func restore() -> void:
	if phone.cache == "" or phone.token == "": return
	var file := FileAccess.open(phone.cache + ".relay",FileAccess.READ)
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
	if save and not stored.has("keychain") and not forget_key(): return false
	stop()
	origin = url
	read_key = key
	if not save or phone.cache == "" or not FileAccess.file_exists(phone.cache): return true
	var path: String = phone.cache + ".relay"
	if url == "": return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path) == OK
	var file := FileAccess.open(path + ".new",FileAccess.WRITE)
	if not file: return false
	var written := file.store_string(JSON.stringify({"pair":phone.token.sha256_text(),"relay":stored}))
	file.close()
	return written and DirAccess.rename_absolute(path + ".new",path) == OK

func authorization() -> String:
	return ("OAI-Sites-Authorization: Bearer " if Address.sites(origin) else "Authorization: PeekPalRead ") + read_key

func voice_changed() -> void:
	if http:
		http.cancel_request()
		http.queue_free()
		http = null
	decoder = null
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

func clear() -> void:
	decoder = null
	if active:
		phone.clear_activity()
		phone.status_bar.live.hide()
	active = false
	quiet = false
	run = ""
	sequence = -1
	roster = []
	headline = {}

func stop() -> void:
	if is_instance_valid(http):
		http.cancel_request()
		http.queue_free()
	http = null
	clear()
	legacy = false
	message = ""
	due = 0
	phone.panel.open_relay.hide()

func tick(now: int) -> void:
	if not available(): return
	if due == 0: due = now + 4000
	if now < due: return
	if Address.sites(origin) and read_key == "":
		phone.panel.open_relay.show()
		message = "Wi-Fi unavailable · Settings → Open relay"
		return
	if http != null: return
	# Godot looks up one address at a time. Off Wi-Fi the Mac's name takes seconds to fail,
	# and a relay request queued behind it times out. Take turns until the relay has answered.
	if not active and phone.query >= 0: return
	http = HTTPRequest.new()
	http.max_redirects = 0
	http.timeout = 4.0
	var request_voice: bool = not legacy and phone.voice.level > 0
	if request_voice and not decoder: decoder = Voice.new(play)
	http.body_size_limit = Voice.LIMIT if request_voice else 65536
	add_child(http)
	http.request_completed.connect(complete.bind(http))
	var headers := [authorization()]
	if request_voice: headers.append("X-PeekPal-Voice: " + decoder.cursor())
	var path := "/api/flight?events=5" if request_voice else "/api/flight?events=4"
	if http.request(origin + path,headers) != OK:
		complete(-1,0,[],PackedByteArray(),http)

func complete(result: int, code: int, _headers, body: PackedByteArray, source: HTTPRequest) -> void:
	if source != http: return
	http.queue_free()
	http = null
	if not available(): return
	due = Time.get_ticks_msec() + 2000
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var reply := JSON.new()
		if reply.parse(body.get_string_from_utf8()) == OK:
			if reply.data == null:
				clear()
				message = "Relay · Mac offline"
				return
			var wants: bool = not legacy and phone.voice.level > 0
			var sample = reply.data.get("snapshot") if reply.data is Dictionary else null
			if wants and sample is Dictionary and sample.get("ready") == true and not sample.has("flight"):
				# Old workers strip the roster from query versions they do not know.
				legacy = true
				clear()
				due = 1
				return
			var previous := sequence
			var previous_run := run
			if apply_snapshot(reply.data):
				if wants and active:
					if not decoder: decoder = Voice.new(play)
					if sample == null: sample = {"voice":{"state":"ready"}}
					if sample.has("voice"): due = Time.get_ticks_msec() + Voice.POLL_MS
					if previous_run != run or sequence > previous or (decoder.initial and reply.data.seq == sequence): decoder.accept(sample)
				return
	clear()
	message = failure(result,code) + " · Looking for Mac"
	if code in [401,403]: due += 5000

# Say what to check. The private Sites gateway can redirect to its sign-in page instead of answering 401.
static func failure(result: int, code: int) -> String:
	if result == HTTPRequest.RESULT_CANT_RESOLVE: return "No internet"
	if result == HTTPRequest.RESULT_TIMEOUT: return "Relay timed out"
	if result == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED or code in [401,403] or (code >= 300 and code < 400): return "Relay refused access"
	if result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED or (result == HTTPRequest.RESULT_SUCCESS and code == 200): return "Relay sent a bad reply"
	if result == HTTPRequest.RESULT_SUCCESS: return "Relay error %d" % code
	return "Cannot reach relay"

# Only render the bounded, anonymized roster and the visible story. Never run
# arbitrary Mac protocol commands or open URLs supplied by the remote server.
func apply_snapshot(packet) -> bool:
	if not packet is Dictionary or not packet.get("run") is String or packet.run.length() != 32: return false
	if not packet.get("seq") is float or packet.seq != floor(packet.seq) or packet.seq < 0 or packet.seq > 1e12: return false
	var sample = packet.get("snapshot")
	if packet.has("snapshot") and sample == null:
		if run == packet.run and packet.seq < sequence: return true
		if not quiet or run != packet.run: clear()
		run = packet.run
		sequence = int(packet.seq)
		active = true
		quiet = true
		phone.idle_music.quiet_relay(Time.get_ticks_msec())
		message = "Relay · Waiting for updates"
		return true
	if not sample is Dictionary or not sample.get("ready") is bool: return false
	if not sample.ready:
		clear()
		message = "Relay · Mac paused"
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
	run = packet.run
	sequence = int(packet.seq)
	if not active: print("PeekPal remote connected via ", "Sites" if Address.sites(origin) else "Node")
	active = true
	quiet = false
	phone.idle_music.relay(sample, Time.get_ticks_msec())
	message = "Relay · Watching Mac"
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
	if headline != story:
		headline = story
		view.speaker = str(int(story.turn)) if story.has("turn") else ""
		view.display_headline(story.get("text",""),story.get("points",[]))
		if not fresh and story.get("text","") != "": phone.nudge("message")
	return true
