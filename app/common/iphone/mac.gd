# Share the existing desktop observer. The listener and DNS-SD advertisement belong to this window.
extends Node
const Link := preload("res://common/iphone/link.gd")
const Pairing := preload("res://common/iphone/pairing.gd")
signal changed
var store: Pairing
var filter := preload("res://common/iphone/project_events.gd").new()
var pending := {}
var sequence := 0
var state := "waiting"
var server := TCPServer.new()
var certificates := TCPServer.new()
var crypto := Crypto.new()
var key: CryptoKey
var cert: X509Certificate
var pem := ""
var tls: StreamPeerTLS
var socket: WebSocketPeer
var deadline := 0
var verifier := ""
var candidate := "" # Becomes the phone's key. Its code shows from the start of pairing.
var offered := false # A phone has the candidate. If it leaves, the next one gets another.
var paired := false
var display_requested := false
var mirror := false
var asked_changes := false
var local_controls := false # A phone with its own playback controls.
var listening := false # It has explicitly requested voice on this connection.
var speech: Node
var waiting := [] # Sound and messages of the current line that have not gone out.
var line_open := false # The phone takes sound of this line.
var line_sent := false # The phone may still be playing.
var preferences
var source: Node
var relay_info := Callable()
var sent_relay := ""
var snapshot := {}
var questions := {} # Only which planes to mark again after reconnecting, and whether they wait.
var running := {} # The turns that a phone has to be told about when it connects: agent, start and last event.
var worked := "" # The agent that started a turn last.
var told_by := "" # The turn that said it.
var enabled := false
var problem := ""
var ad := {}
var address := ""
var next_check := 0
var broken := false
var reader_worker: Thread
var next_validation := 0
var stale := false

const QUIET := 900000 # The views stop showing a turn after as long without an event.

func attach(reader: Node) -> void:
	source = reader
	reader_worker = reader.worker
	reader.status.connect(status)
	store = Pairing.new(reader.store_home,reader.uid)
	reader.invalidate.connect(reset)
	reader.changes.connect(func(now):
		if not asked_changes: return
		asked_changes = false
		if paired and mirror and state == "watching" and current(): socket.send_text("changes " + JSON.stringify(filter.changes(now))))
	var saved := store.load_pair()
	if saved.is_empty(): return
	key = CryptoKey.new()
	cert = X509Certificate.new()
	if saved.has("error") or key.load_from_string(saved.key) != OK or cert.load_from_string(saved.cert) != OK:
		broken = true
		problem = "Cannot read pairing. Forget this iPhone to start over."
		return
	pem = saved.cert
	verifier = saved.verifier
	enabled = saved.enabled
	# The first history scan can keep the worker busy for many frames.
	# Accept the saved phone in "waiting" before the reader starts that scan.
	if enabled: check_listener(Time.get_ticks_msec())

func current() -> bool:
	if stale: return false
	if store.current(): return true
	stale = true
	enabled = false
	problem = "Sharing changed in another window. Reopen this viewer to use the latest pairing."
	shutdown()
	return false

func toggle() -> void:
	if broken or not current(): return
	if enabled:
		enabled = false
		shutdown()
		problem = ""
		if verifier != "" and not store.remember(false,key,pem,verifier):
			problem = "Stopped here. Could not save. Sharing may resume on reopen."
	else:
		problem = ""
		if verifier != "" and not store.remember(true,key,pem,verifier):
			problem = "Could not save. Check the private PeekPal folder."
		else:
			enabled = true
			next_check = 0
			prepare()
	changed.emit()

# Everything that the code is made of, before any phone is there.
func prepare() -> void:
	if verifier != "" or candidate != "": return
	if pem == "":
		key = crypto.generate_rsa(2048)
		cert = crypto.generate_self_signed_certificate(key,"CN=peekpal.local,O=PeekPal,C=CA")
		pem = cert.save_to_string()
	candidate = crypto.generate_random_bytes(32).hex_encode()

func reconnect() -> void:
	if not enabled or offered or not current(): return
	shutdown()
	next_check = 0

func forget() -> void:
	if not broken and not current(): return
	enabled = false
	shutdown()
	var complete := store.forget()
	problem = "" if complete else "Stopped here. Could not remove pairing. Check folder permissions."
	# Without its file, this pairing must not be saved again from memory.
	if complete or (not broken and store.revision == ""):
		broken = false
		key = null
		cert = null
		pem = ""
		verifier = ""
	changed.emit()

func drop() -> void:
	asked_changes = false
	sent_relay = ""
	if paired: print("iPhone disconnected")
	paired = false
	display_requested = false
	mirror = false
	local_controls = false
	listening = false
	waiting.clear()
	line_open = false
	line_sent = false
	if offered or not enabled: candidate = ""
	offered = false
	if enabled: prepare()
	filter.turns.clear()
	pending.clear()
	socket = null
	tls = null
	changed.emit()

func shutdown() -> void:
	drop()
	server.stop()
	certificates.stop()
	ad.clear()
	address = ""

func _exit_tree() -> void:
	shutdown()

func lan_address() -> String:
	if OS.get_name() == "Windows":
		var out := []
		if preload("res://common/windows.gd").run("lan","-",out) and Link.local_ip(out[0]): return out[0]
		return ""
	for nic in IP.get_local_interfaces():
		if nic.name != "en0": continue
		for value in nic.addresses:
			if Link.local_ip(value): return value
	return ""

func advertise(ip: String) -> Dictionary:
	var id := pem.sha256_text().left(16)
	if OS.get_name() == "Windows":
		var node := OS.get_environment("PEEKPAL_NODE")
		if not node.is_absolute_path(): return {}
		var script := ProjectSettings.globalize_path("res://common/iphone/advertise.mjs")
		return OS.execute_with_pipe(node,[script,ip,id],false)
	# Keep the original alias for older phones. Updated clients browse a unique service.
	var command := '/usr/bin/dns-sd -P "$4" _peekpal._tcp local "$1" "$5" "$3" >/dev/null 2>&1 & child=$!; /usr/bin/dns-sd -P PeekPal _peekpal._tcp local "$1" "$2" "$3" >/dev/null 2>&1 & legacy=$!; read -r line; kill "$child" "$legacy"'
	return OS.execute_with_pipe("/bin/sh",["-c",command,"peekpal",str(Link.PORT),Link.NAME,ip,"Mac-"+id,"peekpal-"+id+".local"],false)

func listen() -> void:
	var ip := lan_address()
	if address == ip and not ad.is_empty() and OS.is_process_running(ad.pid): return
	shutdown()
	if ip == "":
		problem = "Waiting for a private network address."
	elif server.listen(Link.PORT,ip) != OK or certificates.listen(Link.CERT_PORT,ip) != OK:
		shutdown()
		problem = "Another window is sharing. This one takes over when it closes."
	else:
		address = ip
		ad = advertise(ip)
		problem = ""
		if ad.is_empty():
			shutdown()
			problem = "Could not advertise PeekPal on this network."
	changed.emit()

# The phone's owner compared the codes and tapped. The user chose this over a second click on the Mac, and accepts that
# another device on the Wi-Fi could answer first while the pairing window is open.
func finish() -> void:
	var digest := candidate.sha256_text()
	if not store.remember(true,key,pem,digest):
		problem = "Could not save pairing. Check the private PeekPal folder."
		drop()
		return
	verifier = digest
	candidate = ""
	offered = false
	socket.send_text("accepted")
	accept_phone()

func accept_phone() -> void:
	paired = true
	deadline = Time.get_ticks_msec() + 8000
	local_controls = socket.get_requested_url().ends_with(Link.LOCAL_PATH)
	# Confirm support for phone commands in the authenticated greeting.
	socket.send_text("ready " + state if local_controls else state)
	print("iPhone connected")
	changed.emit()

# A legacy viewer receives only activity categories. New viewers request the filtered desktop display.
func sync_display() -> void:
	if paired and display_requested and current():
		var flags := [Activity.signs,ToolLabel.on,Activity.events]
		if mirror:
			flags.append(source.words)
			# Older phones require exactly four flags. Only the name of the
			# project belongs in the display, never its local path.
			if socket.get_requested_url().ends_with(Link.PROJECT_PATH):
				flags.append(source.label)
		socket.send_text("display " + JSON.stringify(flags))

const City := preload("res://plane/city.gd")
const Activity := preload("res://common/activity.gd")
const ToolLabel := preload("res://common/tool_label.gd")

func check_listener(now: int) -> void:
	# A spawned process inherits open scan pipes and would keep a concurrent scan waiting forever.
	if now < next_check or reader_worker.is_started() or not current(): return
	next_check = now + 3000
	listen()

func _process(_dt: float) -> void:
	if not enabled: return
	var now := Time.get_ticks_msec()
	if now >= next_validation:
		next_validation = now + 500
		if not current(): return
	check_listener(now)
	if address == "": return
	if certificates.is_connection_available():
		var peer := certificates.take_connection()
		peer.put_partial_data(pem.to_ascii_buffer())
	if tls == null:
		if not server.is_connection_available(): return
		tls = StreamPeerTLS.new()
		deadline = now + 5000
		if tls.accept_stream(server.take_connection(),TLSOptions.server(key,cert)) != OK:
			drop()
			return
	if now >= deadline:
		drop()
		return
	if socket == null:
		tls.poll()
		if tls.get_status() == StreamPeerTLS.STATUS_HANDSHAKING: return
		if tls.get_status() != StreamPeerTLS.STATUS_CONNECTED:
			drop()
			return
		socket = WebSocketPeer.new()
		socket.inbound_buffer_size = 4096
		socket.outbound_buffer_size = Link.BUFFER
		if socket.accept_stream(tls) != OK:
			drop()
			return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		drop()
		return
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		if not paired:
			if offered and packet == "confirmed":
				finish()
				return
			if verifier == "" and not offered and packet == "pair3":
				offered = true
				problem = ""
				deadline = now + 120000
				socket.send_text("compare " + candidate)
				changed.emit()
				return
			if verifier == "" or packet.sha256_text() != verifier:
				drop()
				return
			if not current(): return
			print("iPhone resumed")
			accept_phone()
		elif packet in ["display","mirror1"] and not display_requested:
			display_requested = true
			mirror = packet == "mirror1"
			sync_display()
			sync_home()
			sync_turns()
			sync_questions()
			if not snapshot.is_empty(): sync_headline()
		elif mirror and local_controls and packet in ["voice.on", "voice.off"]:
			listening = packet == "voice.on"
			if not listening: stop_voice()
		elif packet == "changes" and mirror:
			if state == "watching":
				asked_changes = true
				source.count_changes()
		elif pending.has(packet):
			var item: Array = pending[packet]
			print("Drawn ",item[0]," ",now - item[1]," ms")
			pending.erase(packet)
		elif packet != "ping":
			drop()
			return
		else: socket.send_text("pong")
		deadline = now + 8000
	if paired and mirror and socket.get_requested_url().ends_with(Link.RELAY_PATH):
		var relay = relay_info.call() if relay_info.is_valid() else {}
		if relay != null: # Until the Mac knows, the phone keeps what it saved.
			if not socket.get_requested_url().ends_with(Link.SITES_PATH): relay.erase("sites")
			var info := JSON.stringify(relay)
			if info != sent_relay and current() and socket.send_text("relay " + info) == OK: sent_relay = info
	send_voice()

func reset() -> void:
	asked_changes = false
	stop_voice()
	snapshot = {}
	questions.clear()
	running.clear()
	filter.turns.clear()
	if paired and current(): socket.send_text("reset")

func status(value: String, count: int) -> void:
	state = value
	if value == "watching" and count == 0: state = "waiting"
	# The desktop reader already excludes unavailable sessions.
	if value == "mixed" and count > 0: state = "watching"
	if state != "watching":
		asked_changes = false
		questions.clear()
		running.clear()
		stop_voice()
	if paired and current(): socket.send_text(state)

func headline(text: String, points: Array, app := "", turn := "", original := "", kind := "") -> void:
	if text == "" and snapshot.is_empty(): return
	snapshot = filter.story(text,points,app)
	if kind in ["user","notice"]: snapshot.kind = kind
	if text != "" and original != "" and original != text: snapshot.original = original
	told_by = turn
	sync_headline()
	if text == "": snapshot = {}

func sync_headline() -> void:
	if paired and mirror and state == "watching" and current():
		# The phone knows a turn by its handle, never by the real name.
		var out := snapshot.duplicate()
		if out.get("text","") != "" and filter.turns.has(told_by): out.turn = filter.turns[told_by].handle
		send_event("progress",out)

# A phone can open in the middle of a turn, or after one that it never saw. Any phone ignores the last event if it does not know it.
func sync_turns() -> void:
	if not mirror or state != "watching": return
	var now := Time.get_ticks_msec()
	for id in running:
		var turn: Dictionary = running[id]
		if now - turn.touched > QUIET: continue
		send_event("turn.started",filter.project("turn.started",{"turn":id,"app":turn.app,"total":{"elapsedMs":now - turn.since}},true))
		# A turn can wait minutes for a helper without another event.
		for tool in turn.helpers: send_event("tool.started",filter.project("tool.started",{"turn":id,"app":turn.app,"tool":tool,"kind":"agent"},true))
		if not paired: return
	if worked != "": send_event("agent.worked",{"app":worked})

func follow(event: String, data: Dictionary) -> void:
	if event not in ["turn.started","turn.finished","tool.started","tool.finished","model.replied"]: return
	if event == "turn.finished":
		running.erase(data.turn)
		return
	var now := Time.get_ticks_msec()
	if not running.has(data.turn): running[data.turn] = {"app":data.app,"since":now,"helpers":{}}
	if data.get("total") is Dictionary: running[data.turn].since = now - int(data.total.get("elapsedMs",0))
	running[data.turn].touched = now
	if event == "model.replied": running[data.turn].helpers.clear()
	elif event == "tool.started" and data.get("kind") == "agent": running[data.turn].helpers[data.tool] = true
	elif event == "tool.finished": running[data.turn].helpers.erase(data.tool)
	if event == "turn.started": worked = data.app

func sync_questions() -> void:
	if not mirror or state != "watching" or not socket.get_requested_url().ends_with(Link.QUESTION_PATH): return
	for id in questions:
		send_event("question.asked",filter.project("question.asked",{"turn":id,"app":questions[id].app,"blocks":questions[id].blocks},true))
		if not paired: return

func forward(event: String, data: Dictionary) -> void:
	if event == "question.asked": questions[data.turn] = {"app":data.app,"blocks":data.get("blocks",false)}
	elif event == "question.cleared": questions.erase(data.turn)
	else: follow(event,data)
	if not paired or state != "watching" or not current(): return
	if event.begins_with("question.") and (not mirror or not socket.get_requested_url().ends_with(Link.QUESTION_PATH)): return
	send_event(event,filter.project(event,data,mirror,source.words,source.labels))

func send_event(event: String, clean: Dictionary) -> void:
	var received := Time.get_ticks_msec()
	if clean.is_empty(): return
	sequence += 1
	var id := str(sequence)
	pending[id] = [event,received]
	if pending.size() > 128 or socket.send_text(JSON.stringify([id,event,clean])) != OK:
		drop()

func bind_audio(settings, reader: Node) -> void:
	preferences = settings
	speech = reader
	speech.elsewhere = wants_voice
	speech.line_started.connect(start_voice)
	speech.line_sound.connect(func(bytes):
		if line_open: for at in range(0,bytes.size(),Link.CHUNK): waiting.append(bytes.slice(at,at + Link.CHUNK)))
	speech.line_ended.connect(func():
		if line_open: waiting.append("voice.end")
		line_open = false)
	speech.line_stopped.connect(stop_voice)
	settings.changed.connect(func(key):
		if key in ["home","city",""]: sync_home())

func sync_home() -> void:
	if not mirror or not local_controls or preferences == null or not current(): return
	if socket.send_text("home " + JSON.stringify(City.home(preferences))) != OK: drop()

# Only the headline on the phone may be heard there.
func wants_voice(text: String) -> bool:
	return listening and state == "watching" and snapshot.get("text","") == text

func start_voice(rate: int) -> void:
	stop_voice()
	if not wants_voice(speech.last) or not current(): return
	line_open = true
	waiting.append("voice.start %d" % rate)

func stop_voice() -> void:
	waiting.clear()
	line_open = false
	if not line_sent: return
	line_sent = false
	if current() and socket.send_text("voice.stop") != OK: drop()

# Sound never fills the socket, so that headlines and checks get through on slow Wi-Fi.
func send_voice() -> void:
	while paired and not waiting.is_empty() and socket.get_current_outbound_buffered_amount() < Link.VOICE_WAITING:
		var next = waiting.pop_front()
		line_sent = true
		if (socket.send_text(next) if next is String else socket.send(next)) != OK: drop()
