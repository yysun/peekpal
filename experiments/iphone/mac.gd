# Authorize one phone per timed flight, retaining trust only while this host runs.
extends Node
const Link := preload("res://link.gd")
var certificates := TCPServer.new()
var approval := ""
var expected := ""
var candidate := ""
var pem := ""
var crypto := Crypto.new()
var reader := preload("res://common/session.gd").new()
var filter := preload("res://project_events.gd").new()
var pending := {}
var sequence := 0
var state := "waiting"
var server := TCPServer.new()
var key: CryptoKey
var cert: X509Certificate
var tls: StreamPeerTLS
var socket: WebSocketPeer
var token := ""
var paired := false
var deadline := 0
var expires := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or not Link.local_ip(args[0]) or not args[2].is_absolute_path():
		get_tree().quit(1)
		return
	var ip := args[0]
	approval = args[1]
	key = crypto.generate_rsa(2048)
	cert = crypto.generate_self_signed_certificate(key,"CN=peekpal.local,O=PeekPal,C=CA")
	pem = cert.save_to_string()
	if server.listen(Link.PORT,ip) != OK or certificates.listen(Link.CERT_PORT,ip) != OK:
		push_error("Cannot bind PeekPal ports on selected interface")
		get_tree().quit(1)
		return
	expires = Time.get_ticks_msec() + 1800000
	add_child(reader)
	reader.messages = "off"
	reader.activity.connect(forward)
	reader.invalidate.connect(reset)
	reader.status.connect(status)
	reader.follow("",args[2],OS.get_environment("CODEX_HOME"),"")
	print("Listening")

func drop() -> void:
	if paired: print("Disconnected")
	paired = false
	candidate = ""
	expected = ""
	filter.turns.clear()
	pending.clear()
	socket = null
	tls = null

func accept_phone() -> void:
	paired = true
	expected = ""
	print("Paired")
	socket.send_text(state)

func approve(now: int) -> void:
	if not FileAccess.file_exists(approval): return
	var input := FileAccess.get_file_as_string(approval).to_upper()
	DirAccess.remove_absolute(approval)
	if expected == "" or input != expected:
		print("Code rejected")
		if expected != "": drop()
		return
	expected = ""
	candidate = crypto.generate_random_bytes(32).hex_encode()
	socket.send_text("key " + candidate)
	print("Confirm on the phone only if it shows ",Link.code(pem,candidate))
	deadline = now + 120000

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if now >= expires:
		get_tree().quit()
		return
	if certificates.is_connection_available():
		var peer := certificates.take_connection()
		peer.put_partial_data(pem.to_ascii_buffer())
	if expected == "" and FileAccess.file_exists(approval): DirAccess.remove_absolute(approval)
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
		if socket.accept_stream(tls) != OK:
			drop()
			return
	socket.poll()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		drop()
		return
	if expected != "":
		approve(now)
		return
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		if not paired:
			if candidate != "":
				if packet != "confirmed":
					drop()
					return
				token = candidate
				candidate = ""
				accept_phone()
				deadline = now + 8000
				continue
			if token == "" and packet == "pair":
				var challenge := crypto.generate_random_bytes(32).hex_encode()
				expected = Link.code(pem,challenge)
				deadline = now + 120000
				socket.send_text("compare " + challenge)
				print("Run ./pair.sh in another terminal with the phone code")
				return
			if token == "" or packet != token:
				drop()
				return
			print("Resumed")
			accept_phone()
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
	filter.turns.clear()
	if paired: socket.send_text("reset")

func status(value: String, count: int) -> void:
	state = "waiting" if value == "watching" and count == 0 else value
	print("Source ",state," ",count)
	if paired: socket.send_text(state)

func forward(event: String, data: Dictionary) -> void:
	if not paired or state != "watching": return
	var received := Time.get_ticks_msec()
	var clean := filter.project(event,data)
	if clean.is_empty(): return
	sequence += 1
	var id := str(sequence)
	pending[id] = [event,received]
	if pending.size() > 128 or socket.send_text(JSON.stringify([id,event,clean])) != OK:
		drop()
