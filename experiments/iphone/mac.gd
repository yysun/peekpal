# Single-device LAN trial. Keep the key in memory and give only the paired phone a ticket.
extends Node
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
	if args.size() != 3 or not args[0].is_valid_ip_address() or not private_ip(args[0]) or not args[2].is_absolute_path():
		get_tree().quit(1)
		return
	var ip := args[0]
	var crypto := Crypto.new()
	key = crypto.generate_rsa(2048)
	cert = crypto.generate_self_signed_certificate(key,"CN=peekpal.local,O=PeekPal,C=CA")
	token = crypto.generate_random_bytes(32).hex_encode()
	if server.listen(0,ip) != OK:
		get_tree().quit(1)
		return
	var ticket := FileAccess.open(args[1],FileAccess.WRITE)
	if ticket == null:
		server.stop()
		get_tree().quit(1)
		return
	ticket.store_string(JSON.stringify({"url":"wss://%s:%d" % [ip,server.get_local_port()],"cert":cert.save_to_string(),"token":token}))
	expires = Time.get_ticks_msec() + 1800000
	add_child(reader)
	reader.messages = "off"
	reader.activity.connect(forward)
	reader.invalidate.connect(reset)
	reader.status.connect(status)
	reader.follow("",args[2],OS.get_environment("CODEX_HOME"),"")
	print("Listening")

func drop() -> void:
	socket = null
	tls = null
	if paired:
		paired = false
		get_tree().quit()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_msec()
	if now >= expires:
		get_tree().quit()
		return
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
	while socket.get_available_packet_count():
		var packet := socket.get_packet().get_string_from_utf8()
		if not paired:
			if packet != token:
				drop()
				return
			paired = true
			server.stop()
			print("Paired")
			socket.send_text(state)
		elif pending.has(packet):
			var item: Array = pending[packet]
			print("Drawn ",item[0]," ",now - item[1]," ms")
			pending.erase(packet)
		elif packet != "ping":
			drop()
			return
		else: socket.send_text("pong")
		deadline = now + 8000

func private_ip(ip: String) -> bool:
	return ip.count(".") == 3 and (ip == "127.0.0.1" or ip.begins_with("10.") or ip.begins_with("192.168.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)))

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
