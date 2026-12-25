# Share the existing desktop observer. The listener and Bonjour advertisement belong to this window.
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
var candidate := ""
var mac_ok := false
var phone_ok := false
var paired := false
var display_requested := false
var mirror := false
var audio := false
var mix
var speech
var generation := 0
var source: Node
var snapshot := {}
var enabled := false
var problem := ""
var ad := {}
var address := ""
var next_check := 0
var broken := false
var reader_worker: Thread
var next_validation := 0
var stale := false

func attach(reader: Node) -> void:
	source = reader
	reader_worker = reader.worker
	reader.status.connect(status)
	store = Pairing.new(reader.project,reader.store_home,reader.uid)
	reader.invalidate.connect(reset)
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
	changed.emit()

func reconnect() -> void:
	if not enabled or candidate != "" or not current(): return
	shutdown()
	next_check = 0

func forget() -> void:
	if not broken and not current(): return
	enabled = false
	shutdown()
	if not store.forget():
		problem = "Stopped here. Could not remove pairing. Check folder permissions."
	else:
		broken = false
		key = null
		cert = null
		pem = ""
		verifier = ""
		problem = ""
	changed.emit()

func drop() -> void:
	if paired: print("iPhone disconnected")
	paired = false
	display_requested = false
	mirror = false
	audio = false
	generation += 1
	candidate = ""
	mac_ok = false
	phone_ok = false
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

func listen() -> void:
	var ip := ""
	for nic in IP.get_local_interfaces():
		if nic.name != "en0": continue
		for value in nic.addresses:
			if Link.local_ip(value): ip = value
	if address == ip and not ad.is_empty() and OS.is_process_running(ad.pid): return
	shutdown()
	if ip == "":
		problem = "Waiting for Wi-Fi on this Mac."
	elif server.listen(Link.PORT,ip) != OK or certificates.listen(Link.CERT_PORT,ip) != OK:
		shutdown()
		problem = "Sharing ports in use. Stop sharing in the other PeekPal window."
	else:
		if pem == "":
			key = crypto.generate_rsa(2048)
			cert = crypto.generate_self_signed_certificate(key,"CN=peekpal.local,O=PeekPal,C=CA")
			pem = cert.save_to_string()
		address = ip
		# EOF also arrives on abrupt viewer termination. Never leave a stale Bonjour alias.
		var advertise := '/usr/bin/dns-sd -P PeekPal _peekpal._tcp local "$1" "$2" "$3" >/dev/null 2>&1 & child=$!; read -r line; kill "$child"'
		ad = OS.execute_with_pipe("/bin/sh",["-c",advertise,"peekpal",str(Link.PORT),Link.NAME,ip],false)
		problem = ""
		if ad.is_empty():
			shutdown()
			problem = "Could not advertise PeekPal with Bonjour."
	changed.emit()

func approve() -> void:
	if candidate == "": return
	mac_ok = true
	finish()

func finish() -> void:
	if not mac_ok or not phone_ok:
		changed.emit()
		return
	var digest := candidate.sha256_text()
	if not store.remember(true,key,pem,digest):
		problem = "Could not save pairing. Check the private PeekPal folder."
		drop()
		return
	verifier = digest
	candidate = ""
	socket.send_text("accepted")
	accept_phone()

func accept_phone() -> void:
	paired = true
	deadline = Time.get_ticks_msec() + 8000
	socket.send_text(state)
	print("iPhone connected")
	changed.emit()

# A legacy viewer receives only activity categories. New viewers request the filtered desktop display.
func sync_display() -> void:
	if paired and display_requested and current():
		var flags := [Activity.signs,ToolLabel.on,Activity.events]
		if mirror: flags.append(source.words)
		socket.send_text("display " + JSON.stringify(flags))

const Activity := preload("res://common/activity.gd")
const ToolLabel := preload("res://common/tool_label.gd")

func _process(_dt: float) -> void:
	if not enabled: return
	var now := Time.get_ticks_msec()
	if now >= next_validation:
		next_validation = now + 500
		if not current(): return
	if now >= next_check and not reader_worker.is_started():
		# A spawned process inherits open scan pipes and would keep a concurrent scan waiting forever.
		if not current(): return
		next_check = now + 3000
		listen()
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
			if candidate != "" and packet == "confirmed" and not phone_ok:
				phone_ok = true
				finish()
				return
			if verifier == "" and candidate == "" and packet == "pair3":
				candidate = crypto.generate_random_bytes(32).hex_encode()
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
			audio = mirror and mix != null and socket.get_requested_url().ends_with(Link.AUDIO_PATH)
			sync_display()
			sync_audio()
			if not snapshot.is_empty(): sync_headline()
		elif audio and packet == "voice.playing":
			print("iPhone playing voice")
		elif pending.has(packet):
			var item: Array = pending[packet]
			print("Drawn ",item[0]," ",now - item[1]," ms")
			pending.erase(packet)
		elif packet != "ping":
			drop()
			return
		else: socket.send_text("pong")
		deadline = now + 8000

func reset() -> void:
	generation += 1
	snapshot = {}
	filter.turns.clear()
	if paired and current(): socket.send_text("reset")

func status(value: String, count: int) -> void:
	state = value
	if value == "watching" and count == 0: state = "waiting"
	# The desktop reader already excludes unavailable sessions.
	if value == "mixed" and count > 0: state = "watching"
	if state != "watching": generation += 1
	if paired and current(): socket.send_text(state)

func headline(text: String, points: Array) -> void:
	if text == "" and snapshot.is_empty(): return
	snapshot = filter.story(text,points)
	sync_headline()
	if text == "": snapshot = {}

func sync_headline() -> void:
	if paired and mirror and state == "watching" and current():
		send_event("progress",snapshot)

func forward(event: String, data: Dictionary) -> void:
	if not paired or state != "watching" or not current(): return
	send_event(event,filter.project(event,data,mirror,source.words,source.labels))

func send_event(event: String, clean: Dictionary) -> void:
	var received := Time.get_ticks_msec()
	if clean.is_empty(): return
	sequence += 1
	var id := str(sequence)
	pending[id] = [event,received]
	if pending.size() > 128 or socket.send_text(JSON.stringify([id,event,clean])) != OK:
		drop()

func bind_audio(settings, player) -> void:
	mix = settings
	speech = player
	mix.changed.connect(func(key):
		if key in ["main","music","effects","muted","voice",""]: sync_audio())
	speech.cancelled.connect(func():
		if audio and current(): socket.send_text("voice.stop"))

func sync_audio() -> void:
	if not audio or not current(): return
	var levels := {}
	for key in ["main","music","effects","muted","voice"]: levels[key] = mix.read(key)
	levels.enabled = speech.enabled
	if socket.send_text("audio " + JSON.stringify(levels)) != OK: drop()

func voice_sink() -> Callable:
	if not audio or state != "watching": return Callable()
	return send_voice.bind(generation)

# A synthesis started on a previous connection must never cross into the next.
func send_voice(bytes: PackedByteArray, started_on: int) -> void:
	if generation != started_on or not audio or state != "watching" or not current(): return
	if not speech.enabled or not Link.valid_voice(bytes): return
	if socket.get_current_outbound_buffered_amount() > 65536: return
	if socket.send(bytes) != OK: drop()
