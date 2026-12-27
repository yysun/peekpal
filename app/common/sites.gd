# One optional, workspace-bound relay for the desktop window. Only the existing
# reader decides which sessions and events are visible.
extends Node

const Shell := preload("res://common/shell.gd")
const Cache := preload("res://common/story_cache.gd")
const Stunts := preload("res://plane/stunts.gd")
const RECENT := 32
var cursor := 0
var recent := []
var filter := preload("res://common/iphone/project_events.gd").new()
var http: HTTPRequest
var host: Node
var project := ""
var socket := ""
var endpoint := ""
var auth_header := "OAI-Sites-Authorization"
var destination := "Sites"
var token := ""
var expires := 0
var run := ""
var seq := 0
var sending := false
var sent_clear := false
var clearing := false
var stopping := false
var due := 0
var heartbeat := 0
var check_cache := 0
var note := ""
var lead := "codex"
var kinds := {}
var counts := {}
var commits := 0
var last := ""

const Access := preload("res://common/relay_access.gd")
const Address := preload("res://common/relay_address.gd")
var access: Access
var retiring := false
var phone_id := ""
var writer := ""
var protected_site := false

func origin() -> String:
	return endpoint.trim_suffix("/api/flight")

func configure(reader: Node, url: String, secret: String) -> bool:
	access = Access.new(reader)
	if not access.persist(url,secret): return false
	return use_saved(reader,secret)

func use_saved(reader: Node, secret: String) -> bool:
	project = reader.project
	token = "" if access.stopped() else secret
	var url := access.origin
	endpoint = url + "/api/flight"
	if Address.sites(url):
		if token != "": writer = access.writer(url)
	else:
		auth_header = "Authorization"
		destination = "Relay"
	if access.stopped():
		note = "Stopped"
		return true
	return setup()

# A dedicated Git memory cache, independent of the user's repository credentials.
# Only the workspace digest and socket path enter argv. Read the private pipe once.
func restore(reader: Node) -> bool:
	access = Access.new(reader)
	if access.record != "":
		if access.stopped(): return use_saved(reader,"")
		var secret := access.read_key()
		if not Access.suitable(access.origin,secret):
			# Keep the saved destination visible so it can be replaced or forgotten.
			project = reader.project
			endpoint = access.origin + "/api/flight"
			note = "Cannot read Keychain"
			return true
		return use_saved(reader,secret)
	return read_cache(reader,reader.project.sha256_text())

func read_cache(reader: Node, key: String) -> bool:
	var folder: String = reader.store_home.path_join("plane-web")
	socket = folder.path_join(key.left(16) + ".sock")
	if not cached(): return false
	if not Cache.new(reader.project,reader.store_home,reader.uid,[]).private_path(folder,true): return false
	var out := []
	var get_access := """printf 'protocol=https\\nhost=peekpal.local\\npath=%s\\n\\n' "$1" | /usr/bin/git credential-cache --socket "$2" get"""
	if Shell.run("/bin/sh",["-c",get_access,"peekpal",key,socket],out) != 0 or out.is_empty(): return false
	var site := ""
	for line in out[0].split("\n"):
		if line.begins_with("username="): site = line.trim_prefix("username=")
		if line.begins_with("password="): token = line.trim_prefix("password=")
		if line.begins_with("password_expiry_utc="): expires = line.trim_prefix("password_expiry_utc=").to_int()
	if token.is_empty() or "\r" in token or expires <= Time.get_unix_time_from_system(): return false
	project = reader.project
	if RegEx.create_from_string(r"^[a-z0-9-]+\.[a-z0-9-]+\.chatgpt\.site$").search(site):
		endpoint = "https://" + site + "/api/flight"
	else:
		# Self-hosted keys are distinct from Sites service access. Plain HTTP is local only.
		if not RegEx.create_from_string(r"^(https://[a-zA-Z0-9.-]+|http://127\.0\.0\.1)(:[0-9]{1,5})?$").search(site): return false
		if token.length() != 64 or not token.is_valid_hex_number(): return false
		endpoint = site + "/api/flight"
		auth_header = "Authorization"
		destination = "Relay"
	return setup()

func setup() -> bool:
	http = HTTPRequest.new()
	run = Crypto.new().generate_random_bytes(16).hex_encode()
	http.max_redirects = 0
	http.timeout = 4.0
	http.body_size_limit = 1024
	http.request_completed.connect(completed)
	add_child(http)
	return true

func cached() -> bool:
	if access != null and access.record != "": return access.current()
	if socket == "": return false
	var folder := socket.get_base_dir()
	return DirAccess.dir_exists_absolute(folder) and socket.get_file() in DirAccess.get_files_at(folder)

func attach(window: Node) -> void:
	host = window
	if host.iphone != null: host.iphone.share.relay_info = phone_access
	reset()
	if token.is_empty(): return
	due = 0
	clearing = host.client.project != project
	status("paused" if clearing else "connecting")

func status(text: String) -> void:
	note = destination + " " + text if text != "" else ""
	if is_instance_valid(host):
		host.footer()
		if host.screen.cover.visible: host.screen.sync()

func reset() -> void:
	filter.turns.clear()
	recent.clear()
	lead = "codex"
	kinds = {"codex":"tool","claude":"tool"}
	commits = 0
	counts = {}
	for app in kinds:
		counts[app] = {"tools":0,"failed":0,"events":{
			"starts":0,"ends":0,"asks":0,"clears":0,"launches":0,"replies":0,"followups":0,"edits":0}}
	last = ""

func receive(event: String, data: Dictionary) -> void:
	if token.is_empty() or stopping or host.client.project != project or not host.client.up: return
	var d: Dictionary = filter.project(event,data,true,false,false)
	if d.is_empty(): return
	if event == "git.changed":
		commits += d.commits
		return
	# Use the same projected events as the phone. Pass only enumerated cues
	# and temporary handles to the browser, never the original event dictionary.
	var pilot: Dictionary = filter.turns.get(data.turn,{})
	if not pilot.has("successes"): pilot.successes = 0
	var action := Stunts.reaction(event,d,pilot)
	var kind: String = d.get("kind",d.get("outcome",""))
	if event == "model.replied" and d.tokens.thinking > 0: kind = "thought"
	cursor += 1
	recent.append([int(d.turn), d.app, event, kind, action])
	if recent.size() > RECENT: recent.pop_front()
	# State alone loses both edges when a short turn fits in one reader scan.
	var events: Dictionary = counts[d.app].events
	match event:
		"turn.started":
			kinds[d.app] = "tool"
			if not data.has("total"): events.starts += 1
		"turn.finished": events.ends += 1
		"question.asked": events.asks += 1
		"question.cleared": events.clears += 1
		"user.followup": events.followups += 1
		"model.replied": events.replies += 1
		"tool.started", "tool.finished":
			kinds[d.app] = d.kind
			if event == "tool.started": events.launches += 1
			else:
				counts[d.app].tools += 1
				if not d.ok: counts[d.app].failed += 1
				elif d.kind == "edit": events.edits += 1
		_: return
	lead = d.app

func crew() -> Array:
	var act = host.view.act
	var roster := []
	for id in act.turns.merged(act.questions):
		if roster.size() == 8: break
		var asking: bool = act.questions.has(id)
		if not asking and act.clock - act.turns[id].touched >= 900.0: continue
		var app: String = act.questions[id].app if asking else act.turns[id].app
		if not counts.has(app): continue
		# A surviving turn can outlive a reader invalidation.
		if not filter.turns.has(id): filter.project("turn.started",{"app":app,"turn":id})
		roster.append([int(filter.turns[id].handle),app,asking])
	return roster

func snapshot() -> Dictionary:
	for app in counts:
		counts[app].active = 0
		counts[app].questions = 0
	var ready: bool = host.client.up and host.client.uid != ""
	if ready:
		for turn in host.view.act.live_turns():
			if counts.has(turn.app): counts[turn.app].active += 1
		for question in host.view.act.questions.values():
			if counts.has(question.app): counts[question.app].questions += 1
	var sample := {"ready":ready,"lead":lead,"kind":kinds[lead],"commits":commits,
		"codex":counts.codex,"claude":counts.claude,
		"flight":{"cursor":cursor,"crew":crew() if ready else [],"recent":recent if ready else []}}
	# The Mac keeps the phone's display snapshot even without a paired device.
	# It already excludes typed messages, replays, evidence and topic details.
	if ready and host.client.project == project and host.iphone != null:
		var phone = host.iphone.share
		if phone.state == "watching" and not phone.snapshot.is_empty():
			sample.story = phone.snapshot.duplicate()
			# Only a visible plane can speak. Never forward the reader's turn ID.
			if filter.turns.has(phone.told_by):
				var handle := int(filter.turns[phone.told_by].handle)
				for row in sample.flight.crew:
					if row[0] == handle and sample.story.get("app",row[1]) == row[1]: sample.story.turn = handle
	return sample

# The pairing verifier scopes the read key. Neither the publisher nor the
# native pairing key crosses the network as a viewer credential.
func phone_access() -> Dictionary:
	if stopping or token == "" or not is_instance_valid(host) or host.client.project != project or host.iphone == null: return {}
	var share = host.iphone.share
	var url := origin()
	if not share.enabled or share.verifier == "" or share.stale or Address.origin(url) == "": return {}
	if destination == "Sites":
		if protected_site and writer != "": return {"url":url,"sites":token}
		return {"url":url}
	var scope := JSON.stringify(["peekpal-phone-v1",project,url,share.verifier])
	var key := Crypto.new().hmac_digest(HashingContext.HASH_SHA256,token.to_utf8_buffer(),scope.to_utf8_buffer())
	return {"url":url,"read":key.hex_encode()}

func retire() -> void:
	retiring = true
	stopping = true
	due = 0
	if token == "": queue_free()

func stop(forget := false) -> void:
	if stopping: return
	if access != null and access.record != "":
		# The helper may have saved a new revision since the last desktop poll.
		# Apply this workspace's choice before adopting any new publisher.
		if not access.current() and host.client.project == project:
			var latest := Access.new(host.client)
			if latest.path == access.path and latest.current(): access = latest
		if forget:
			if not access.forget(): host.screen.say("Check Keychain and the saved relay.")
		elif not access.set_stopped(true):
			host.screen.say("Could not save Stop. Check permissions before reopening.")
	if token.is_empty():
		status("stopped" if access != null and access.stopped() else "")
		return
	if socket != "" and cached() and Shell.run("/usr/bin/git",["credential-cache","--socket",socket,"exit"]) != 0:
		host.screen.say("Stopped here. Could not clear access for other windows.")
	stopping = true
	due = 0
	status("stopping")

# Coalesce each scan, retry the latest state, and never replay a queue after reconnect.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if sending or now < due or token.is_empty() or not is_instance_valid(host): return
	if not stopping and ((expires > 0 and Time.get_unix_time_from_system() >= expires) or (now >= check_cache and not cached())):
		token = ""
		status("access ended")
		return
	if now >= check_cache: check_cache = now + 5000
	var clear: bool = stopping or host.client.project != project
	if clear and not (stopping or clearing):
		due = now + 5000
		return
	var sample = null if clear else snapshot()
	var body := JSON.stringify(sample)
	due = now + 250
	var read_key: String = "" if clear or destination != "Relay" else phone_access().get("read","")
	var grant := read_key.sha256_text() if read_key != "" else ""
	if body == last and grant == phone_id and now < heartbeat and not clear: return
	phone_id = grant
	last = body
	heartbeat = now + 5000
	seq += 1
	var headers := ["Content-Type: application/json",auth_header + ": Bearer " + token]
	if writer != "": headers.append("X-PeekPal-Publisher: " + writer)
	if grant != "": headers.append("X-PeekPal-Phone: " + grant)
	var packet := JSON.stringify({"run":run,"seq":seq,"snapshot":sample})
	sent_clear = clear
	sending = true
	if http.request(endpoint,headers,HTTPClient.METHOD_POST,packet) != OK:
		completed(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray())

func completed(result: int, code: int, _headers, body: PackedByteArray) -> void:
	sending = false
	if sent_clear and retiring:
		queue_free()
		return
	if sent_clear:
		clearing = false
		if stopping:
			token = ""
			writer = ""
			protected_site = false
			stopping = false
			status("stopped" if access != null and access.stopped() else "")
		return
	if stopping or clearing: return
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.get_string_from_utf8().strip_edges() == "null":
		protected_site = false
		for header in _headers:
			var field: String = header.to_lower().strip_edges()
			if writer != "" and field == "x-peekpal-write-guard: 1": protected_site = true
		if note != destination + " live": status("live")
	elif result == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED or code in [401,403] or (code >= 300 and code < 400):
		token = ""
		status("sign-in needed")
	# The previous Worker can still serve requests briefly after a deployment.
	elif code == 400 and seq <= 3:
		last = ""
		due = Time.get_ticks_msec() + 10000
		status("reconnecting")
	elif code in [400,404,405,413]:
		token = ""
		status("rejected update")
	else:
		last = ""
		due = Time.get_ticks_msec() + (5000 if code == 409 else 2000)
		status("reconnecting")
