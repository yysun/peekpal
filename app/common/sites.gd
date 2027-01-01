# One optional relay for whatever the desktop window shows. Only the existing
# reader decides which sessions and events are visible.
extends Node

const Shell := preload("res://common/shell.gd")
const Cache := preload("res://common/story_cache.gd")
const Stunts := preload("res://plane/stunts.gd")
const RECENT := 32
const VOICE_RETRY_MS := 30000
var voice := preload("res://common/sites_voice.gd").new()
var cursor := 0
var recent := []
var filter := preload("res://common/iphone/project_events.gd").new()
var http: HTTPRequest
var host: Node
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
var sent_voice := false
var sent_offer := 0
var voice_retry_at := 0
var stopping := false
var due := 0
var posted_at := 0
var check_cache := 0
var note := ""
var lead := "codex"
var kinds := {}
var counts := {}
var commits := 0
var project_id := ""
var feed_verifier := ""
var sent_project := ""
var requests: WebSocketPeer
var listen := false
var retry := 0
var deadline := 0
var connecting := false
var changes_id := ""
var answer := {}
var changes_due := 0
var last := ""

const Access := preload("res://common/relay_access.gd")
const Address := preload("res://common/relay_address.gd")
var access: Access
var retiring := false
var tries := 0
var phone_id := ""
var writer := ""
var protected_site := false
var answered := false # The Site accepted a post, so its publishing guard is known.
var supports_kind := false
var supports_original := false
var supports_activity := false
var supports_status := false # Whether the relay knows the words and the loop of 28 December 2026. Status 1, never released, lacks the loop.
var finished := {}

func origin() -> String:
	return endpoint.trim_suffix("/api/flight")

func configure(reader: Node, url: String, secret: String) -> bool:
	access = Access.new(reader)
	if not access.persist(url,secret): return false
	return use_saved(reader,secret)

func use_saved(reader: Node, secret: String) -> bool:
	token = "" if access.stopped() else secret
	var url := access.origin
	endpoint = url + "/api/flight"
	if Address.sites(url):
		if token != "":
			writer = access.writer(url)
			if OS.get_name() == "Windows" and writer == "":
				token = ""
				note = "Cannot read Site publishing key"
				return true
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
			endpoint = access.origin + "/api/flight"
			note = "Cannot read saved Relay access"
			return true
		return use_saved(reader,secret)
	return OS.get_name() == "macOS" and read_cache(reader,reader.project.sha256_text())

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
	voice.reset()
	voice = preload("res://common/sites_voice.gd").new()
	host = window
	if host.iphone != null: host.iphone.share.relay_info = phone_access
	reset()
	voice.bind(window)
	if token.is_empty(): return
	due = 0
	status("connecting")

func status(text: String) -> void:
	show_note(destination + " " + text if text != "" else "")

func show_note(text: String) -> void:
	note = text
	if is_instance_valid(host):
		host.footer()
		if host.screen.cover.visible: host.screen.sync()

func paired_viewer() -> String:
	if destination != "Sites" or writer == "" or not is_instance_valid(host) or host.iphone == null: return ""
	var share = host.iphone.share
	return share.verifier if share.enabled and not share.stale else ""

func new_feed(verifier: String) -> void:
	close_requests()
	feed_verifier = verifier
	project_id = Crypto.new().generate_random_bytes(16).hex_encode()
	if verifier != "":
		project_id = preload("res://common/iphone/link.gd").site_feed(origin(), verifier, project_id.left(20))
	changes_id = ""
	answer = {}
	last = ""

func reset() -> void:
	new_feed(paired_viewer())
	voice.reset()
	finished = {}
	filter.turns.clear()
	recent.clear()
	lead = "codex"
	kinds = {"codex":"tool","claude":"tool"}
	commits = 0
	counts = {}
	for app in kinds:
		counts[app] = {"tools":0,"failed":0,"events":{
			"starts":0,"ends":0,"asks":0,"clears":0,"launches":0,"replies":0,"followups":0,"edits":0}}

func receive(event: String, data: Dictionary) -> void:
	if token.is_empty() or stopping or not host.client.up: return
	var d: Dictionary = filter.project(event,data,true,false,false)
	if d.is_empty(): return
	if event == "git.changed":
		commits += d.commits
		return
	# Use the same projected events as the phone. Pass only enumerated cues
	# and temporary handles to the browser, never the original event dictionary.
	var pilot: Dictionary = filter.turns.get(data.turn,{})
	if not pilot.has("successes"): pilot.successes = 0
	var action := Stunts.reaction(event,d,pilot,host.view.act.questions.has(data.turn))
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
		"turn.finished":
			events.ends += 1
			finished = {"app":d.app,"turn":int(d.turn),"doing":d.outcome,
				"elapsed":int(d.total.elapsedMs / 1000.0),"tools":d.total.tools.finished}
			if d.get("reason") == "limit": finished.doing = "limited"
			if d.total.has("tokens"): finished.usage = host.view.act.usage(d.total)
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

# An older relay rejects a word it does not know. These are what it was sent before.
const OLDER := {"waiting for you":"using a tool", "limited":"stopped"}

# Follow the same held turn as the desktop, independently of the last narrator.
# Only the temporary flight number, fixed vocabulary and meter values leave here.
func activity(roster: Array) -> Dictionary:
	var act = host.view.act
	for id in act.turns:
		var t: Dictionary = act.turns[id]
		if not is_same(t,act.held) or act.clock - t.touched >= 900.0: continue
		if not filter.turns.has(id) or not roster.any(func(row): return row[0] == int(filter.turns[id].handle)): return {}
		var line := {"app":t.app,"turn":int(filter.turns[id].handle),"doing":act.held_doing,
			"elapsed":int(maxf(0,act.clock - t.since))}
		if t.total.has("tokens"): line.usage = act.usage(t.total)
		return line
	if act.live_turns().is_empty() and act.rest != "" and act.clock < act.rest_until:
		return finished
	return {}

func snapshot(now := Time.get_ticks_msec()) -> Dictionary:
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
	# Such a relay does not know the loop at the end of a turn either.
	if not supports_status:
		sample.flight.recent = sample.flight.recent.map(func(row): return row.slice(0,4) + [""] if row[2] == "turn.finished" and row[4] == "loop" else row)
	if supports_activity and ready and not host.replay.playing:
		var line := activity(sample.flight.crew)
		if not line.is_empty():
			sample.activity = line
			if not supports_status and OLDER.has(line.doing):
				sample.activity = line.duplicate()
				sample.activity.doing = OLDER[line.doing]
	# The Mac keeps the phone's display snapshot even without a paired device.
	# Only the currently displayed preview or acknowledgment is shared.
	if ready and host.iphone != null:
		var phone = host.iphone.share
		if phone.state == "watching" and not phone.snapshot.is_empty():
			sample.story = phone.snapshot.duplicate()
			if not supports_kind: sample.story.erase("kind")
			if not supports_original: sample.story.erase("original")
			# Only a visible plane can speak. Never forward the reader's turn ID.
			if filter.turns.has(phone.told_by):
				var handle := int(filter.turns[phone.told_by].handle)
				for row in sample.flight.crew:
					if row[0] == handle and sample.story.get("app",row[1]) == row[1]: sample.story.turn = handle
	if ready and voice.host != null and now >= voice_retry_at:
		sample.voice = voice.sample(sample.get("story",{}))
		# An expiring lease alone is not a new event.
		if sample.voice.state == "listening" and not sample.voice.has("line"):
			sample.voice.state = "ready"
	return sample

# The pairing verifier scopes the read key. Neither the publisher nor the
# native pairing key crosses the network as a viewer credential.
# Null means not known yet. An address without its key makes the phone delete the key it saved.
func phone_access() -> Variant:
	if stopping or token == "" or not is_instance_valid(host) or host.iphone == null: return {}
	var share = host.iphone.share
	var url := origin()
	if not share.enabled or share.verifier == "" or share.stale or Address.origin(url) == "": return {}
	if destination == "Sites":
		if writer != "" and not answered: return null
		if protected_site and writer != "": return {"url":url,"sites":token}
		return {"url":url}
	var scope := JSON.stringify(["peekpal-phone-v2",url,share.verifier])
	var key := Crypto.new().hmac_digest(HashingContext.HASH_SHA256,token.to_utf8_buffer(),scope.to_utf8_buffer())
	return {"url":url,"read":key.hex_encode()}

func retire() -> void:
	close_requests()
	retiring = true
	stopping = true
	due = 0
	if token == "": queue_free()

func stop(forget := false) -> void:
	close_requests()
	if stopping: return
	if access != null and access.record != "":
		# The helper may have saved a new revision since the last desktop poll.
		# Apply this choice before adopting any new publisher.
		if not access.current():
			var latest := Access.new(host.client)
			if latest.current(): access = latest
		if forget:
			if not access.forget(): host.screen.say("Check permissions and the saved relay.")
		elif not access.set_stopped(true):
			host.screen.say("Could not save Stop. Check permissions before reopening.")
	if token.is_empty():
		status("stopped" if access != null and access.stopped() else "")
		return
	if socket != "" and cached() and Shell.run("/usr/bin/git",["credential-cache","--socket",socket,"exit"]) != 0:
		host.screen.say("Stopped here. Could not clear access for other windows.")
	voice.reset()
	stopping = true
	due = 0
	status("stopping")

func close_requests() -> void:
	listen = false
	if requests: requests.close()
	requests = null
	retry = 0

func credentials() -> PackedStringArray:
	var headers := PackedStringArray([auth_header + ": Bearer " + token])
	# Legacy Sites credentials have no publisher key for the upgrade.
	if destination == "Relay" or writer != "": headers.append("X-PeekPal-Project: " + project_id)
	if writer != "": headers.append("X-PeekPal-Publisher: " + writer)
	return headers

# A quiet desktop receives only a request ID. Never upload the old activity to answer it.
func poll_requests(now: int) -> void:
	if not listen: return
	if stopping or token == "" or not is_instance_valid(host) or not host.client.up or host.client.uid == "":
		close_requests()
		return
	if now < retry: return
	if requests == null:
		requests = WebSocketPeer.new()
		requests.handshake_headers = credentials() + PackedStringArray(["X-PeekPal-Run: " + run])
		connecting = true
		deadline = now + 8000
		var url := origin().replace("https://","wss://").replace("http://","ws://") + "/api/publisher"
		if requests.connect_to_url(url) != OK:
			requests = null
			retry = now + 5000
			return
	requests.poll()
	var state := requests.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if connecting:
			connecting = false
			deadline = now + 60000
		while requests.get_available_packet_count():
			var id := requests.get_packet().get_string_from_utf8()
			if requests.was_string_packet() and cached(): ask_changes(id)
	if state == WebSocketPeer.STATE_CLOSED or now >= deadline:
		if state == WebSocketPeer.STATE_CLOSED and requests.get_close_code() == 1008:
			close_requests()
			return
		retry = now + (0 if state == WebSocketPeer.STATE_CLOSED and requests.get_close_code() == 1000 else 2000)
		requests.close()
		requests = null

func post_changes(data: Dictionary) -> void:
	var post := HTTPRequest.new()
	post.max_redirects = 0
	post.timeout = 4
	post.body_size_limit = 1024
	add_child(post)
	post.request_completed.connect(func(_result,_code,_headers,_body): post.queue_free())
	var headers := credentials() + PackedStringArray(["Content-Type: application/json"])
	if post.request(endpoint,headers,HTTPClient.METHOD_POST,JSON.stringify({"run":run,"changes":data})) != OK:
		post.queue_free()

# Only answer a request from the current run, and never put Git details on the shared stream.
func ask_changes(id: String) -> void:
	if not host.client.up or id == changes_id or id.length() != 32 or not id.is_valid_hex_number(false): return
	changes_id = id
	changes_due = Time.get_ticks_msec() + 12000
	var separate := listen
	var project := project_id
	var reader = host.client
	reader.changes.connect(func(data):
		if project != project_id or id != changes_id or stopping or token == "" or not is_instance_valid(host): return
		if host.client != reader or not reader.up or Time.get_ticks_msec() >= changes_due: return
		var result := {"id":id, "data":filter.changes(data)}
		if separate:
			if listen and cached(): post_changes(result)
		else:
			answer = result
			due = 0, CONNECT_ONE_SHOT)
	reader.count_changes()

# Coalesce each scan, retry the latest state, and never replay a queue after reconnect.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	poll_requests(now)
	if sending or now < due or token.is_empty() or not is_instance_valid(host): return
	if not stopping and ((expires > 0 and Time.get_unix_time_from_system() >= expires) or (now >= check_cache and not cached())):
		voice.reset()
		token = ""
		status("access ended")
		return
	if now >= check_cache: check_cache = now + 5000
	var verifier := paired_viewer()
	if not stopping and verifier != feed_verifier: new_feed(verifier)
	var clear := stopping
	var sample = null if clear else snapshot(now)
	# The viewer ticks locally. Elapsed time alone should not trigger a write.
	var ticking: bool = not clear and sample.has("activity") and not sample.activity.has("tools")
	var elapsed: int = sample.activity.elapsed if ticking else 0
	if ticking: sample.activity.erase("elapsed")
	var body := JSON.stringify(sample)
	due = now + 250
	var read_key: String = "" if clear or destination != "Relay" else phone_access().get("read","")
	var grant := read_key.sha256_text() if read_key != "" else ""
	sent_offer = voice.pending_id(sample.get("story",{})) if not clear and sample.has("voice") else 0
	if clear or not host.client.up or now >= changes_due: answer = {}
	if answer.is_empty() and body == last and grant == phone_id and not clear and not sent_offer:
		if not sample.has("voice") or not voice.needs_check(now, sample.get("story",{})): return
	phone_id = grant
	last = body
	if ticking: sample.activity.elapsed = elapsed
	seq += 1
	sent_project = project_id
	var headers := credentials() + PackedStringArray(["Content-Type: application/json","X-PeekPal-Events: 1"])
	if grant != "": headers.append("X-PeekPal-Phone: " + grant)
	var payload := {"run":run,"seq":seq,"snapshot":sample}
	if not answer.is_empty():
		payload.changes = answer
		answer = {}
	var packet := JSON.stringify(payload)
	posted_at = now
	sent_clear = clear
	sent_voice = not clear and sample.has("voice")
	sending = true
	if http.request(endpoint,headers,HTTPClient.METHOD_POST,packet) != OK:
		completed(HTTPRequest.RESULT_CANT_CONNECT,0,[],PackedByteArray())

func completed(result: int, code: int, _headers, body: PackedByteArray) -> void:
	sending = false
	# Stop clears the relay once. If Godot could not connect, nothing was sent, so try again.
	if sent_clear and result == HTTPRequest.RESULT_CANT_CONNECT and tries < 3 and is_instance_valid(host):
		tries += 1
		due = 0
		return
	tries = 0
	if sent_clear and retiring:
		queue_free()
		return
	if sent_clear:
		if stopping:
			token = ""
			writer = ""
			protected_site = false
			stopping = false
			status("stopped" if access != null and access.stopped() else "")
		return
	if stopping: return
	if sent_offer and sent_offer == voice.offered_id and (result != HTTPRequest.RESULT_SUCCESS or code != 200): voice.cancel()
	var reply := body.get_string_from_utf8().strip_edges()
	if result == HTTPRequest.RESULT_SUCCESS and code == 200 and (reply == "null" or reply.is_valid_int()):
		answered = true
		protected_site = false
		supports_kind = false
		supports_original = false
		supports_activity = false
		supports_status = false
		for header in _headers:
			var field: String = header.to_lower().strip_edges()
			if writer != "" and field == "x-peekpal-write-guard: 1": protected_site = true
			if field == "x-peekpal-kind: 1": supports_kind = true
			if field == "x-peekpal-original: 1": supports_original = true
			if field == "x-peekpal-activity: 1": supports_activity = true
			if sent_project == project_id:
				if field == "x-peekpal-project: " + project_id: listen = true
				if field.begins_with("x-peekpal-changes: "): ask_changes(field.get_slice(": ",1))
			if field == "x-peekpal-status: 2": supports_status = true
		if sent_voice:
			voice_retry_at = 0
			voice.until = posted_at + clampi(reply.to_int(),0,12000) if reply != "null" else 0
			voice.confirm(sent_offer)
		else:
			voice.reset()
		if note != destination + " live": status("live")
	elif result == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED or code in [401,403] or (code >= 300 and code < 400):
		voice.reset()
		token = ""
		status("sign-in needed")
	# Older Workers reject unknown fields. On a voice retry, keep the activity
	# format that already worked and go straight back to text if rejected.
	elif code == 400 and supports_kind:
		supports_kind = false
		last = ""
		due = 0
	elif code == 400 and supports_original:
		supports_original = false
		last = ""
		due = 0
	elif code == 400 and supports_activity and (not sent_voice or voice_retry_at == 0):
		supports_activity = false
		supports_status = false
		last = ""
		due = 0
	elif code == 400 and sent_voice:
		voice.reset()
		voice_retry_at = Time.get_ticks_msec() + VOICE_RETRY_MS
		last = ""
		due = 0
	# The previous Worker can still serve requests briefly after a deployment.
	elif code == 400 and seq <= 3:
		last = ""
		due = Time.get_ticks_msec() + 10000
		status("reconnecting")
	elif code in [400,404,405,413]:
		voice.reset()
		token = ""
		status("rejected update")
	else:
		last = ""
		# This window sends one request at a time and never reuses a sequence.
		if result == HTTPRequest.RESULT_SUCCESS and code == 409:
			due = Time.get_ticks_msec() + 5000
			show_note("Another window is sharing")
		else:
			due = Time.get_ticks_msec() + 2000
			status("reconnecting")
